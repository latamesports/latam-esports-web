create table if not exists public.friend_requests(id uuid primary key default gen_random_uuid(),requester_id uuid not null references auth.users(id) on delete cascade,recipient_id uuid not null references auth.users(id) on delete cascade,status text not null default 'pending' check(status in('pending','accepted','rejected','cancelled')),created_at timestamptz not null default now(),check(requester_id<>recipient_id));alter table public.friend_requests add column if not exists updated_at timestamptz not null default now();
create unique index if not exists friend_requests_pending_pair on public.friend_requests(least(requester_id,recipient_id),greatest(requester_id,recipient_id)) where status='pending';create table if not exists public.friendships(user_one uuid not null references auth.users(id) on delete cascade,user_two uuid not null references auth.users(id) on delete cascade,created_at timestamptz not null default now(),primary key(user_one,user_two),check(user_one<user_two));create table if not exists public.user_blocks(blocker_id uuid not null references auth.users(id) on delete cascade,blocked_id uuid not null references auth.users(id) on delete cascade,created_at timestamptz default now(),primary key(blocker_id,blocked_id),check(blocker_id<>blocked_id));create table if not exists public.conversations(id uuid primary key default gen_random_uuid(),user_one uuid not null references auth.users(id) on delete cascade,user_two uuid not null references auth.users(id) on delete cascade,created_at timestamptz default now(),unique(user_one,user_two),check(user_one<user_two));create table if not exists public.direct_messages(id uuid primary key default gen_random_uuid(),conversation_id uuid not null references public.conversations(id) on delete cascade,sender_id uuid not null references auth.users(id) on delete cascade,body text not null check(length(trim(body)) between 1 and 2000),created_at timestamptz default now());alter table public.friend_requests enable row level security;alter table public.friendships enable row level security;alter table public.user_blocks enable row level security;alter table public.conversations enable row level security;alter table public.direct_messages enable row level security;revoke all on public.friend_requests,public.friendships,public.user_blocks,public.conversations,public.direct_messages from anon,authenticated;grant select,insert on public.friend_requests to authenticated;grant select on public.friendships,public.conversations,public.direct_messages to authenticated;grant insert on public.direct_messages to authenticated;grant select,insert,delete on public.user_blocks to authenticated;create policy fr_read on public.friend_requests for select to authenticated using(requester_id=auth.uid() or recipient_id=auth.uid());create policy fr_insert on public.friend_requests for insert to authenticated with check(requester_id=auth.uid() and status='pending' and not exists(select 1 from public.user_blocks b where (b.blocker_id=requester_id and b.blocked_id=recipient_id) or (b.blocker_id=recipient_id and b.blocked_id=requester_id)));create policy fs_read on public.friendships for select to authenticated using(user_one=auth.uid() or user_two=auth.uid());create policy ub_read on public.user_blocks for select to authenticated using(blocker_id=auth.uid());create policy ub_insert on public.user_blocks for insert to authenticated with check(blocker_id=auth.uid());create policy ub_delete on public.user_blocks for delete to authenticated using(blocker_id=auth.uid());create policy conv_read on public.conversations for select to authenticated using(user_one=auth.uid() or user_two=auth.uid());create policy dm_read on public.direct_messages for select to authenticated using(exists(select 1 from public.conversations c where c.id=conversation_id and (c.user_one=auth.uid() or c.user_two=auth.uid())));create policy dm_insert on public.direct_messages for insert to authenticated with check(sender_id=auth.uid() and exists(select 1 from public.conversations c where c.id=conversation_id and (c.user_one=auth.uid() or c.user_two=auth.uid()) and not exists(select 1 from public.user_blocks b where (b.blocker_id=c.user_one and b.blocked_id=c.user_two) or (b.blocker_id=c.user_two and b.blocked_id=c.user_one))));create or replace function public.friend_request_action(p_request_id uuid,p_action text) returns boolean language plpgsql security definer set search_path='' as $$ declare r public.friend_requests%rowtype;u uuid:=auth.uid();begin if u is null or p_action not in('accept','reject','cancel') then raise exception 'Acción no permitida';end if;select * into r from public.friend_requests where id=p_request_id for update;if not found or r.status<>'pending' then raise exception 'Solicitud no disponible';end if;if (p_action='cancel' and r.requester_id<>u) or (p_action<>'cancel' and r.recipient_id<>u) then raise exception 'No autorizado';end if;if p_action='accept' then if exists(select 1 from public.user_blocks b where (b.blocker_id=r.requester_id and b.blocked_id=r.recipient_id) or (b.blocker_id=r.recipient_id and b.blocked_id=r.requester_id)) then raise exception 'Solicitud bloqueada';end if;insert into public.friendships values(least(r.requester_id,r.recipient_id),greatest(r.requester_id,r.recipient_id),now()) on conflict do nothing;end if;update public.friend_requests set status=case p_action when 'accept' then 'accepted' when 'reject' then 'rejected' else 'cancelled' end,updated_at=now() where id=p_request_id;
 if p_action='accept' then insert into public.notifications(user_id,actor_id,type,title,body,href,entity_type,entity_id) values(r.requester_id,r.recipient_id,'friend_accepted','Solicitud aceptada','Tu solicitud de amistad fue aceptada.','amigos.html','friend_request',r.id);end if;
 return true;end $$;create or replace function public.open_direct_conversation(p_other_user uuid) returns uuid language plpgsql security definer set search_path='' as $$ declare u uuid:=auth.uid();v uuid;begin if u is null or p_other_user is null or u=p_other_user then raise exception 'Usuario no válido';end if;if not exists(select 1 from public.friendships where user_one=least(u,p_other_user) and user_two=greatest(u,p_other_user)) then raise exception 'Solo amistades aceptadas';end if;if exists(select 1 from public.user_blocks where (blocker_id=u and blocked_id=p_other_user) or (blocker_id=p_other_user and blocked_id=u)) then raise exception 'Conversación bloqueada';end if;insert into public.conversations(user_one,user_two) values(least(u,p_other_user),greatest(u,p_other_user)) on conflict(user_one,user_two) do update set user_one=excluded.user_one returning id into v;return v;end $$;revoke all on function public.friend_request_action(uuid,text),public.open_direct_conversation(uuid) from public,anon;grant execute on function public.friend_request_action(uuid,text),public.open_direct_conversation(uuid) to authenticated;revoke execute on function public.apply_team_disband_cooldown(),public.apply_team_leave_cooldown(),public.enforce_single_team_membership(),public.notify_team_member_events(),public.prevent_multiple_team_creation(),public.set_community_message_sender() from public,anon,authenticated;

