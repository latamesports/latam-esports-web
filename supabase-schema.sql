-- LATAM ESPORTS WEB. Ejecutar en Supabase > SQL Editor antes de activar la web.
create extension if not exists pgcrypto;
create table if not exists public.profiles(id uuid primary key references auth.users(id) on delete cascade,gamer_tag text not null default 'Jugador',country text,avatar_url text,bio text,main_games text[] not null default '{}',is_public boolean not null default false,show_gamer_tag boolean not null default false,show_country boolean not null default true,show_games boolean not null default false,created_at timestamptz default now(),updated_at timestamptz default now());
create table if not exists public.teams(id uuid primary key default gen_random_uuid(),name text not null,tag text,game text not null,description text,created_by uuid not null references auth.users(id),is_public boolean default true,created_at timestamptz default now());
create table if not exists public.team_members(id uuid primary key default gen_random_uuid(),team_id uuid references public.teams(id) on delete cascade,user_id uuid references auth.users(id) on delete cascade,role text default 'player' check(role in('captain','player')),status text default 'active' check(status in('invited','active','rejected','left')),created_at timestamptz default now(),unique(team_id,user_id));
create table if not exists public.tournaments(id uuid primary key default gen_random_uuid(),title text not null,game text not null,description text,format text,rules text,status text default 'draft' check(status in('draft','open','closed','completed')),start_at timestamptz,max_teams int,created_by uuid references auth.users(id),created_at timestamptz default now());
create table if not exists public.tournament_entries(id uuid primary key default gen_random_uuid(),tournament_id uuid references public.tournaments(id) on delete cascade,team_id uuid references public.teams(id) on delete cascade,submitted_by uuid references auth.users(id),status text default 'pending' check(status in('pending','approved','rejected')),created_at timestamptz default now(),unique(tournament_id,team_id));
create table if not exists public.matches(id uuid primary key default gen_random_uuid(),tournament_id uuid references public.tournaments(id) on delete cascade,round_label text default 'Ronda 1',team_a uuid references public.teams(id),team_b uuid references public.teams(id),scheduled_at timestamptz,status text default 'scheduled');
create table if not exists public.match_results(id uuid primary key default gen_random_uuid(),match_id uuid unique references public.matches(id) on delete cascade,team_a_score int default 0,team_b_score int default 0,winner_team_id uuid references public.teams(id),validated_by uuid references auth.users(id));
create table if not exists public.player_stats(user_id uuid references auth.users(id) on delete cascade,game text,points int default 0,wins int default 0,losses int default 0,updated_at timestamptz default now(),primary key(user_id,game));
create table if not exists public.news(id uuid primary key default gen_random_uuid(),title text not null,summary text,body text,published boolean default false,created_by uuid references auth.users(id),created_at timestamptz default now());
create table if not exists public.community_interest(id uuid primary key default gen_random_uuid(),gamer_name text not null,email text not null,country text not null,game text,participation_role text,consent boolean default true,created_at timestamptz default now());
create table if not exists public.admin_users(user_id uuid primary key references auth.users(id) on delete cascade,role text default 'admin' check(role in('owner','admin','moderator')));
create table if not exists public.admin_audit_log(id bigint generated always as identity primary key,actor_id uuid references auth.users(id),action text,entity text,entity_id text,details jsonb,created_at timestamptz default now());
-- Compatibilidad con tablas creadas en etapas anteriores del proyecto.
alter table public.profiles add column if not exists gamer_tag text default 'Jugador';
alter table public.profiles add column if not exists country text;
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles add column if not exists bio text;
alter table public.profiles add column if not exists main_games text[] not null default '{}';
alter table public.profiles add column if not exists is_public boolean not null default true;
alter table public.profiles add column if not exists show_gamer_tag boolean not null default true;
alter table public.profiles add column if not exists show_country boolean not null default true;
alter table public.profiles add column if not exists show_games boolean not null default false;
alter table public.profiles alter column is_public set default false;
alter table public.profiles alter column show_gamer_tag set default false;
alter table public.profiles alter column show_country set default true;
alter table public.profiles alter column show_games set default false;
alter table public.profiles add column if not exists created_at timestamptz default now();
alter table public.profiles add column if not exists updated_at timestamptz default now();
alter table public.teams add column if not exists tag text;
alter table public.teams add column if not exists game text;
alter table public.teams add column if not exists description text;
alter table public.teams add column if not exists created_by uuid references auth.users(id);
alter table public.teams add column if not exists is_public boolean default true;
alter table public.tournaments add column if not exists game text;
alter table public.tournaments add column if not exists description text;
alter table public.tournaments add column if not exists format text;
alter table public.tournaments add column if not exists rules text;
alter table public.tournaments add column if not exists status text default 'draft';
alter table public.tournaments add column if not exists start_at timestamptz;
alter table public.tournaments add column if not exists max_teams integer;
alter table public.tournaments add column if not exists created_by uuid references auth.users(id);
alter table public.tournaments add column if not exists created_at timestamptz default now();
alter table public.community_interest add column if not exists consent boolean default true;
alter table public.community_interest add column if not exists created_at timestamptz default now();
insert into public.profiles(id,gamer_tag) select id,coalesce(nullif(raw_user_meta_data->>'gamer_tag',''),'Jugador') from auth.users on conflict(id) do nothing;
do $begin
 if not exists(select 1 from pg_constraint where conname='player_stats_profile_fk') then
  alter table public.player_stats add constraint player_stats_profile_fk foreign key(user_id) references public.profiles(id) on delete cascade;
 end if;
