-- =========================================================
-- Migración 4: solicitudes
-- =========================================================

-- ---------------------------------------------------------
-- updated_at automático (reutilizable en otras tablas)
-- ---------------------------------------------------------
create function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------
-- requests: cada solicitud del formulario
-- ---------------------------------------------------------
create table public.requests (
  id                 uuid primary key default gen_random_uuid(),
  week_id            uuid not null references public.weeks (id) on delete restrict,
  player_id          uuid not null references public.players (id) on delete restrict,
  branch_id          uuid not null references public.branches (id) on delete restrict,  -- en ese momento
  division_id        uuid not null,                                                     -- en ese momento
  service_id         uuid references public.services (id) on delete restrict,           -- null = cualquiera

  -- Respuestas del formulario (las de lesión quedan null en presoterapia)
  body_zone          text not null check (body_zone in (
                       'head', 'neck', 'shoulder', 'arm_elbow', 'wrist_hand', 'chest_ribs',
                       'upper_back', 'lower_back', 'abdomen', 'hip_groin', 'glute', 'quadriceps',
                       'hamstring', 'knee', 'calf', 'ankle', 'foot', 'other')),
  body_side          text check (body_side in ('left', 'right', 'both')),
  description        text,
  mechanism          text check (mechanism in ('contact', 'non_contact', 'overuse', 'unknown')),
  onset              text check (onset in ('last_match', 'this_week', 'one_two_weeks', 'over_two_weeks', 'chronic')),
  pain_level         smallint check (pain_level between 0 and 10),
  impact             text check (impact in ('none', 'trains_with_pain', 'limited_training', 'cannot_play')),
  minutes_played     text check (minutes_played in ('none', 'under_20', '20_40', '40_60', 'over_60')),
  available_midweek  boolean not null,
  consent_at         timestamptz not null,

  -- Gestión
  status             text not null default 'received' check (status in (
                       'received', 'validated', 'discarded', 'waiting',
                       'assigned', 'referred', 'no_appointment', 'replaced')),
  discard_reason     text,
  is_late            boolean not null default false,
  is_follow_up       boolean not null default false,
  is_duplicate       boolean not null default false,
  coach_rank         smallint check (coach_rank > 0),
  coach_note         text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),

  -- La división tiene que ser de esa rama.
  constraint requests_division_matches_branch
    foreign key (division_id, branch_id)
    references public.divisions (id, branch_id) on delete restrict,

  -- Las zonas centrales no llevan lado; las demás, sí.
  constraint requests_side_only_for_sided_zones
    check ((body_zone in ('head', 'neck', 'chest_ribs', 'upper_back', 'lower_back', 'abdomen', 'other'))
           = (body_side is null)),

  -- Descartar exige motivo.
  constraint requests_discard_has_reason
    check ((status = 'discarded') = (discard_reason is not null))
);

-- Una sola solicitud vigente por jugador y semana (sin contar las reemplazadas ni las duplicadas).
create unique index requests_one_active_per_player_week
  on public.requests (week_id, player_id)
  where status <> 'replaced' and not is_duplicate;

-- Búsquedas frecuentes: la lista de cada rama y el perfil del jugador.
create index requests_week_branch_idx on public.requests (week_id, branch_id);
create index requests_player_idx on public.requests (player_id);

create trigger requests_set_updated_at
  before update on public.requests
  for each row
  execute function private.set_updated_at();

alter table public.requests enable row level security;

-- Nadie inserta desde la app: lo hace submit_request() desde nuestro servidor.
grant select on public.requests to authenticated;
grant update (status, discard_reason, coach_rank, coach_note) on public.requests to authenticated;

-- Ver: admin, coordinación y fisios, todas; el entrenador, las de su rama.
create policy "Staff can read requests"
  on public.requests
  for select
  to authenticated
  using (
    (select private.is_admin())
    or (select private.is_coordinator())
    or (select private.is_physio())
    or branch_id = (select private.my_branch())
  );

-- Entrenador: valida, descarta y ordena las de su rama, solo durante la revisión.
create policy "Coach can review own branch"
  on public.requests
  for update
  to authenticated
  using (
    branch_id = (select private.my_branch())
    and exists (select 1 from public.weeks w where w.id = week_id and w.status = 'review')
  )
  with check (
    branch_id = (select private.my_branch())
    and status in ('received', 'validated', 'discarded')
  );

-- Coordinación: puede cambiar cualquier solicitud en cualquier momento.
create policy "Coordination can update requests"
  on public.requests
  for update
  to authenticated
  using ((select private.is_coordinator()))
  with check ((select private.is_coordinator()));
  