create table if not exists public.platform_reports(id uuid primary key default gen_random_uuid(),reporter_id uuid not null references auth.users(id) on delete cascade,target_type text not null check(target_type in('player','team','message','team_message')),target_id uuid,reason text not null check(length(trim(reason)) between 3 and 80),details text check(details is null or length(details)<=1000),status text not null default 'open' check(status in('open','reviewed','dismissed','actioned')),created_at timestamptz not null default now(),resolved_at timestamptz,resolved_by uuid references auth.users(id) on delete set null,resolution_note text);
create index if not exists platform_reports_status_created on public.platform_reports(status,created_at desc);
create table if not exists public.admin_action_log(id uuid primary key default gen_random_uuid(),admin_id uuid not null references auth.users(id) on delete restrict,action text not null,target_type text not null,target_id uuid,report_id uuid references public.platform_reports(id) on delete set null,note text,created_at timestamptz not null default now());
alter table public.platform_reports enable row level security;alter table public.admin_action_log enable row level security;
revoke all on public.platform_reports,public.admin_action_log from anon,authenticated;grant select,insert on public.platform_reports to authenticated;grant select on public.admin_action_log to authenticated;
drop policy if exists platform_reports_own_read on public.platform_reports;create policy platform_reports_own_read on public.platform_reports for select to authenticated using(reporter_id=(select auth.uid()) or exists(select 1 from public.admin_users a where a.user_id=(select auth.uid())));
drop policy if exists platform_reports_own_insert on public.platform_reports;create policy platform_reports_own_insert on public.platform_reports for insert to authenticated with check(reporter_id=(select auth.uid()) and status='open' and resolved_at is null and resolved_by is null);
drop policy if exists admin_action_log_admin_read on public.admin_action_log;create policy admin_action_log_admin_read on public.admin_action_log for select to authenticated using(exists(select 1 from public.admin_users a where a.user_id=(select auth.uid())));
create or replace function public.submit_platform_report(p_target_type text,p_target_id uuid,p_reason text,p_details text default '') returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();v uuid;begin
if u is null then raise exception 'Debes iniciar sesión';end if;
if p_target_type not in('player','team','message','team_message') or p_target_id is null or length(trim(coalesce(p_reason,''))) not between 3 and 80 or length(coalesce(p_details,''))>1000 then raise exception 'Datos del reporte no válidos';end if;
if p_target_type='player' and p_target_id=u then raise exception 'No puedes reportarte a ti mismo';end if;
if exists(select 1 from public.platform_reports r where r.reporter_id=u and r.target_type=p_target_type and r.target_id=p_target_id and r.status='open' and r.created_at>now()-interval '24 hours') then raise exception 'Ya tienes un reporte abierto sobre este elemento';end if;
insert into public.platform_reports(reporter_id,target_type,target_id,reason,details) values(u,p_target_type,p_target_id,trim(p_reason),nullif(trim(coalesce(p_details,'')),'')) returning id into v;return v;end $$;
create or replace function public.resolve_platform_report(p_report_id uuid,p_status text,p_note text default '') returns boolean language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();r public.platform_reports%rowtype;begin
if u is null or not private.has_admin_permission('moderation.manage') then raise exception 'No autorizado';end if;
if p_status not in('reviewed','dismissed','actioned') or length(coalesce(p_note,''))>1000 then raise exception 'Estado no válido';end if;
select * into r from public.platform_reports where id=p_report_id for update;if not found then raise exception 'Reporte no encontrado';end if;
update public.platform_reports set status=p_status,resolved_at=now(),resolved_by=u,resolution_note=nullif(trim(coalesce(p_note,'')),'') where id=p_report_id;
insert into public.admin_action_log(admin_id,action,target_type,target_id,report_id,note) values(u,'report_'||p_status,r.target_type,r.target_id,r.id,nullif(trim(coalesce(p_note,'')),''));
return true;end $$;
create or replace function public.block_platform_user(p_other_user uuid) returns boolean language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();begin if u is null or p_other_user is null or p_other_user=u then raise exception 'Usuario no válido';end if;
insert into public.user_blocks(blocker_id,blocked_id) values(u,p_other_user) on conflict do nothing;
delete from public.friendships where user_one=least(u,p_other_user) and user_two=greatest(u,p_other_user);
update public.friend_requests set status='cancelled' where status='pending' and ((requester_id=u and recipient_id=p_other_user) or (requester_id=p_other_user and recipient_id=u));return true;end $$;
create or replace function public.remove_platform_friend(p_other_user uuid) returns boolean language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();begin if u is null or p_other_user is null or p_other_user=u then raise exception 'Usuario no válido';end if;delete from public.friendships where user_one=least(u,p_other_user) and user_two=greatest(u,p_other_user);return found;end $$;
revoke all on function public.submit_platform_report(text,uuid,text,text),public.resolve_platform_report(uuid,text,text),public.block_platform_user(uuid),public.remove_platform_friend(uuid) from public,anon;
grant execute on function public.submit_platform_report(text,uuid,text,text),public.resolve_platform_report(uuid,text,text),public.block_platform_user(uuid),public.remove_platform_friend(uuid) to authenticated;
drop policy if exists dm_read on public.direct_messages;create policy dm_read on public.direct_messages for select to authenticated using(exists(select 1 from public.conversations c where c.id=conversation_id and (c.user_one=(select auth.uid()) or c.user_two=(select auth.uid())) and not exists(select 1 from public.user_blocks b where (b.blocker_id=c.user_one and b.blocked_id=c.user_two) or (b.blocker_id=c.user_two and b.blocked_id=c.user_one))));
drop policy if exists conv_read on public.conversations;create policy conv_read on public.conversations for select to authenticated using((user_one=(select auth.uid()) or user_two=(select auth.uid())) and not exists(select 1 from public.user_blocks b where (b.blocker_id=user_one and b.blocked_id=user_two) or (b.blocker_id=user_two and b.blocked_id=user_one)));
create or replace function public.notify_social_events() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_table_name='friend_requests' then
  if new.status='pending' then
   insert into public.notifications(user_id,actor_id,type,title,body,href,entity_type,entity_id) values(new.recipient_id,new.requester_id,'friend_request','Nueva solicitud de amistad','Tienes una nueva solicitud de amistad.','amigos.html','friend_request',new.id);
  end if;
 elsif tg_table_name='direct_messages' then
  insert into public.notifications(user_id,actor_id,type,title,body,href,entity_type,entity_id) select case when c.user_one=new.sender_id then c.user_two else c.user_one end,new.sender_id,'direct_message','Nuevo mensaje privado','Tienes un nuevo mensaje.','amigos.html','conversation',c.id from public.conversations c where c.id=new.conversation_id;
 end if;return new;
