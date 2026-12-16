-- =========================================================
-- Migración 5: citas, valoraciones y publicaciones
-- =========================================================

-- Permite combinar "=" y "se solapa" en una misma restricción.
create extension if not exists btree_gist with schema extensions;

-- ---------------------------------------------------------
-- appointments: citas (qué solicitud ocupa qué turnos)
-- ---------------------------------------------------------
create table public.appointments (
  id                   uuid primary key default gen_random_uuid(),
  request_id           uuid not null references public.requests (id) on delete restrict,
  shift_id             uuid not null references public.shifts (id) on delete restrict,
  first_slot           smallint not null check (first_slot >= 1),           -- 1 = primer turno de la franja
  slot_count           smallint not null default 1 check (slot_count >= 1),  -- 2 = sesión doble
  status               text not null default 'scheduled'
                       check (status in ('scheduled', 'attended', 'no_show', 'cancelled')),
  referral_reason      text check (referral_reason in ('no_slot', 'clinical')),  -- solo si es derivación
  cancellation_reason  text,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),

  -- Dos citas de la misma franja no pueden pisarse (las canceladas no cuentan).
  constraint appointments_no_overlap
    exclude using gist (
      shift_id with =,
      int4range(first_slot, first_slot + slot_count) with &&
    ) where (status <> 'cancelled')
);

-- Una solicitud solo puede tener una cita pendiente a la vez.
create unique index appointments_one_scheduled_per_request
  on public.appointments (request_id)
  where status = 'scheduled';

create trigger appointments_set_updated_at
  before update on public.appointments
  for each row
  execute function private.set_updated_at();

-- ---------------------------------------------------------
-- Comprobar que la cita cabe en su franja
-- ---------------------------------------------------------
create function private.check_appointment_fits()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_shift        public.shifts%rowtype;
  v_total_slots  int;
begin
  select * into v_shift from public.shifts where id = new.shift_id;

  if v_shift.cancelled_at is not null then
    raise exception 'SHIFT_CANCELLED';
  end if;

  -- La solicitud y la franja tienen que ser de la misma semana.
  if not exists (
    select 1 from public.requests r
    where r.id = new.request_id and r.week_id = v_shift.week_id
  ) then
    raise exception 'WEEK_MISMATCH';
  end if;

  -- Cuántos turnos tiene la franja: 120 min / 15 = 8.
  v_total_slots := extract(epoch from (v_shift.end_time - v_shift.start_time))::int
                   / (v_shift.slot_minutes * 60);

  if new.first_slot + new.slot_count - 1 > v_total_slots then
    raise exception 'APPOINTMENT_OUT_OF_SHIFT';
  end if;

  return new;
end;
$$;

create trigger appointments_check_fits
  before insert or update of request_id, shift_id, first_slot, slot_count
  on public.appointments
  for each row
  execute function private.check_appointment_fits();

-- ---------------------------------------------------------
-- Políticas de appointments
-- ---------------------------------------------------------
alter table public.appointments enable row level security;

grant select, insert, delete on public.appointments to authenticated;
grant update (shift_id, first_slot, slot_count, status, referral_reason, cancellation_reason)
  on public.appointments to authenticated;

-- Ver: si puedes ver la solicitud, puedes ver su cita.
create policy "Staff can read appointments of visible requests"
  on public.appointments
  for select
  to authenticated
  using (exists (select 1 from public.requests r where r.id = request_id));

-- Asignar y modificar: solo coordinación.
create policy "Coordination can insert appointments"
  on public.appointments
  for insert
  to authenticated
  with check ((select private.is_coordinator()));

create policy "Coordination can update appointments"
  on public.appointments
  for update
  to authenticated
  using ((select private.is_coordinator()))
  with check ((select private.is_coordinator()));

-- Borrar: solo mientras es un borrador. Después de publicar, se cancela.
create policy "Coordination can delete draft appointments"
  on public.appointments
  for delete
  to authenticated
  using (
    (select private.is_coordinator())
    and exists (
      select 1
      from public.shifts s
      join public.weeks w on w.id = s.week_id
      where s.id = shift_id and w.status = 'assignment'
    )
  );

-- ---------------------------------------------------------
-- Funciones para el fisio
-- ---------------------------------------------------------
-- Qué profesional soy (null si no soy fisio).
create function private.my_professional()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select professional_id
  from public.profiles
  where id = auth.uid() and role = 'physio' and active;
$$;

-- ¿Puedo derivar al otro fisio?
create function private.can_refer()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select can_refer from public.professionals where id = private.my_professional()),
    false
  );
$$;

