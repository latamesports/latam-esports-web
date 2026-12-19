alter table public.profiles
  alter column is_public set default false,
  alter column country_public set default false,
  alter column stats_public set default false,
  alter column show_country set default false,
  alter column show_games set default false,
  alter column show_gamer_tag set default false,
  alter column gamer_tag_public set default false;

drop trigger if exists keep_profile_visibility_enabled on public.profiles;
drop function if exists public.keep_profile_visibility_enabled();

create or replace function public.sync_player_directory_public()
returns trigger
language plpgsql
security definer
set search_path = 'pg_catalog', 'public'
as $function$
begin
  if not coalesce(new.is_public, false) or not coalesce(new.show_gamer_tag, false) then
    delete from public.player_directory_public where id = new.id;
    return new;
  end if;

  insert into public.player_directory_public
    (id, gamer_tag, country, main_games, avatar_url, bio, team_name, stats_public, updated_at,
     display_name, banner_url, favorite_game, play_style, platform, discord_url, tiktok_url, youtube_url)
  values
    (new.id,
     coalesce(nullif(btrim(new.gamer_tag), ''), 'Jugador'),
     case when coalesce(new.show_country, false) then new.country else null end,
     case when coalesce(new.show_games, false) then coalesce(new.main_games, '{}'::text[]) else '{}'::text[] end,
     new.avatar_url, new.bio, new.team_name, coalesce(new.stats_public, false), now(),
     new.display_name, new.banner_url,
     case when coalesce(new.show_games, false) then new.favorite_game else null end,
     case when coalesce(new.show_games, false) then new.play_style else null end,
     case when coalesce(new.show_games, false) then new.platform else null end,
     new.discord_url, new.tiktok_url, new.youtube_url)
  on conflict (id) do update set
    gamer_tag = excluded.gamer_tag,
    country = excluded.country,
    main_games = excluded.main_games,
    avatar_url = excluded.avatar_url,
    bio = excluded.bio,
    team_name = excluded.team_name,
    stats_public = excluded.stats_public,
    updated_at = now(),
    display_name = excluded.display_name,
    banner_url = excluded.banner_url,
    favorite_game = excluded.favorite_game,
    play_style = excluded.play_style,
    platform = excluded.platform,
    discord_url = excluded.discord_url,
    tiktok_url = excluded.tiktok_url,
    youtube_url = excluded.youtube_url;

  return new;
end;
$function$;

revoke all on function public.sync_player_directory_public() from public, anon, authenticated;

create or replace view public.public_profiles
with (security_invoker=true, security_barrier=true)
as
select id, gamer_tag, country, team_name, stats_public
from public.player_directory_public;