end $$;
revoke all on function public.notify_social_events() from public,anon,authenticated;
drop trigger if exists trg_notify_friend_request on public.friend_requests;create trigger trg_notify_friend_request after insert on public.friend_requests for each row execute function public.notify_social_events();
drop trigger if exists trg_notify_direct_message on public.direct_messages;create trigger trg_notify_direct_message after insert on public.direct_messages for each row execute function public.notify_social_events();


-- Tournament capacity and result integrity are enforced in PostgreSQL, not just in the browser.
create index if not exists tournament_entries_capacity_idx on public.tournament_entries(tournament_id,status);
create index if not exists matches_tournament_schedule_idx on public.matches(tournament_id,scheduled_at);
create or replace function public.guard_tournament_entry() returns trigger language plpgsql security definer set search_path='' as $$
declare t public.tournaments%rowtype; n integer;
begin
 if new.status in('pending','approved') then
  perform pg_advisory_xact_lock(hashtextextended(new.tournament_id::text,0));
  select * into t from public.tournaments where id=new.tournament_id for update;
  if not found or t.status<>'open' then raise exception 'Las inscripciones de este torneo no están abiertas';end if;
  select count(*) into n from public.tournament_entries te where te.tournament_id=new.tournament_id and te.status in('pending','approved') and (tg_op='INSERT' or te.id<>new.id);
  if t.max_teams is not null and n>=t.max_teams then raise exception 'El torneo alcanzó su cupo máximo';end if;
 end if;return new;
