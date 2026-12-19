-- LATAM ESPORTS: centro de notificaciones y eventos de equipos.
-- Esta migración también está aplicada en el proyecto Supabase.
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  type text not null, title text not null, body text, href text,
  entity_type text, entity_id uuid, read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_created_idx on public.notifications(user_id,created_at desc);
create index if not exists notifications_user_unread_idx on public.notifications(user_id,created_at desc) where read_at is null;
alter table public.notifications enable row level security;
revoke all on public.notifications from anon,authenticated;
grant select on public.notifications to authenticated;
grant update(read_at) on public.notifications to authenticated;
drop policy if exists notifications_read_own on public.notifications;
create policy notifications_read_own on public.notifications for select to authenticated using(user_id=(select auth.uid()));
drop policy if exists notifications_mark_own_read on public.notifications;
create policy notifications_mark_own_read on public.notifications for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create or replace function public.notify_team_member_events() returns trigger language plpgsql security definer set search_path=pg_catalog,public as $$
declare v_team_name text; v_captain uuid; v_creator uuid; v_actor uuid:=auth.uid();
begin
 select t.name,t.captain_id,t.created_by into v_team_name,v_captain,v_creator from public.teams t where t.id=new.team_id;
 if tg_op='INSERT' and new.status='invited' then
  insert into public.notifications(user_id,actor_id,type,title,body,href,entity_type,entity_id) values(new.user_id,v_actor,'team_invitation','Nueva invitación a un equipo',coalesce(v_team_name,'Un equipo')||' te ha enviado una invitación.','equipos.html','team',new.team_id);
 elsif tg_op='UPDATE' and old.status is distinct from new.status and new.status='active' then
  if v_captain is not null and v_captain<>new.user_id and v_captain is distinct from v_actor then
   insert into public.notifications(user_id,actor_id,type,title,body,href,entity_type,entity_id) values(v_captain,v_actor,'team_invitation_accepted','Invitación aceptada','Un jugador se ha unido a '||coalesce(v_team_name,'tu equipo')||'.','equipos.html','team',new.team_id);
  end if;
  if v_creator is not null and v_creator<>new.user_id and v_creator is distinct from v_captain and v_creator is distinct from v_actor then
   insert into public.notifications(user_id,actor_id,type,title,body,href,entity_type,entity_id) values(v_creator,v_actor,'team_invitation_accepted','Invitación aceptada','Un jugador se ha unido a '||coalesce(v_team_name,'tu equipo')||'.','equipos.html','team',new.team_id);
  end if;
 end if;
 return new;
end; $$;
drop trigger if exists trg_notify_team_member_events on public.team_members;
create trigger trg_notify_team_member_events after insert or update of status on public.team_members for each row execute function public.notify_team_member_events();
comment on table public.notifications is 'Notificaciones privadas de la cuenta; solo el destinatario puede leerlas y marcarlas como leídas.';