-- ---------------------------------------------------------
-- request_availability: bloques de 30 min que marcó el jugador
-- ---------------------------------------------------------
create table public.request_availability (
  request_id  uuid not null references public.requests (id) on delete cascade,
  date        date not null,
  start_time  time not null,  -- inicio del bloque: 19:00, 19:30…

  primary key (request_id, date, start_time),

  -- Solo bloques en punto o y media.
  constraint request_availability_half_hour_blocks
    check (extract(minute from start_time) in (0, 30) and extract(second from start_time) = 0)
);

alter table public.request_availability enable row level security;

grant select on public.request_availability to authenticated;

-- Ver: si puedes ver la solicitud, puedes ver su disponibilidad.
create policy "Staff can read availability of visible requests"
  on public.request_availability
  for select
  to authenticated
  using (exists (select 1 from public.requests r where r.id = request_id));

-- ---------------------------------------------------------
-- priority_weights: puntos de cada respuesta (los edita el admin)
-- ---------------------------------------------------------
create table public.priority_weights (
  criterion  text not null check (criterion in (
               'impact', 'onset', 'minutes_played', 'mechanism', 'pain_level', 'follow_up')),
  answer     text not null,  -- código de la respuesta ('cannot_play'…); 'per_point' en el dolor
  points     integer not null default 0,

  primary key (criterion, answer)
);

alter table public.priority_weights enable row level security;

grant select on public.priority_weights to authenticated;
grant update (points) on public.priority_weights to authenticated;

create policy "Staff can read weights"
  on public.priority_weights
  for select
  to authenticated
  using (true);

create policy "Only admin can update weights"
  on public.priority_weights
  for update
  to authenticated
  using ((select private.is_admin()))
  with check ((select private.is_admin()));

-- Valores iniciales de ejemplo: se ajustarán con coordinación.
insert into public.priority_weights (criterion, answer, points) values
  ('impact',         'none',             0),
  ('impact',         'trains_with_pain', 10),
  ('impact',         'limited_training', 25),
  ('impact',         'cannot_play',      40),
  ('onset',          'last_match',       10),
  ('onset',          'this_week',        8),
  ('onset',          'one_two_weeks',    5),
  ('onset',          'over_two_weeks',   3),
  ('onset',          'chronic',          0),
  ('minutes_played', 'none',             0),
  ('minutes_played', 'under_20',         2),
  ('minutes_played', '20_40',            4),
  ('minutes_played', '40_60',            6),
  ('minutes_played', 'over_60',          8),
  ('mechanism',      'contact',          5),
  ('mechanism',      'non_contact',      5),
  ('mechanism',      'overuse',          2),
  ('mechanism',      'unknown',          0),
  ('pain_level',     'per_point',        2),   -- dolor 8 → 16 puntos
  ('follow_up',      'yes',              30);
  
-- ---------------------------------------------------------
-- request_scores: puntuación de cada solicitud, en vivo
-- ---------------------------------------------------------
create view public.request_scores
with (security_invoker = true)  -- respeta el RLS de quien consulta
as
select
  r.id as request_id,
  (
    select coalesce(sum(
      case
        when w.criterion = 'pain_level' then w.points * r.pain_level  -- puntos × dolor
        else w.points
      end
    ), 0)::int
    from public.priority_weights w
    where (w.criterion = 'impact'         and w.answer = r.impact)
       or (w.criterion = 'onset'          and w.answer = r.onset)
       or (w.criterion = 'minutes_played' and w.answer = r.minutes_played)
       or (w.criterion = 'mechanism'      and w.answer = r.mechanism)
       or (w.criterion = 'pain_level'     and w.answer = 'per_point')
       or (w.criterion = 'follow_up'      and w.answer = 'yes' and r.is_follow_up)
  ) as score
from public.requests r;

grant select on public.request_scores to authenticated;