end $$;
revoke all on function public.guard_tournament_entry() from public,anon,authenticated;
drop trigger if exists trg_guard_tournament_entry on public.tournament_entries;
create trigger trg_guard_tournament_entry before insert or update of status,tournament_id on public.tournament_entries for each row execute function public.guard_tournament_entry();
create or replace function public.guard_match_participants() returns trigger language plpgsql security definer set search_path='' as $$
declare a boolean;b boolean;
begin
 if new.team_a=new.team_b then raise exception 'Un enfrentamiento requiere dos equipos distintos';end if;
 select exists(select 1 from public.tournament_entries e where e.tournament_id=new.tournament_id and e.team_id=new.team_a and e.status='approved') into a;
 select exists(select 1 from public.tournament_entries e where e.tournament_id=new.tournament_id and e.team_id=new.team_b and e.status='approved') into b;
 if not a or not b then raise exception 'Ambos equipos deben tener inscripción aprobada en este torneo';end if;
 return new;
end $$;
revoke all on function public.guard_match_participants() from public,anon,authenticated;
drop trigger if exists trg_guard_match_participants on public.matches;
create trigger trg_guard_match_participants before insert or update of tournament_id,team_a,team_b on public.matches for each row execute function public.guard_match_participants();
create or replace function public.guard_match_result() returns trigger language plpgsql security definer set search_path='' as $$
declare m public.matches%rowtype;
begin
 if new.team_a_score<0 or new.team_b_score<0 then raise exception 'Los marcadores no pueden ser negativos';end if;
 select * into m from public.matches where id=new.match_id;
 if not found then raise exception 'Partido no encontrado';end if;
 if new.team_a_score=new.team_b_score then
  if new.winner_team_id is not null then raise exception 'Un empate no puede tener equipo ganador';end if;
 elsif new.winner_team_id is distinct from (case when new.team_a_score>new.team_b_score then m.team_a else m.team_b end) then
  raise exception 'El ganador no coincide con el marcador registrado';
 end if;return new;
end $$;
revoke all on function public.guard_match_result() from public,anon,authenticated;
drop trigger if exists trg_guard_match_result on public.match_results;
create trigger trg_guard_match_result before insert or update on public.match_results for each row execute function public.guard_match_result();


create or replace function public.notify_tournament_events() returns trigger language plpgsql security definer set search_path='' as $$
declare v_title text;v_body text;
begin
 if tg_table_name='tournament_entries' then
  if old.status is distinct from new.status and new.status in('approved','rejected') then
   v_title:=case when new.status='approved' then 'Inscripción aprobada' else 'Inscripción rechazada' end;
   v_body:=case when new.status='approved' then 'La inscripción de tu equipo fue aprobada.' else 'La inscripción de tu equipo fue rechazada.' end;
   insert into public.notifications(user_id,type,title,body,href,entity_type,entity_id) values(new.submitted_by,'tournament_entry',v_title,v_body,'torneos.html','tournament_entry',new.id);
  end if;
 elsif tg_table_name='matches' then
  insert into public.notifications(user_id,type,title,body,href,entity_type,entity_id) select distinct t.captain_id,'match_scheduled','Partido programado','Tu equipo tiene un enfrentamiento programado.','torneos.html','match',new.id from public.teams t where t.id in(new.team_a,new.team_b) and t.captain_id is not null;
 end if;return new;