-- ¿Puedo valorar esta cita? (es mía, el jugador vino y la semana sigue publicada)
create function private.can_assess(p_appointment_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.appointments a
    join public.shifts s on s.id = a.shift_id
    join public.weeks w on w.id = s.week_id
    where a.id = p_appointment_id
      and a.status = 'attended'
      and s.professional_id = private.my_professional()
      and w.status = 'published'
  );
$$;

-- ---------------------------------------------------------
-- assessments: valoración del fisio (una por cita)
-- ---------------------------------------------------------
create table public.assessments (
  appointment_id   uuid primary key references public.appointments (id) on delete restrict,
  notes            text not null,   -- valoración
  treatment        text not null,   -- tratamiento realizado
  fitness          text not null check (fitness in ('fit', 'limited', 'unfit')),
  follow_up        text not null check (follow_up in ('none', 'next_week', 'refer')),
  recommendations  text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create trigger assessments_set_updated_at
  before update on public.assessments
  for each row
  execute function private.set_updated_at();

alter table public.assessments enable row level security;

grant select, insert on public.assessments to authenticated;
grant update (notes, treatment, fitness, follow_up, recommendations)
  on public.assessments to authenticated;

-- Ver: si puedes ver la cita, puedes ver su valoración.
create policy "Staff can read assessments of visible appointments"
  on public.assessments
  for select
  to authenticated
  using (exists (select 1 from public.appointments a where a.id = appointment_id));

-- Escribir: el fisio, en sus citas. Derivar, solo quien puede.
create policy "Physio can insert own assessments"
  on public.assessments
  for insert
  to authenticated
  with check (
    private.can_assess(appointment_id)
    and (follow_up <> 'refer' or (select private.can_refer()))
  );

-- Corregir: igual, hasta que se cierre la semana.
create policy "Physio can update own assessments"
  on public.assessments
  for update
  to authenticated
  using (private.can_assess(appointment_id))
  with check (
    private.can_assess(appointment_id)
    and (follow_up <> 'refer' or (select private.can_refer()))
  );

-- ---------------------------------------------------------
-- mark_attendance: el fisio marca si el jugador vino
-- ---------------------------------------------------------
create function public.mark_attendance(p_appointment_id uuid, p_attended boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_attended is null then
    raise exception 'ATTENDANCE_REQUIRED';
  end if;

  -- Si ya hay valoración, el jugador vino: no se puede marcar como ausente.
  if not p_attended and exists (
    select 1 from public.assessments where appointment_id = p_appointment_id
  ) then
    raise exception 'ALREADY_ASSESSED';
  end if;

  update public.appointments a
  set status = case when p_attended then 'attended' else 'no_show' end
  from public.shifts s
  join public.weeks w on w.id = s.week_id
  where a.id = p_appointment_id
    and s.id = a.shift_id
    and s.professional_id = private.my_professional()
    and w.status = 'published'
    and a.status <> 'cancelled';

  if not found then
    raise exception 'APPOINTMENT_NOT_AVAILABLE';
  end if;
end;
$$;

revoke execute on function public.mark_attendance from public, anon;
grant execute on function public.mark_attendance to authenticated;

-- ---------------------------------------------------------
-- publications: mensajes generados para WhatsApp
-- ---------------------------------------------------------
create table public.publications (
  id               uuid primary key default gen_random_uuid(),
  week_id          uuid not null references public.weeks (id) on delete restrict,
  professional_id  uuid not null references public.professionals (id) on delete restrict,
  kind             text not null check (kind in ('list', 'change')),  -- lista completa o cambio
  message          text not null,  -- sin datos de salud
  created_at       timestamptz not null default now()
);

create index publications_week_idx on public.publications (week_id);

alter table public.publications enable row level security;

grant select, insert on public.publications to authenticated;

create policy "Staff can read publications"
  on public.publications
  for select
  to authenticated
  using (true);

create policy "Coordination can insert publications"
  on public.publications
  for insert
  to authenticated
  with check ((select private.is_coordinator()));

-- ---------------------------------------------------------
-- La cita cambia → la solicitud cambia de estado
-- ---------------------------------------------------------
create function private.sync_request_with_appointment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' then
    -- Se quitó del borrador: vuelve a la espera.
    update public.requests set status = 'waiting' where id = old.request_id;

  elsif new.status = 'scheduled' then
    update public.requests
    set status = 'assigned', discard_reason = null
    where id = new.request_id;

  elsif new.status = 'cancelled' then
    update public.requests set status = 'no_appointment' where id = new.request_id;
  end if;

  return null;
end;
$$;

create trigger appointments_sync_request
  after insert or delete or update of status on public.appointments
  for each row
  execute function private.sync_request_with_appointment();

-- ---------------------------------------------------------
-- El fisio deriva → la solicitud pasa a 'referred'
-- ---------------------------------------------------------
create function private.sync_request_with_assessment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_request_id uuid;
begin
  select request_id into v_request_id
  from public.appointments
  where id = new.appointment_id;

  if new.follow_up = 'refer' then
    -- Si ya tiene otra cita pendiente, no hace falta derivarla.
    update public.requests r
    set status = 'referred'
    where r.id = v_request_id
      and not exists (
        select 1 from public.appointments a
        where a.request_id = r.id and a.status = 'scheduled'
      );
  else
    -- El fisio se corrigió: ya no hay que derivar.
    update public.requests
    set status = 'assigned'
    where id = v_request_id and status = 'referred';
  end if;

  return null;
end;
$$;

create trigger assessments_sync_request
  after insert or update of follow_up on public.assessments
  for each row
  execute function private.sync_request_with_assessment();

-- ---------------------------------------------------------
-- Cambios en una franja que ya tiene citas
-- ---------------------------------------------------------
-- No se puede cambiar el horario si hay citas.
create function private.protect_shift_with_appointments()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (new.week_id, new.professional_id, new.service_id, new.date,
      new.start_time, new.end_time, new.slot_minutes)
     is distinct from
     (old.week_id, old.professional_id, old.service_id, old.date,
      old.start_time, old.end_time, old.slot_minutes)
     and exists (
       select 1 from public.appointments
       where shift_id = old.id and status <> 'cancelled'
     ) then
    raise exception 'SHIFT_HAS_APPOINTMENTS';
  end if;

  return new;
end;
$$;

create trigger shifts_protect_with_appointments
  before update on public.shifts
  for each row
  execute function private.protect_shift_with_appointments();

-- Al cancelar la franja, se cancelan sus citas y los jugadores vuelven a la espera.
create function private.cancel_shift_appointments()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_request_ids uuid[];
begin
  select array_agg(request_id) into v_request_ids
  from public.appointments
  where shift_id = new.id and status = 'scheduled';

  update public.appointments
  set status = 'cancelled', cancellation_reason = new.cancellation_reason
  where shift_id = new.id and status = 'scheduled';

  update public.requests
  set status = 'waiting'
  where id = any (v_request_ids);

  return null;
end;
$$;

create trigger shifts_cancel_appointments
  after update of cancelled_at on public.shifts
  for each row
  when (old.cancelled_at is null and new.cancelled_at is not null)
  execute function private.cancel_shift_appointments();

-- ---------------------------------------------------------
-- Lista pública en vivo
-- ---------------------------------------------------------
-- Código secreto del link de cada semana.
alter table public.weeks
  add column share_token uuid not null unique default gen_random_uuid();

-- Devuelve solo lo que se puede mostrar en público.
create function public.get_public_schedule(p_token uuid)
returns table (
  player_name   text,
  service       text,
  professional  text,
  date          date,
  start_time    time,
  end_time      time
)
language sql
stable
security definer
set search_path = ''
as $$
  with schedule as (
    select
      p.id as player_id,
      p.first_name || ' ' || left(p.last_name, 1) || '.' as short_name,  -- Juan P.
      d.name as division_name,
      sv.name as service_name,
      pr.label as professional_label,
      s.date as shift_date,
      -- Turno 2 = inicio de la franja + 15 min
      s.start_time + make_interval(mins => (a.first_slot - 1) * s.slot_minutes) as starts_at,
      s.start_time + make_interval(mins => (a.first_slot - 1 + a.slot_count) * s.slot_minutes) as ends_at
    from public.weeks w
    join public.shifts s         on s.week_id = w.id
    join public.appointments a   on a.shift_id = s.id and a.status <> 'cancelled'
    join public.requests r       on r.id = a.request_id
    join public.players p        on p.id = r.player_id
    join public.divisions d      on d.id = r.division_id
    join public.services sv      on sv.id = s.service_id
    join public.professionals pr on pr.id = s.professional_id
    where w.share_token = p_token
      and w.status = 'published'
  )
  select
    case
      -- Si hay otro jugador con el mismo nombre corto, se añade la división.
      when exists (
        select 1 from schedule o
        where o.short_name = c.short_name and o.player_id <> c.player_id
      ) then c.short_name || ' (' || c.division_name || ')'
      else c.short_name
    end,
    c.service_name, c.professional_label, c.shift_date, c.starts_at, c.ends_at
  from schedule c
  order by c.shift_date, c.starts_at, c.service_name;
$$;

-- Solo nuestro servidor puede llamarla.
revoke execute on function public.get_public_schedule from public, anon, authenticated;
grant execute on function public.get_public_schedule to service_role;

-- ---------------------------------------------------------
-- Si el jugador tenía un seguimiento y además envía el formulario,
-- la solicitud nueva conserva la prioridad de seguimiento.
-- ---------------------------------------------------------
create function private.inherit_follow_up()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.requests
    where week_id = new.week_id and player_id = new.player_id and is_follow_up
  ) then
    new.is_follow_up := true;
  end if;

  return new;
end;
$$;

create trigger requests_inherit_follow_up
  before insert on public.requests
  for each row
  execute function private.inherit_follow_up();

-- ---------------------------------------------------------
-- Tarea automática: ahora también cierra solicitudes y crea seguimientos
-- ---------------------------------------------------------
create or replace function private.advance_weekly_cycle()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  today          date := (now() at time zone 'Europe/Madrid')::date;  -- fecha de hoy en España
  target_monday  date;
  new_week_id    uuid;
  last_week      public.weeks%rowtype;
begin
  -- El lunes de la semana que debería estar en curso (el domingo ya es la siguiente).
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

  -- 2. Cerrar las solicitudes que quedaron pendientes en semanas cerradas.
  update public.requests r
  set status = case
    when exists (
      select 1 from public.appointments a
      where a.request_id = r.id and a.status = 'attended'
    ) then 'assigned'         -- derivado que ya fue atendido una vez
    else 'no_appointment'     -- se quedó sin cita
  end
  from public.weeks w
  where w.id = r.week_id
    and w.status = 'closed'
    and r.status in ('received', 'validated', 'waiting', 'referred');

  -- 3. Abrir la semana nueva, si no existe (ni se saltó).
  if not exists (select 1 from public.weeks where start_date = target_monday) then

    insert into public.weeks (start_date, opens_at, form_closes_at)
    values (
      target_monday,
      (target_monday - 1)::timestamp at time zone 'Europe/Madrid',                  -- domingo 00:00
      (target_monday::timestamp + interval '12 hours') at time zone 'Europe/Madrid'  -- lunes 12:00
    )
    returning id into new_week_id;

    -- Copiar las plantillas activas como franjas con fecha real.
    insert into public.shifts
      (week_id, professional_id, service_id, date, start_time, end_time, slot_minutes, template_id)
    select
      new_week_id, t.professional_id, t.service_id,
      target_monday + (t.weekday - 1),
      t.start_time, t.end_time, t.slot_minutes, t.id
    from public.schedule_templates t
    join public.professionals p on p.id = t.professional_id
    where t.active and p.active;

    -- 4. Crear los seguimientos que pidió el fisio en la última semana.
    select * into last_week
    from public.weeks
    where start_date < target_monday and status = 'closed'
    order by start_date desc
    limit 1;

    if found then
      insert into public.requests (
        week_id, player_id, branch_id, division_id, service_id,
        body_zone, body_side, description, mechanism, onset,
        pain_level, impact, minutes_played, available_midweek, consent_at, is_follow_up
      )
      select distinct on (r.player_id)
        new_week_id, r.player_id, p.branch_id, p.division_id, s.service_id,
        r.body_zone, r.body_side, r.description, r.mechanism, r.onset,
        r.pain_level, r.impact, r.minutes_played, r.available_midweek, r.consent_at, true
      from public.assessments x
      join public.appointments a on a.id = x.appointment_id
      join public.shifts s       on s.id = a.shift_id
      join public.requests r     on r.id = a.request_id
      join public.players p      on p.id = r.player_id
      where r.week_id = last_week.id
        and x.follow_up = 'next_week'
      order by r.player_id, x.created_at desc;

      -- Copiar su disponibilidad, pasada a las fechas de la semana nueva.
      insert into public.request_availability (request_id, date, start_time)
      select distinct
        n.id, av.date + (target_monday - last_week.start_date), av.start_time
      from public.requests n
      join public.requests o
        on o.player_id = n.player_id and o.week_id = last_week.id and o.status <> 'replaced'
      join public.request_availability av on av.request_id = o.id
      where n.week_id = new_week_id
        and n.is_follow_up
        and exists (
          select 1 from public.shifts s
          where s.week_id = new_week_id
            and s.date = av.date + (target_monday - last_week.start_date)
            and av.start_time >= s.start_time
            and av.start_time < s.end_time
        );
    end if;
  end if;

  -- 5. Cerrar el formulario si ya pasó la hora.
  update public.weeks
  set status = 'review'
  where status = 'open'
    and now() >= form_closes_at;
end;
$$;