-- ---------------------------------------------------------
-- submit_request: guarda una solicitud del formulario
-- Solo la llama nuestro servidor. Devuelve true si llegó tarde.
-- ---------------------------------------------------------
create function public.submit_request(
  p_first_name         text,
  p_last_name          text,
  p_document_type      text,
  p_document_id        text,
  p_division_id        uuid,
  p_body_zone          text,
  p_available_midweek  boolean,
  p_consent            boolean,
  p_slots              timestamp[],            -- bloques marcados: '2026-12-21 19:30'
  p_service_code       text default null,      -- null = cualquiera
  p_body_side          text default null,
  p_description        text default null,
  p_mechanism          text default null,
  p_onset              text default null,
  p_pain_level         smallint default null,
  p_impact             text default null,
  p_minutes_played     text default null
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_week          public.weeks%rowtype;
  v_previous      public.requests%rowtype;
  v_branch_id     uuid;
  v_service_id    uuid;
  v_player_id     uuid;
  v_request_id    uuid;
  v_description   text := nullif(trim(p_description), '');
  v_is_late       boolean;
  v_is_duplicate  boolean := false;
begin
  -- 1. Consentimiento.
  if p_consent is not true then
    raise exception 'CONSENT_REQUIRED';
  end if;

  -- 2. Semana en curso, y si llega a tiempo o tarde.
  select * into v_week
  from public.weeks
  where status in ('open', 'review', 'assignment', 'published');

  if not found then
    raise exception 'NO_ACTIVE_WEEK';
  end if;

  v_is_late := v_week.status <> 'open' or now() >= v_week.form_closes_at;

  -- 3. División (de ella sale la rama).
  select branch_id into v_branch_id
  from public.divisions
  where id = p_division_id and active;

  if not found then
    raise exception 'INVALID_DIVISION';
  end if;

  -- 4. Servicio (null = cualquiera).
  if p_service_code is not null then
    select id into v_service_id
    from public.services
    where code = p_service_code;

    if not found then
      raise exception 'INVALID_SERVICE';
    end if;
  end if;

  -- 5. Preguntas de lesión: obligatorias salvo en presoterapia.
  if p_service_code is distinct from 'pressotherapy' then
    if v_description is null or p_mechanism is null or p_onset is null
       or p_pain_level is null or p_impact is null or p_minutes_played is null then
      raise exception 'INJURY_DETAILS_REQUIRED';
    end if;
  else
    p_mechanism := null;
    p_onset := null;
    p_pain_level := null;
    p_impact := null;
    p_minutes_played := null;
  end if;

  -- 6. Disponibilidad: al menos un bloque (si llega a tiempo)...
  if not v_is_late and coalesce(cardinality(p_slots), 0) = 0 then
    raise exception 'AVAILABILITY_REQUIRED';
  end if;

  -- ...y todos dentro de una franja de esta semana.
  if exists (
    select 1
    from unnest(p_slots) as s (slot)
    where not exists (
      select 1
      from public.shifts sh
      where sh.week_id = v_week.id
        and sh.cancelled_at is null
        and sh.date = s.slot::date
        and s.slot::time >= sh.start_time
        and s.slot::time < sh.end_time
    )
  ) then
    raise exception 'INVALID_AVAILABILITY';
  end if;

  -- 7. Jugador: se crea, o se actualiza si el documento ya existe.
  insert into public.players
    (first_name, last_name, document_type, document_id, branch_id, division_id)
  values (
    trim(p_first_name),
    trim(p_last_name),
    p_document_type,
    upper(regexp_replace(p_document_id, '[^A-Za-z0-9]', '', 'g')),  -- sin puntos, espacios ni guiones
    v_branch_id,
    p_division_id
  )
  on conflict (document_type, document_id) do update
  set first_name  = excluded.first_name,
      last_name   = excluded.last_name,
      branch_id   = excluded.branch_id,
      division_id = excluded.division_id
  returning id into v_player_id;

  -- 8. ¿Ya tenía una solicitud esta semana?
  select * into v_previous
  from public.requests
  where week_id = v_week.id
    and player_id = v_player_id
    and status <> 'replaced'
    and not is_duplicate;

  if found then
    if (v_previous.status = 'received' and not v_is_late)
       or (v_previous.status = 'waiting' and v_previous.is_late) then
      -- Nadie la trabajó todavía: la nueva la reemplaza.
      update public.requests set status = 'replaced' where id = v_previous.id;
    else
      -- Ya estaba en marcha: se guardan las dos y decide coordinación.
      v_is_duplicate := true;
    end if;
  end if;

  -- 9. Guardar la solicitud.
  insert into public.requests (
    week_id, player_id, branch_id, division_id, service_id,
    body_zone, body_side, description, mechanism, onset,
    pain_level, impact, minutes_played, available_midweek, consent_at,
    status, is_late, is_duplicate
  )
  values (
    v_week.id, v_player_id, v_branch_id, p_division_id, v_service_id,
    p_body_zone, p_body_side, v_description, p_mechanism, p_onset,
    p_pain_level, p_impact, p_minutes_played, p_available_midweek, now(),
    case when v_is_late then 'waiting' else 'received' end, v_is_late, v_is_duplicate
  )
  returning id into v_request_id;

  -- 10. Guardar su disponibilidad.
  insert into public.request_availability (request_id, date, start_time)
  select distinct v_request_id, s.slot::date, s.slot::time
  from unnest(p_slots) as s (slot);

  return v_is_late;
end;
$$;

-- Solo nuestro servidor (clave secreta) puede llamarla.
revoke execute on function public.submit_request from public, anon, authenticated;
grant execute on function public.submit_request to service_role;