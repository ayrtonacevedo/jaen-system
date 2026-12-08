-- =========================================================
-- Migración 1: tablas de configuración
-- =========================================================

-- ---------------------------------------------------------
-- branches: las dos ramas del club (Masculino / Femenino)
-- ---------------------------------------------------------
create table public.branches (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,          -- estable, en inglés: 'men' / 'women'
  name        text not null,                 -- visible en la interfaz
  created_at  timestamptz not null default now()
);

alter table public.branches enable row level security;

-- Todos pueden leer las ramas (el formulario público las necesita).
grant select on public.branches to anon, authenticated;

create policy "Branches are readable by everyone"
  on public.branches
  for select
  to anon, authenticated
  using (true);

insert into public.branches (code, name) values
  ('men',   'Masculino'),
  ('women', 'Femenino');

-- ---------------------------------------------------------
-- divisions: equipos de cada rama (DHB, Regional, Primera)
-- ---------------------------------------------------------
create table public.divisions (
  id          uuid primary key default gen_random_uuid(),
  branch_id   uuid not null references public.branches (id) on delete restrict,
  name        text not null,                          -- 'DHB', 'Regional'
  sort_order  smallint not null default 1 check (sort_order > 0),
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  unique (branch_id, name)
);

alter table public.divisions enable row level security;

grant select on public.divisions to anon, authenticated;

create policy "Divisions are readable by everyone"
  on public.divisions
  for select
  to anon, authenticated
  using (true);

insert into public.divisions (branch_id, name, sort_order)
select b.id, d.name, d.sort_order
from (values
  ('men',   'DHB', 1),
  ('men',   'Regional', 2),
  ('women', 'Primera', 1)
) as d (branch_code, name, sort_order)
join public.branches b on b.code = d.branch_code;

-- ---------------------------------------------------------
-- services: tipos de cita (fisioterapia / presoterapia)
-- ---------------------------------------------------------
create table public.services (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,          -- estable, en inglés: 'physio' / 'pressotherapy'
  name        text not null,                 -- visible en la interfaz
  created_at  timestamptz not null default now()
);

alter table public.services enable row level security;

grant select on public.services to anon, authenticated;

create policy "Services are readable by everyone"
  on public.services
  for select
  to anon, authenticated
  using (true);

insert into public.services (code, name) values
  ('physio',        'Fisioterapia'),
  ('pressotherapy', 'Presoterapia');

-- ---------------------------------------------------------
-- professionals: equipo de fisioterapia (por rol, sin nombres)
-- ---------------------------------------------------------
create table public.professionals (
  id          uuid primary key default gen_random_uuid(),
  label       text not null unique,            -- 'Fisioterapeuta 1', 'Fisioterapeuta 2'
  can_refer   boolean not null default false,  -- puede derivar al otro profesional
  sort_order  smallint not null default 1 check (sort_order > 0),
  active      boolean not null default true,
  created_at  timestamptz not null default now()
);

alter table public.professionals enable row level security;

-- Solo el staff: el formulario público no necesita los profesionales.
grant select on public.professionals to authenticated;

create policy "Professionals are readable by staff"
  on public.professionals
  for select
  to authenticated
  using (true);

insert into public.professionals (label, can_refer, sort_order) values
  ('Fisioterapeuta 1', true,  1),
  ('Fisioterapeuta 2', false, 2);
  
-- ---------------------------------------------------------
-- schedule_templates: horario habitual que se repite cada semana
-- ---------------------------------------------------------
create table public.schedule_templates (
  id               uuid primary key default gen_random_uuid(),
  professional_id  uuid not null references public.professionals (id) on delete restrict,
  service_id       uuid not null references public.services (id) on delete restrict,
  weekday          smallint not null check (weekday between 1 and 7),  -- ISO: 1 = lunes … 7 = domingo
  start_time       time not null,
  end_time         time not null,
  slot_minutes     smallint not null default 15 check (slot_minutes > 0),
  active           boolean not null default true,
  created_at       timestamptz not null default now(),

  unique (professional_id, service_id, weekday),

  constraint schedule_templates_time_range
    check (end_time > start_time),

  -- La franja tiene que dividirse exacta en turnos (120 min / 15 = 8 ✓).
  constraint schedule_templates_whole_slots
    check (extract(epoch from (end_time - start_time))::int % (slot_minutes * 60) = 0)
);

alter table public.schedule_templates enable row level security;

grant select on public.schedule_templates to authenticated;

create policy "Schedule templates are readable by staff"
  on public.schedule_templates
  for select
  to authenticated
  using (true);

-- Fisioterapeuta 1: lunes (1) y martes (2), de 19:00 a 21:00, los dos servicios → 4 filas.
insert into public.schedule_templates (professional_id, service_id, weekday, start_time, end_time)
select p.id, s.id, w.weekday, time '19:00', time '21:00'
from public.professionals p
cross join public.services s
cross join (values (1), (2)) as w (weekday)
where p.label = 'Fisioterapeuta 1';