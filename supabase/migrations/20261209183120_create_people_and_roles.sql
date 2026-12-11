-- =========================================================
-- Migración 2: personas y roles
-- =========================================================

-- ---------------------------------------------------------
-- profiles: el staff (una fila por cada cuenta de auth.users)
-- ---------------------------------------------------------
create table public.profiles (
  id               uuid primary key references auth.users (id) on delete cascade,
  role             text not null check (role in ('admin', 'coordinator', 'coach', 'physio')),
  display_name     text not null,                  -- nombre interno, solo lo ve el admin
  branch_id        uuid references public.branches (id) on delete restrict,       -- solo coach
  professional_id  uuid references public.professionals (id) on delete restrict,  -- solo physio
  is_substitute    boolean not null default false,  -- solo coordinator
  active           boolean not null default true,
  created_at       timestamptz not null default now(),

  constraint profiles_coach_has_branch
    check ((role = 'coach') = (branch_id is not null)),

  constraint profiles_physio_has_professional
    check ((role = 'physio') = (professional_id is not null)),

  constraint profiles_only_coordinator_is_substitute
    check (not is_substitute or role = 'coordinator')
);

-- Un solo entrenador activo por rama.
create unique index profiles_one_active_coach_per_branch
  on public.profiles (branch_id)
  where role = 'coach' and active;

-- Una sola cuenta activa por profesional.
create unique index profiles_one_active_account_per_professional
  on public.profiles (professional_id)
  where active;

alter table public.profiles enable row level security;

-- Las políticas (quién ve qué filas) van después de las funciones de rol.
grant select, update on public.profiles to authenticated;

-- ---------------------------------------------------------
-- Funciones de rol: responden preguntas sobre quien consulta
-- ---------------------------------------------------------
-- Esquema que la API no expone.
create schema private;
grant usage on schema private to authenticated;

-- ¿Es el admin?
create function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid() and role = 'admin' and active
  );
$$;

-- ¿Es coordinación (titular o suplente)?
create function private.is_coordinator()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid() and role = 'coordinator' and active
  );
$$;

-- ¿Es fisio?
create function private.is_physio()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid() and role = 'physio' and active
  );
$$;

-- Rama del entrenador (null si no es entrenador).
create function private.my_branch()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select branch_id
  from public.profiles
  where id = auth.uid() and role = 'coach' and active;
$$;

-- ---------------------------------------------------------
-- Políticas de profiles
-- ---------------------------------------------------------
-- Ver: cada persona su fila; el admin, todas.
create policy "Staff can read their own profile and admin reads all"
  on public.profiles
  for select
  to authenticated
  using (
    id = (select auth.uid())
    or (select private.is_admin())
  );

-- Modificar: solo el admin.
create policy "Only admin can update profiles"
  on public.profiles
  for update
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));
  
-- ---------------------------------------------------------
-- staff_invitations: lista de invitados (la gestiona el admin)
-- ---------------------------------------------------------
create table public.staff_invitations (
  email            text primary key check (email = lower(email)),  -- siempre en minúsculas
  role             text not null check (role in ('admin', 'coordinator', 'coach', 'physio')),
  display_name     text not null,
  branch_id        uuid references public.branches (id) on delete restrict,       -- solo coach
  professional_id  uuid references public.professionals (id) on delete restrict,  -- solo physio
  is_substitute    boolean not null default false,  -- solo coordinator
  created_at       timestamptz not null default now(),

  constraint staff_invitations_coach_has_branch
    check ((role = 'coach') = (branch_id is not null)),

  constraint staff_invitations_physio_has_professional
    check ((role = 'physio') = (professional_id is not null)),

  constraint staff_invitations_only_coordinator_is_substitute
    check (not is_substitute or role = 'coordinator')
);

alter table public.staff_invitations enable row level security;

grant select, insert, update, delete on public.staff_invitations to authenticated;

create policy "Only admin can manage invitations"
  on public.staff_invitations
  for all
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

-- ---------------------------------------------------------
-- Trigger: al crearse una cuenta, crea su perfil
-- ---------------------------------------------------------
create function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  invitation public.staff_invitations%rowtype;
begin
  -- Busca la invitación y la gasta (la borra de la lista).
  delete from public.staff_invitations
  where email = lower(new.email)
  returning * into invitation;

  -- Si no estaba invitado, no se crea la cuenta.
  if not found then
    raise exception 'Este email no tiene invitación';
  end if;

  -- Crea su perfil con los datos que puso el admin.
  insert into public.profiles
    (id, role, display_name, branch_id, professional_id, is_substitute)
  values
    (new.id, invitation.role, invitation.display_name, invitation.branch_id,
     invitation.professional_id, invitation.is_substitute);

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function private.handle_new_user();
  
-- ---------------------------------------------------------
-- players: los jugadores (no tienen cuenta)
-- ---------------------------------------------------------
-- Permite que players compruebe que el equipo es de su rama.
alter table public.divisions add unique (id, branch_id);

create table public.players (
  id             uuid primary key default gen_random_uuid(),
  first_name     text not null,
  last_name      text not null,
  document_type  text not null check (document_type in ('dni_es', 'dni_ar', 'passport')),
  document_id    text not null,  -- mayúsculas, sin puntos, espacios ni guiones
  branch_id      uuid not null references public.branches (id) on delete restrict,
  division_id    uuid not null,
  created_at     timestamptz not null default now(),

  unique (document_type, document_id),

  -- Cada tipo de documento tiene su formato.
  constraint players_document_format check (
    case document_type
      when 'dni_es' then document_id ~ '^[0-9]{8}[A-Z]$'
      when 'dni_ar' then document_id ~ '^[0-9]{7,8}$'
      else               document_id ~ '^[A-Z0-9]{5,20}$'
    end
  ),

  -- El equipo tiene que ser de la misma rama que el jugador.
  constraint players_division_matches_branch
    foreign key (division_id, branch_id)
    references public.divisions (id, branch_id) on delete restrict
);

alter table public.players enable row level security;

grant select on public.players to authenticated;

-- Ver: admin, coordinación y fisios, todos; el entrenador, los de su rama.
create policy "Staff can read players"
  on public.players
  for select
  to authenticated
  using (
    (select private.is_admin())
    or (select private.is_coordinator())
    or (select private.is_physio())
    or branch_id = (select private.my_branch())
  );
  
-- ---------------------------------------------------------
-- Configuración: el admin puede crear y modificar
-- ---------------------------------------------------------
grant insert, update on
  public.divisions,
  public.professionals,
  public.schedule_templates
to authenticated;

-- divisions
create policy "Only admin can insert divisions"
  on public.divisions for insert to authenticated
  with check ((select private.is_admin()));

create policy "Only admin can update divisions"
  on public.divisions for update to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

-- professionals
create policy "Only admin can insert professionals"
  on public.professionals for insert to authenticated
  with check ((select private.is_admin()));

create policy "Only admin can update professionals"
  on public.professionals for update to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

-- schedule_templates
create policy "Only admin can insert schedule templates"
  on public.schedule_templates for insert to authenticated
  with check ((select private.is_admin()));

create policy "Only admin can update schedule templates"
  on public.schedule_templates for update to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));