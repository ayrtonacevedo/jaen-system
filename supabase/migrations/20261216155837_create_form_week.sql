-- =========================================================
-- Migración 6: datos para mostrar el formulario
-- =========================================================

-- Devuelve la semana en curso, o ninguna fila si no hay.
create function public.get_form_week()
returns table (
  start_date  date,
  is_late     boolean,      -- true = el formulario ya cerró: la solicitud irá a la espera
  slots       timestamp[]   -- bloques de 30 min que se pueden marcar
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    w.start_date,
    w.status <> 'open' or now() >= w.form_closes_at,
    coalesce(
      (
        select array_agg(distinct g.slot order by g.slot)
        from public.shifts s
        -- De 19:00 a 21:00, cada 30 min: 19:00, 19:30, 20:00, 20:30
        cross join lateral generate_series(
          s.date + s.start_time,
          s.date + s.end_time - interval '30 minutes',
          interval '30 minutes'
        ) as g (slot)
        where s.week_id = w.id
          and s.cancelled_at is null
          and extract(isodow from s.date) in (1, 2)               -- lunes y martes
          and g.slot > (now() at time zone 'Europe/Madrid')       -- solo los que no pasaron
      ),
      '{}'
    )
  from public.weeks w
  where w.status in ('open', 'review', 'assignment', 'published');
$$;

-- Solo nuestro servidor puede llamarla.
revoke execute on function public.get_form_week from public, anon, authenticated;
grant execute on function public.get_form_week to service_role;