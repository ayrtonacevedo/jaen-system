-- =========================================================
-- Migración 3: ciclo semanal
-- =========================================================

-- ---------------------------------------------------------
-- weeks: cada ciclo semanal (se identifica por su lunes)
-- ---------------------------------------------------------
create table public.weeks (
  id              uuid primary key default gen_random_uuid(),
  start_date      date not null unique check (extract(isodow from start_date) = 1),  -- siempre lunes
  status          text not null default 'open'
                  check (status in ('open', 'review', 'assignment', 'published', 'closed', 'skipped')),
  opens_at        timestamptz not null,  -- domingo 00:00 (hora de España)
  form_closes_at  timestamptz not null,  -- lunes 12:00 (hora de España)
  published_at    timestamptz,           -- cuándo publicó coordinación
  created_at      timestamptz not null default now(),

  constraint weeks_form_closes_after_opening
    check (form_closes_at > opens_at)
);

-- Solo una semana en curso a la vez.
create unique index weeks_only_one_in_progress
  on public.weeks ((true))
  where status in ('open', 'review', 'assignment', 'published');

alter table public.weeks enable row level security;

grant select, insert on public.weeks to authenticated;
grant update (status, published_at) on public.weeks to authenticated;

-- Ver: todo el staff.
create policy "Staff can read weeks"
  on public.weeks
  for select
  to authenticated
  using (true);

-- Crear: solo coordinación, y solo para saltarse una semana.
create policy "Coordination can skip a week"
  on public.weeks
  for insert
  to authenticated
  with check ((select private.is_coordinator()) and status = 'skipped');

-- Cambiar de fase: solo coordinación.
create policy "Coordination can change the phase"
  on public.weeks
  for update
  to authenticated
  using ((select private.is_coordinator()))
  with check ((select private.is_coordinator()));
  
-- ---------------------------------------------------------
-- shifts: franjas reales de cada semana (con fecha)
-- ---------------------------------------------------------
create table public.shifts (
  id                   uuid primary key default gen_random_uuid(),
  week_id              uuid not null references public.weeks (id) on delete restrict,
  professional_id      uuid not null references public.professionals (id) on delete restrict,
  service_id           uuid not null references public.services (id) on delete restrict,
  date                 date not null,
  start_time           time not null,
  end_time             time not null,
  slot_minutes         smallint not null check (slot_minutes > 0),
  template_id          uuid references public.schedule_templates (id) on delete restrict,  -- null = cargada a mano
  cancelled_at         timestamptz,  -- con valor = franja cancelada
  cancellation_reason  text,
  created_at           timestamptz not null default now(),

  unique (professional_id, service_id, date),

  constraint shifts_time_range
    check (end_time > start_time),

  -- La franja tiene que dividirse exacta en turnos.
  constraint shifts_whole_slots
    check (extract(epoch from (end_time - start_time))::int % (slot_minutes * 60) = 0),

  -- Cancelar exige motivo (las dos con valor o ninguna).
  constraint shifts_cancellation_has_reason
    check ((cancelled_at is null) = (cancellation_reason is null))
);

alter table public.shifts enable row level security;

grant select, insert, update, delete on public.shifts to authenticated;

-- Ver: todo el staff.
create policy "Staff can read shifts"
  on public.shifts
  for select
  to authenticated
  using (true);

-- Crear, modificar y borrar: solo coordinación.
create policy "Coordination can insert shifts"
  on public.shifts
  for insert
  to authenticated
  with check ((select private.is_coordinator()));

create policy "Coordination can update shifts"
  on public.shifts
  for update
  to authenticated
  using ((select private.is_coordinator()))
  with check ((select private.is_coordinator()));

create policy "Coordination can delete shifts"
  on public.shifts
  for delete
  to authenticated
  using ((select private.is_coordinator()));
  
-- ---------------------------------------------------------
-- coach_submissions: "Enviar a coordinación" (una por rama y semana)
-- ---------------------------------------------------------
create table public.coach_submissions (
  id            uuid primary key default gen_random_uuid(),
  week_id       uuid not null references public.weeks (id) on delete restrict,
  branch_id     uuid not null references public.branches (id) on delete restrict,
  note          text,  -- nota opcional para coordinación
  submitted_at  timestamptz not null default now(),

  unique (week_id, branch_id)  -- cada rama envía una sola vez por semana
);

alter table public.coach_submissions enable row level security;

grant select, insert on public.coach_submissions to authenticated;

-- Ver: admin y coordinación, todas; el entrenador, la de su rama.
create policy "Staff can read submissions"
  on public.coach_submissions
  for select
  to authenticated
  using (
    (select private.is_admin())
    or (select private.is_coordinator())
    or branch_id = (select private.my_branch())
  );

-- Enviar: el entrenador de esa rama (o coordinación), solo durante la revisión.
create policy "Coach can submit during review"
  on public.coach_submissions
  for insert
  to authenticated
  with check (
    (
      branch_id = (select private.my_branch())
      or (select private.is_coordinator())
    )
    and exists (
      select 1
      from public.weeks w
      where w.id = week_id and w.status = 'review'
    )
  );
  
-- ---------------------------------------------------------
-- Tarea automática: avanza el ciclo semanal
-- ---------------------------------------------------------
create function private.advance_weekly_cycle()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  today          date := (now() at time zone 'Europe/Madrid')::date;  -- fecha de hoy en España
  target_monday  date;
  new_week_id    uuid;
begin
  -- El lunes de la semana que debería estar en curso.
  -- Si hoy es domingo, ya toca la semana que empieza mañana.
  if extract(isodow from today) = 7 then
    target_monday := today + 1;
  else
    target_monday := today - (extract(isodow from today)::int - 1);
  end if;

  -- 1. Cerrar las semanas anteriores que sigan en curso.
  update public.weeks
  set status = 'closed'
  where start_date < target_monday
    and status in ('open', 'review', 'assignment', 'published');

  -- 2. Abrir la semana nueva (si no existe: si coordinación la saltó, ya existe como 'skipped').
  if not exists (select 1 from public.weeks where start_date = target_monday) then

    insert into public.weeks (start_date, opens_at, form_closes_at)
    values (
      target_monday,
      (target_monday - 1)::timestamp at time zone 'Europe/Madrid',                       -- domingo 00:00
      (target_monday::timestamp + interval '12 hours') at time zone 'Europe/Madrid'       -- lunes 12:00
    )
    returning id into new_week_id;

    -- Copiar las plantillas activas como franjas con fecha real.
    insert into public.shifts
      (week_id, professional_id, service_id, date, start_time, end_time, slot_minutes, template_id)
    select
      new_week_id, t.professional_id, t.service_id,
      target_monday + (t.weekday - 1),   -- lunes + (día - 1) = fecha real
      t.start_time, t.end_time, t.slot_minutes, t.id
    from public.schedule_templates t
    join public.professionals p on p.id = t.professional_id
    where t.active and p.active;

  end if;

  -- 3. Cerrar el formulario si ya pasó la hora.
  update public.weeks
  set status = 'review'
  where status = 'open'
    and now() >= form_closes_at;
end;
$$;

-- pg_cron: el "despertador" de la base de datos.
create extension if not exists pg_cron with schema pg_catalog;

-- Ejecutar la tarea cada 5 minutos.
select cron.schedule(
  'advance-weekly-cycle',
  '*/5 * * * *',
  $$select private.advance_weekly_cycle()$$
);