end $$;
revoke all on function public.notify_tournament_events() from public,anon,authenticated;
drop trigger if exists trg_notify_tournament_entry on public.tournament_entries;create trigger trg_notify_tournament_entry after update of status on public.tournament_entries for each row execute function public.notify_tournament_events();
drop trigger if exists trg_notify_match_scheduled on public.matches;create trigger trg_notify_match_scheduled after insert on public.matches for each row execute function public.notify_tournament_events();

create or replace function public.unblock_platform_user(p_other_user uuid) returns boolean language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();begin if u is null or p_other_user is null or p_other_user=u then raise exception 'Usuario no válido';end if;delete from public.user_blocks where blocker_id=u and blocked_id=p_other_user;return found;end $$;
revoke all on function public.unblock_platform_user(uuid) from public,anon;grant execute on function public.unblock_platform_user(uuid) to authenticated;


-- Immutable history of score submissions and corrections.
create table if not exists public.match_result_history(
 id uuid primary key default gen_random_uuid(),
 match_id uuid not null references public.matches(id) on delete cascade,
 changed_by uuid references auth.users(id) on delete set null,
 action text not null check(action in('created','updated')),
 old_result jsonb,
 new_result jsonb not null,
 created_at timestamptz not null default now()
);
create index if not exists match_result_history_match_created on public.match_result_history(match_id,created_at desc);
alter table public.match_result_history enable row level security;
revoke all on public.match_result_history from anon,authenticated;
grant select on public.match_result_history to authenticated;
drop policy if exists match_result_history_admin_read on public.match_result_history;
create policy match_result_history_admin_read on public.match_result_history for select to authenticated using(exists(select 1 from public.admin_users a where a.user_id=(select auth.uid())));
create or replace function public.audit_match_result() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='INSERT' then
  insert into public.match_result_history(match_id,changed_by,action,new_result) values(new.match_id,new.validated_by,'created',to_jsonb(new));
 else
  insert into public.match_result_history(match_id,changed_by,action,old_result,new_result) values(new.match_id,new.validated_by,'updated',to_jsonb(old),to_jsonb(new));
 end if;return new;
end $$;
revoke all on function public.audit_match_result() from public,anon,authenticated;
drop trigger if exists trg_audit_match_result on public.match_results;
create trigger trg_audit_match_result after insert or update on public.match_results for each row execute function public.audit_match_result();
create or replace function public.notify_match_result() returns trigger language plpgsql security definer set search_path='' as $$
declare m public.matches%rowtype;v_body text;
begin
 select * into m from public.matches where id=new.match_id;
 v_body:='Resultado final: '||new.team_a_score::text||' - '||new.team_b_score::text||'.';
 insert into public.notifications(user_id,type,title,body,href,entity_type,entity_id)
 select distinct t.captain_id,'match_result','Resultado publicado',v_body,'torneos.html','match',m.id from public.teams t where t.id in(m.team_a,m.team_b) and t.captain_id is not null;
 return new;
end $$;
revoke all on function public.notify_match_result() from public,anon,authenticated;
drop trigger if exists trg_notify_match_result on public.match_results;
create trigger trg_notify_match_result after insert or update on public.match_results for each row execute function public.notify_match_result();


-- Granular staff permissions. Existing role=admin keeps its current full operational access.
create schema if not exists private;
revoke all on schema private from public,anon,authenticated;
grant usage on schema private to authenticated;
create table if not exists public.admin_role_permissions(
 role text not null,
 permission text not null,
 primary key(role,permission)
);
alter table public.admin_role_permissions enable row level security;
revoke all on public.admin_role_permissions from public,anon,authenticated;
insert into public.admin_role_permissions(role,permission) values
 ('owner','*'),('admin','*'),
 ('moderator','moderation.manage'),
 ('tournament_operator','tournaments.manage'),('tournament_operator','results.manage')
on conflict do nothing;
create or replace function private.has_admin_permission(p_permission text) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(
  select 1 from public.admin_users a
  join public.admin_role_permissions rp on rp.role=a.role
  where a.user_id=(select auth.uid()) and (rp.permission='*' or rp.permission=p_permission)
 )