end$;
create or replace function public.is_le_admin() returns boolean language sql stable security definer set search_path=public as $$select exists(select 1 from public.admin_users where user_id=auth.uid())$$;
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$begin insert into public.profiles(id,gamer_tag) values(new.id,coalesce(nullif(new.raw_user_meta_data->>'gamer_tag',''),'Jugador')) on conflict(id) do nothing;return new;end$$;
drop trigger if exists le_auth_user_created on auth.users;
create trigger le_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
do $$declare t text;begin foreach t in array array['profiles','teams','team_members','tournaments','tournament_entries','matches','match_results','player_stats','news','community_interest','admin_users','admin_audit_log'] loop execute format('alter table public.%I enable row level security',t);end loop;end$$;
drop policy if exists profiles_select on public.profiles;create policy profiles_select on public.profiles for select using(is_public or id=auth.uid() or public.is_le_admin());
drop policy if exists profiles_insert on public.profiles;create policy profiles_insert on public.profiles for insert with check(id=auth.uid());
drop policy if exists profiles_update on public.profiles;create policy profiles_update on public.profiles for update using(id=auth.uid() or public.is_le_admin()) with check(id=auth.uid() or public.is_le_admin());
drop policy if exists teams_select on public.teams;create policy teams_select on public.teams for select using(is_public or created_by=auth.uid() or public.is_le_admin() or exists(select 1 from public.team_members m where m.team_id=id and m.user_id=auth.uid()));
drop policy if exists teams_insert on public.teams;create policy teams_insert on public.teams for insert with check(created_by=auth.uid());
drop policy if exists teams_update on public.teams;create policy teams_update on public.teams for update using(created_by=auth.uid() or public.is_le_admin()) with check(created_by=auth.uid() or public.is_le_admin());
drop policy if exists teams_delete on public.teams;create policy teams_delete on public.teams for delete using(created_by=auth.uid() or public.is_le_admin());
drop policy if exists members_select on public.team_members;create policy members_select on public.team_members for select using(user_id=auth.uid() or public.is_le_admin() or exists(select 1 from public.teams t where t.id=team_id and (t.is_public or t.created_by=auth.uid())));
drop policy if exists members_insert on public.team_members;create policy members_insert on public.team_members for insert with check(public.is_le_admin() or exists(select 1 from public.teams t where t.id=team_id and t.created_by=auth.uid()));
drop policy if exists members_update on public.team_members;create policy members_update on public.team_members for update using(user_id=auth.uid() or public.is_le_admin() or exists(select 1 from public.teams t where t.id=team_id and t.created_by=auth.uid())) with check(user_id=auth.uid() or public.is_le_admin() or exists(select 1 from public.teams t where t.id=team_id and t.created_by=auth.uid()));
drop policy if exists members_delete on public.team_members;create policy members_delete on public.team_members for delete using(user_id=auth.uid() or public.is_le_admin() or exists(select 1 from public.teams t where t.id=team_id and t.created_by=auth.uid()));
drop policy if exists tournaments_select on public.tournaments;create policy tournaments_select on public.tournaments for select using(status<>'draft' or public.is_le_admin());
drop policy if exists tournaments_admin on public.tournaments;create policy tournaments_admin on public.tournaments for all using(public.is_le_admin()) with check(public.is_le_admin());
drop policy if exists entries_select on public.tournament_entries;create policy entries_select on public.tournament_entries for select using(submitted_by=auth.uid() or public.is_le_admin());
drop policy if exists entries_insert on public.tournament_entries;create policy entries_insert on public.tournament_entries for insert with check(submitted_by=auth.uid() and exists(select 1 from public.tournaments t where t.id=tournament_id and t.status='open') and exists(select 1 from public.teams t where t.id=team_id and t.created_by=auth.uid()));
drop policy if exists entries_admin on public.tournament_entries;create policy entries_admin on public.tournament_entries for update using(public.is_le_admin()) with check(public.is_le_admin());
drop policy if exists matches_select on public.matches;create policy matches_select on public.matches for select using(public.is_le_admin() or exists(select 1 from public.tournaments t where t.id=tournament_id and t.status<>'draft'));
drop policy if exists matches_admin on public.matches;create policy matches_admin on public.matches for all using(public.is_le_admin()) with check(public.is_le_admin());
drop policy if exists results_select on public.match_results;create policy results_select on public.match_results for select using(public.is_le_admin() or exists(select 1 from public.matches m join public.tournaments t on t.id=m.tournament_id where m.id=match_id and t.status<>'draft'));
drop policy if exists results_admin on public.match_results;create policy results_admin on public.match_results for all using(public.is_le_admin()) with check(public.is_le_admin());
drop policy if exists stats_select on public.player_stats;create policy stats_select on public.player_stats for select using(true);
drop policy if exists stats_admin on public.player_stats;create policy stats_admin on public.player_stats for all using(public.is_le_admin()) with check(public.is_le_admin());
drop policy if exists news_select on public.news;create policy news_select on public.news for select using(published or public.is_le_admin());
drop policy if exists news_admin on public.news;create policy news_admin on public.news for all using(public.is_le_admin()) with check(public.is_le_admin());
drop policy if exists interest_insert on public.community_interest;create policy interest_insert on public.community_interest for insert with check(consent=true);
drop policy if exists interest_admin on public.community_interest;create policy interest_admin on public.community_interest for select using(public.is_le_admin());
drop policy if exists admin_select on public.admin_users;create policy admin_select on public.admin_users for select using(user_id=auth.uid() or public.is_le_admin());
drop policy if exists audit_select on public.admin_audit_log;create policy audit_select on public.admin_audit_log for select using(public.is_le_admin());
drop policy if exists audit_insert on public.admin_audit_log;create policy audit_insert on public.admin_audit_log for insert with check(public.is_le_admin() and actor_id=auth.uid());
create or replace view public.player_directory_public with (security_invoker=true) as select id,case when show_gamer_tag then gamer_tag else 'Jugador' end gamer_tag,case when show_country then country else null end country,case when show_games then main_games else '{}'::text[] end main_games,avatar_url,bio from public.profiles where is_public=true;
-- Primer administrador: tras registrar tu cuenta, ejecuta INSERT INTO public.admin_users(user_id,role) VALUES('UUID_DE_AUTH_USERS','owner');


-- Centro de notificaciones LATAM ESPORTS
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  type text not null,
  title text not null,
  body text,
  href text,
  entity_type text,
  entity_id uuid,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_created_idx on public.notifications (user_id, created_at desc);
create index if not exists notifications_user_unread_idx on public.notifications (user_id, created_at desc) where read_at is null;
alter table public.notifications enable row level security;
revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;
drop policy if exists notifications_read_own on public.notifications;
create policy notifications_read_own on public.notifications for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists notifications_mark_own_read on public.notifications;
create policy notifications_mark_own_read on public.notifications for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create or replace function public.notify_team_member_events() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare v_team_name text; v_captain uuid; v_creator uuid; v_actor uuid := auth.uid();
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
