-- LATAM ESPORTS: habilita el estado left requerido por la salida voluntaria de equipos.
-- Ejecutado en el proyecto Supabase el 2026-12-19 y verificado en pg_constraint.
alter table public.team_members
  drop constraint if exists team_members_status_check;

alter table public.team_members
  add constraint team_members_status_check
  check (status in ('invited', 'active', 'rejected', 'left'));

comment on constraint team_members_status_check on public.team_members
  is 'Incluye left para registrar abandonos y activar el cooldown de equipo.';