$$;
revoke all on function private.has_admin_permission(text) from public,anon;
grant execute on function private.has_admin_permission(text) to authenticated;
drop policy if exists "Admins can manage teams" on public.teams;
create policy "Admins can manage teams" on public.teams for all to authenticated using(private.has_admin_permission('teams.manage')) with check(private.has_admin_permission('teams.manage'));
drop policy if exists "Admins can manage tournaments" on public.tournaments;
create policy "Admins can manage tournaments" on public.tournaments for all to authenticated using(private.has_admin_permission('tournaments.manage')) with check(private.has_admin_permission('tournaments.manage'));
drop policy if exists "Admins can manage registrations" on public.tournament_registrations;
create policy "Admins can manage registrations" on public.tournament_registrations for all to authenticated using(private.has_admin_permission('tournaments.manage')) with check(private.has_admin_permission('tournaments.manage'));
drop policy if exists tournament_entries_admin_delete on public.tournament_entries;
create policy tournament_entries_admin_delete on public.tournament_entries for delete to authenticated using(private.has_admin_permission('tournaments.manage'));
drop policy if exists tournament_entries_admin_update on public.tournament_entries;
create policy tournament_entries_admin_update on public.tournament_entries for update to authenticated using(private.has_admin_permission('tournaments.manage')) with check(private.has_admin_permission('tournaments.manage'));
drop policy if exists matches_admin_write on public.matches;
create policy matches_admin_write on public.matches for all to authenticated using(private.has_admin_permission('results.manage')) with check(private.has_admin_permission('results.manage'));
drop policy if exists match_results_admin_write on public.match_results;
create policy match_results_admin_write on public.match_results for all to authenticated using(private.has_admin_permission('results.manage')) with check(private.has_admin_permission('results.manage'));
drop policy if exists player_stats_admin_manage on public.player_stats;
create policy player_stats_admin_manage on public.player_stats for all to authenticated using(private.has_admin_permission('results.manage')) with check(private.has_admin_permission('results.manage'));
drop policy if exists news_admin_write on public.news;
create policy news_admin_write on public.news for all to authenticated using(private.has_admin_permission('community.manage')) with check(private.has_admin_permission('community.manage'));
drop policy if exists community_interest_admin_read on public.community_interest;
create policy community_interest_admin_read on public.community_interest for select to authenticated using(private.has_admin_permission('community.manage'));
drop policy if exists profiles_admin_read on public.profiles;
create policy profiles_admin_read on public.profiles for select to authenticated using(private.has_admin_permission('profiles.view'));
drop policy if exists platform_reports_own_read on public.platform_reports;
create policy platform_reports_own_read on public.platform_reports for select to authenticated using(reporter_id=(select auth.uid()) or private.has_admin_permission('moderation.manage'));
drop policy if exists admin_action_log_admin_read on public.admin_action_log;
create policy admin_action_log_admin_read on public.admin_action_log for select to authenticated using(private.has_admin_permission('moderation.manage'));


-- Force reports through the validated RPC and apply server-side anti-spam limits.
revoke insert on public.platform_reports from authenticated;
drop policy if exists platform_reports_own_insert on public.platform_reports;
create or replace function public.guard_friend_request_rate() returns trigger language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 perform pg_advisory_xact_lock(hashtextextended(new.requester_id::text,0));
 select count(*) into n from public.friend_requests f where f.requester_id=new.requester_id and f.created_at>now()-interval '24 hours';
 if n>=30 then raise exception 'Has alcanzado el límite diario de solicitudes de amistad';end if;return new;
end $$;
revoke all on function public.guard_friend_request_rate() from public,anon,authenticated;
drop trigger if exists trg_friend_request_rate on public.friend_requests;
create trigger trg_friend_request_rate before insert on public.friend_requests for each row execute function public.guard_friend_request_rate();
create or replace function public.guard_direct_message_rate() returns trigger language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 perform pg_advisory_xact_lock(hashtextextended(new.sender_id::text,0));
 select count(*) into n from public.direct_messages m where m.sender_id=new.sender_id and m.created_at>now()-interval '60 seconds';
 if n>=20 then raise exception 'Espera un momento antes de enviar más mensajes';end if;return new;
end $$;
revoke all on function public.guard_direct_message_rate() from public,anon,authenticated;
drop trigger if exists trg_direct_message_rate on public.direct_messages;
create trigger trg_direct_message_rate before insert on public.direct_messages for each row execute function public.guard_direct_message_rate();
create or replace function public.guard_community_message_rate() returns trigger language plpgsql security definer set search_path='' as $$
declare n integer;
begin
 if new.user_id is null then raise exception 'Inicia sesión para publicar';end if;
 perform pg_advisory_xact_lock(hashtextextended(new.user_id::text,0));
 select count(*) into n from public.community_messages m where m.user_id=new.user_id and m.created_at>now()-interval '60 seconds';
 if n>=6 then raise exception 'Espera un momento antes de enviar otro mensaje';end if;return new;
end $$;
revoke all on function public.guard_community_message_rate() from public,anon,authenticated;
drop trigger if exists trg_community_message_rate on public.community_messages;
create trigger trg_community_message_rate before insert on public.community_messages for each row execute function public.guard_community_message_rate();


-- Cover existing foreign keys used in joins, cascades and moderation lookups.
create index if not exists community_messages_user_id_idx on public.community_messages(user_id);
create index if not exists match_results_validated_by_idx on public.match_results(validated_by);
create index if not exists match_results_winner_team_id_idx on public.match_results(winner_team_id);
create index if not exists matches_team_a_idx on public.matches(team_a);
create index if not exists matches_team_b_idx on public.matches(team_b);
create index if not exists matches_tournament_id_idx on public.matches(tournament_id);
create index if not exists news_created_by_idx on public.news(created_by);
create index if not exists notifications_actor_id_idx on public.notifications(actor_id);
create index if not exists teams_captain_id_idx on public.teams(captain_id);
create index if not exists teams_created_by_idx on public.teams(created_by);
create index if not exists tournament_entries_submitted_by_idx on public.tournament_entries(submitted_by);
create index if not exists tournament_entries_team_id_idx on public.tournament_entries(team_id);
create index if not exists tournament_registrations_team_id_idx on public.tournament_registrations(team_id);
create index if not exists tournaments_created_by_idx on public.tournaments(created_by);
-- Cache auth.uid() once per statement in policies instead of recalculating it per row.
do $$
declare p record;u text;c text;s text;
begin
 for p in select schemaname,tablename,policyname,qual,with_check from pg_policies where schemaname='public' loop
  u:=p.qual;c:=p.with_check;
  if u is not null and position('select auth.uid()' in lower(u))=0 then u:=replace(u,'auth.uid()','(select auth.uid())');end if;
  if c is not null and position('select auth.uid()' in lower(c))=0 then c:=replace(c,'auth.uid()','(select auth.uid())');end if;
  if u is distinct from p.qual or c is distinct from p.with_check then
   s:=format('alter policy %I on %I.%I',p.policyname,p.schemaname,p.tablename);
   if u is not null then s:=s||' using ('||u||')';end if;
   if c is not null then s:=s||' with check ('||c||')';end if;
   execute s;
  end if;
 end loop;
end $$;


-- Consolidate permissive RLS policies so read policies do not overlap broad ALL policies.
drop policy if exists "Admins can manage teams" on public.teams;
drop policy if exists teams_captain_create on public.teams;
create policy teams_captain_create on public.teams for insert to authenticated with check(
 (captain_id=(select auth.uid()) and created_by=(select auth.uid())) or private.has_admin_permission('teams.manage')
);
drop policy if exists teams_captain_update on public.teams;
create policy teams_captain_update on public.teams for update to authenticated
 using(captain_id=(select auth.uid()) or created_by=(select auth.uid()) or private.has_admin_permission('teams.manage'))
 with check(captain_id=(select auth.uid()) or created_by=(select auth.uid()) or private.has_admin_permission('teams.manage'));
drop policy if exists teams_creator_delete on public.teams;
create policy teams_creator_delete on public.teams for delete to authenticated using(created_by=(select auth.uid()) or private.has_admin_permission('teams.manage'));
drop policy if exists teams_public_or_member_read on public.teams;
create policy teams_public_or_member_read on public.teams for select to anon,authenticated using(is_public is true or captain_id=(select auth.uid()) or created_by=(select auth.uid()) or private.has_admin_permission('teams.manage'));

drop policy if exists "Admins can manage tournaments" on public.tournaments;
create policy tournaments_admin_insert on public.tournaments for insert to authenticated with check(private.has_admin_permission('tournaments.manage'));
create policy tournaments_admin_update on public.tournaments for update to authenticated using(private.has_admin_permission('tournaments.manage')) with check(private.has_admin_permission('tournaments.manage'));
create policy tournaments_admin_delete on public.tournaments for delete to authenticated using(private.has_admin_permission('tournaments.manage'));
drop policy if exists tournaments_public_read on public.tournaments;
create policy tournaments_public_read on public.tournaments for select to anon,authenticated using(status<>'draft' or private.has_admin_permission('tournaments.manage'));

drop policy if exists matches_admin_write on public.matches;
create policy matches_admin_insert on public.matches for insert to authenticated with check(private.has_admin_permission('results.manage'));
create policy matches_admin_update on public.matches for update to authenticated using(private.has_admin_permission('results.manage')) with check(private.has_admin_permission('results.manage'));
create policy matches_admin_delete on public.matches for delete to authenticated using(private.has_admin_permission('results.manage'));

drop policy if exists match_results_admin_write on public.match_results;
create policy match_results_admin_insert on public.match_results for insert to authenticated with check(private.has_admin_permission('results.manage'));
create policy match_results_admin_update on public.match_results for update to authenticated using(private.has_admin_permission('results.manage')) with check(private.has_admin_permission('results.manage'));
create policy match_results_admin_delete on public.match_results for delete to authenticated using(private.has_admin_permission('results.manage'));

drop policy if exists news_admin_write on public.news;
create policy news_admin_insert on public.news for insert to authenticated with check(private.has_admin_permission('community.manage'));
create policy news_admin_update on public.news for update to authenticated using(private.has_admin_permission('community.manage')) with check(private.has_admin_permission('community.manage'));
create policy news_admin_delete on public.news for delete to authenticated using(private.has_admin_permission('community.manage'));
drop policy if exists news_public_published_read on public.news;
create policy news_public_published_read on public.news for select to anon,authenticated using(published is true or private.has_admin_permission('community.manage'));

drop policy if exists player_stats_admin_manage on public.player_stats;
create policy player_stats_admin_insert on public.player_stats for insert to authenticated with check(private.has_admin_permission('results.manage'));
create policy player_stats_admin_update on public.player_stats for update to authenticated using(private.has_admin_permission('results.manage')) with check(private.has_admin_permission('results.manage'));
create policy player_stats_admin_delete on public.player_stats for delete to authenticated using(private.has_admin_permission('results.manage'));
drop policy if exists player_stats_public_opt_in_read on public.player_stats;
create policy player_stats_public_opt_in_read on public.player_stats for select to anon,authenticated using(
 private.has_admin_permission('results.manage') or exists(select 1 from public.player_directory_public d where d.id=player_stats.user_id and d.stats_public is true)
);

drop policy if exists profiles_admin_read on public.profiles;
drop policy if exists "Users can view own profile" on public.profiles;
create policy "Users can view own profile" on public.profiles for select to authenticated using(id=(select auth.uid()) or private.has_admin_permission('profiles.view'));


-- Split anonymous public reads from authenticated staff checks (private schema is not exposed to anon).
drop policy if exists teams_public_or_member_read on public.teams;
drop policy if exists teams_public_read on public.teams;
drop policy if exists teams_authenticated_read on public.teams;
create policy teams_public_read on public.teams for select to anon using(is_public is true);
create policy teams_authenticated_read on public.teams for select to authenticated using(is_public is true or captain_id=(select auth.uid()) or created_by=(select auth.uid()) or private.has_admin_permission('teams.manage'));

drop policy if exists tournaments_public_read on public.tournaments;
drop policy if exists tournaments_public_anon_read on public.tournaments;
drop policy if exists tournaments_authenticated_read on public.tournaments;
create policy tournaments_public_anon_read on public.tournaments for select to anon using(status<>'draft');
create policy tournaments_authenticated_read on public.tournaments for select to authenticated using(status<>'draft' or private.has_admin_permission('tournaments.manage'));

drop policy if exists news_public_published_read on public.news;
drop policy if exists news_public_anon_read on public.news;
drop policy if exists news_authenticated_read on public.news;
create policy news_public_anon_read on public.news for select to anon using(published is true);
create policy news_authenticated_read on public.news for select to authenticated using(published is true or private.has_admin_permission('community.manage'));

drop policy if exists player_stats_public_opt_in_read on public.player_stats;
drop policy if exists player_stats_public_anon_read on public.player_stats;
drop policy if exists player_stats_authenticated_read on public.player_stats;
create policy player_stats_public_anon_read on public.player_stats for select to anon using(exists(select 1 from public.player_directory_public d where d.id=player_stats.user_id and d.stats_public is true));
create policy player_stats_authenticated_read on public.player_stats for select to authenticated using(private.has_admin_permission('results.manage') or exists(select 1 from public.player_directory_public d where d.id=player_stats.user_id and d.stats_public is true));
