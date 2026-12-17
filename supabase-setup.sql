-- SOMNEX STUDIOS — production schema v2
-- Run once in Supabase SQL Editor after confirming the Auth UID below.
-- Safe to re-run: tables, indexes, policies and bucket are created idempotently.
-- Public browser config may contain the publishable key only. NEVER use service_role here.

begin;

create extension if not exists pgcrypto;

-- The UID is the administrator configured in supabase-config.js.
-- Verify it in Authentication -> Users before running this migration.
create or replace function public.is_somnex_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select (select auth.uid()) = '64581f3a-7c17-478d-87c9-aa8499a6135a'::uuid;
$$;
revoke all on function public.is_somnex_admin() from public;
grant execute on function public.is_somnex_admin() to anon, authenticated;

create table if not exists public.site_content (
  id text primary key check (id = 'main'),
  content jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.studio_games (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  subtitle text not null default '',
  description text not null default '',
  genre text not null default '',
  engine text not null default '',
  platform text not null default '',
  status text not null default 'IN DEVELOPMENT'
    check (status in ('CONCEPT','IN DEVELOPMENT','PROTOTYPE','PLAYTESTING','RELEASED','ON HOLD')),
  progress integer not null default 0 check (progress between 0 and 100),
  progress_note text not null default '',
  cover_image_url text not null default '',
  gallery_urls text[] not null default '{}',
  trailer_url text not null default '',
  release_date date,
  is_featured boolean not null default false,
  is_published boolean not null default false,
  sort_order integer not null default 100,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.studio_games add column if not exists gallery_urls text[] not null default '{}';

create table if not exists public.studio_news (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  excerpt text not null default '',
  body text not null default '',
  cover_image_url text not null default '',
  status text not null default 'draft' check (status in ('draft','published')),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.studio_game_updates (
  id uuid primary key default gen_random_uuid(),
  game_id uuid not null references public.studio_games(id) on delete cascade,
  title text not null,
  body text not null default '',
  status text not null default 'draft' check (status in ('draft','published')),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.studio_game_updates add column if not exists game_id uuid references public.studio_games(id) on delete cascade;
alter table public.studio_game_updates add column if not exists title text not null default '';
alter table public.studio_game_updates add column if not exists body text not null default '';
alter table public.studio_game_updates add column if not exists status text not null default 'draft';
alter table public.studio_game_updates add column if not exists published_at timestamptz;
alter table public.studio_game_updates add column if not exists created_at timestamptz not null default now();
alter table public.studio_game_updates add column if not exists updated_at timestamptz not null default now();

create table if not exists public.studio_tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null default '',
  status text not null default 'todo' check (status in ('todo','in_progress','done')),
  priority text not null default 'normal' check (priority in ('low','normal','high')),
  due_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.media_assets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  bucket text not null default 'somnex-media',
  path text not null unique,
  public_url text not null,
  mime_type text not null default '',
  size_bytes bigint not null default 0,
  category text not null default 'general',
  alt_text text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.studio_activity (
  id bigint generated always as identity primary key,
  actor_id uuid not null default auth.uid(),
  action text not null,
  entity_type text not null default 'system',
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.studio_revisions (
  id bigint generated always as identity primary key,
  entity_type text not null,
  entity_id text not null,
  snapshot jsonb not null,
  created_by uuid not null default auth.uid(),
  created_at timestamptz not null default now()
);

create table if not exists public.studio_drafts (
  owner_id uuid not null default auth.uid(),
  draft_key text not null,
  payload jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (owner_id, draft_key)
);

create table if not exists public.analytics_events (
  id bigint generated always as identity primary key,
  event_name text not null default 'page_view' check (event_name in ('page_view')),
  page_path text not null default '/' check (char_length(page_path) <= 300),
  referrer_host text not null default '' check (char_length(referrer_host) <= 200),
  session_id text not null check (char_length(session_id) between 8 and 80),
  created_at timestamptz not null default now()
);

create index if not exists studio_games_public_order_idx
  on public.studio_games (is_published, is_featured desc, sort_order, created_at desc);
create index if not exists studio_news_public_order_idx
  on public.studio_news (status, published_at desc);
create index if not exists studio_game_updates_order_idx
  on public.studio_game_updates (game_id, status, published_at desc);
create index if not exists studio_tasks_status_idx on public.studio_tasks (status, priority);
create index if not exists studio_activity_created_idx on public.studio_activity (created_at desc);
create index if not exists studio_revisions_entity_idx on public.studio_revisions (entity_type, entity_id, created_at desc);
create index if not exists analytics_events_created_idx on public.analytics_events (created_at desc);
create index if not exists analytics_events_path_idx on public.analytics_events (page_path, created_at desc);

-- Enable RLS on every application table.
alter table public.site_content enable row level security;
alter table public.studio_games enable row level security;
alter table public.studio_news enable row level security;
alter table public.studio_game_updates enable row level security;
alter table public.studio_tasks enable row level security;
alter table public.media_assets enable row level security;
alter table public.studio_activity enable row level security;
alter table public.studio_revisions enable row level security;
alter table public.studio_drafts enable row level security;
alter table public.analytics_events enable row level security;

-- Remove the earlier single-record policies before recreating the complete set.
drop policy if exists "Public can read SOMNEX content" on public.site_content;
drop policy if exists "SOMNEX admin can insert content" on public.site_content;
drop policy if exists "SOMNEX admin can update content" on public.site_content;
create policy "Public can read SOMNEX content" on public.site_content
  for select to anon, authenticated using (id = 'main');
create policy "SOMNEX admin can insert content" on public.site_content
  for insert to authenticated with check (public.is_somnex_admin() and id = 'main');
create policy "SOMNEX admin can update content" on public.site_content
  for update to authenticated using (public.is_somnex_admin() and id = 'main')
  with check (public.is_somnex_admin() and id = 'main');

-- Games: visitors see published records only; the configured admin has full CRUD.
drop policy if exists "Published games are public" on public.studio_games;
drop policy if exists "Admin manages games" on public.studio_games;
create policy "Published games are public" on public.studio_games
  for select to anon, authenticated using (is_published = true or public.is_somnex_admin());
drop policy if exists "Admin inserts games" on public.studio_games;
drop policy if exists "Admin updates games" on public.studio_games;
drop policy if exists "Admin deletes games" on public.studio_games;
create policy "Admin inserts games" on public.studio_games for insert to authenticated with check (public.is_somnex_admin());
create policy "Admin updates games" on public.studio_games for update to authenticated using (public.is_somnex_admin()) with check (public.is_somnex_admin());
create policy "Admin deletes games" on public.studio_games for delete to authenticated using (public.is_somnex_admin());

-- News follows draft/publish visibility.
drop policy if exists "Published news is public" on public.studio_news;
drop policy if exists "Admin manages news" on public.studio_news;
create policy "Published news is public" on public.studio_news
  for select to anon, authenticated using (status = 'published' or public.is_somnex_admin());
drop policy if exists "Admin inserts news" on public.studio_news;
drop policy if exists "Admin updates news" on public.studio_news;
drop policy if exists "Admin deletes news" on public.studio_news;
create policy "Admin inserts news" on public.studio_news for insert to authenticated with check (public.is_somnex_admin());
create policy "Admin updates news" on public.studio_news for update to authenticated using (public.is_somnex_admin()) with check (public.is_somnex_admin());
create policy "Admin deletes news" on public.studio_news for delete to authenticated using (public.is_somnex_admin());

-- Restrictive guards prevent any pre-existing permissive policy from widening access.
drop policy if exists "SOMNEX game updates select guard" on public.studio_game_updates;
drop policy if exists "SOMNEX game updates insert guard" on public.studio_game_updates;
drop policy if exists "SOMNEX game updates update guard" on public.studio_game_updates;
drop policy if exists "SOMNEX game updates delete guard" on public.studio_game_updates;
create policy "SOMNEX game updates select guard" on public.studio_game_updates
  as restrictive for select to anon, authenticated using (
    public.is_somnex_admin() or (
      status = 'published' and exists (
        select 1 from public.studio_games g
        where g.id = game_id and g.is_published = true
      )
    )
  );
create policy "SOMNEX game updates insert guard" on public.studio_game_updates
  as restrictive for insert to authenticated with check (public.is_somnex_admin());
create policy "SOMNEX game updates update guard" on public.studio_game_updates
  as restrictive for update to authenticated using (public.is_somnex_admin())
  with check (public.is_somnex_admin());
create policy "SOMNEX game updates delete guard" on public.studio_game_updates
  as restrictive for delete to authenticated using (public.is_somnex_admin());

-- Recreate these policies idempotently; they may already exist in older deployments.
drop policy if exists "Published game updates are public" on public.studio_game_updates;
drop policy if exists "SOMNEX admin reads all game updates" on public.studio_game_updates;
drop policy if exists "SOMNEX admin inserts game updates" on public.studio_game_updates;
drop policy if exists "SOMNEX admin updates game updates" on public.studio_game_updates;
drop policy if exists "SOMNEX admin deletes game updates" on public.studio_game_updates;

create policy "Published game updates are public" on public.studio_game_updates
  for select to anon, authenticated using (
    status = 'published' and exists (
      select 1 from public.studio_games g
      where g.id = game_id and g.is_published = true
    )
  );
create policy "SOMNEX admin reads all game updates" on public.studio_game_updates
  for select to authenticated using (public.is_somnex_admin());
create policy "SOMNEX admin inserts game updates" on public.studio_game_updates
  for insert to authenticated with check (public.is_somnex_admin());
create policy "SOMNEX admin updates game updates" on public.studio_game_updates
  for update to authenticated using (public.is_somnex_admin())
  with check (public.is_somnex_admin());
create policy "SOMNEX admin deletes game updates" on public.studio_game_updates
  for delete to authenticated using (public.is_somnex_admin());

drop policy if exists "Admin manages tasks" on public.studio_tasks;
create policy "Admin manages tasks" on public.studio_tasks
  for all to authenticated using (public.is_somnex_admin()) with check (public.is_somnex_admin());

drop policy if exists "Public can read media metadata" on public.media_assets;
drop policy if exists "Admin manages media metadata" on public.media_assets;
drop policy if exists "Admin inserts media metadata" on public.media_assets;
drop policy if exists "Admin updates media metadata" on public.media_assets;
drop policy if exists "Admin deletes media metadata" on public.media_assets;
create policy "Public can read media metadata" on public.media_assets
  for select to anon, authenticated using (true);
create policy "Admin inserts media metadata" on public.media_assets
  for insert to authenticated with check (public.is_somnex_admin());
create policy "Admin updates media metadata" on public.media_assets
  for update to authenticated using (public.is_somnex_admin()) with check (public.is_somnex_admin());
create policy "Admin deletes media metadata" on public.media_assets
  for delete to authenticated using (public.is_somnex_admin());

drop policy if exists "Admin reads activity" on public.studio_activity;
drop policy if exists "Admin writes activity" on public.studio_activity;
create policy "Admin reads activity" on public.studio_activity
  for select to authenticated using (public.is_somnex_admin());
create policy "Admin writes activity" on public.studio_activity
  for insert to authenticated with check (public.is_somnex_admin() and actor_id = (select auth.uid()));

drop policy if exists "Admin reads revisions" on public.studio_revisions;
drop policy if exists "Admin writes revisions" on public.studio_revisions;
create policy "Admin reads revisions" on public.studio_revisions
  for select to authenticated using (public.is_somnex_admin());
create policy "Admin writes revisions" on public.studio_revisions
  for insert to authenticated with check (public.is_somnex_admin() and created_by = (select auth.uid()));

drop policy if exists "Admin manages drafts" on public.studio_drafts;
create policy "Admin manages drafts" on public.studio_drafts
  for all to authenticated using (public.is_somnex_admin() and owner_id = (select auth.uid()))
  with check (public.is_somnex_admin() and owner_id = (select auth.uid()));

drop policy if exists "Public records page views" on public.analytics_events;
drop policy if exists "Admin reads analytics" on public.analytics_events;
create policy "Public records page views" on public.analytics_events
  for insert to anon, authenticated with check (
    event_name = 'page_view'
    and char_length(page_path) <= 300
    and char_length(session_id) between 8 and 80
  );
create policy "Admin reads analytics" on public.analytics_events
  for select to authenticated using (public.is_somnex_admin());

-- Least-privilege table grants; RLS remains the actual authorization boundary.
revoke all on public.site_content, public.studio_games, public.studio_news,
  public.studio_game_updates, public.studio_tasks, public.media_assets, public.studio_activity,
  public.studio_revisions, public.studio_drafts, public.analytics_events
  from public, anon, authenticated;
grant select on public.site_content to anon, authenticated;
grant insert, update on public.site_content to authenticated;
grant select on public.studio_games, public.studio_news, public.studio_game_updates, public.media_assets to anon, authenticated;
grant insert, update, delete on public.studio_games, public.studio_news, public.studio_game_updates, public.media_assets to authenticated;
grant select, insert, update, delete on public.studio_tasks to authenticated;
grant select, insert on public.studio_activity to authenticated;
grant select, insert on public.studio_revisions to authenticated;
grant select, insert, update, delete on public.studio_drafts to authenticated;
grant insert on public.analytics_events to anon, authenticated;
grant select on public.analytics_events to authenticated;
grant usage, select on sequence public.analytics_events_id_seq to anon, authenticated;

-- Public image delivery; only the configured admin can upload, replace or delete.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('somnex-media', 'somnex-media', true, 10485760,
  array['image/jpeg','image/png','image/webp','image/gif','image/avif'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "SOMNEX media is publicly readable" on storage.objects;
drop policy if exists "SOMNEX admin lists media" on storage.objects;
drop policy if exists "SOMNEX admin uploads media" on storage.objects;
drop policy if exists "SOMNEX admin updates media" on storage.objects;
drop policy if exists "SOMNEX admin deletes media" on storage.objects;
create policy "SOMNEX admin lists media" on storage.objects
  for select to authenticated using (bucket_id = 'somnex-media' and public.is_somnex_admin());
create policy "SOMNEX admin uploads media" on storage.objects
  for insert to authenticated with check (bucket_id = 'somnex-media' and public.is_somnex_admin());
create policy "SOMNEX admin updates media" on storage.objects
  for update to authenticated using (bucket_id = 'somnex-media' and public.is_somnex_admin())
  with check (bucket_id = 'somnex-media' and public.is_somnex_admin());
create policy "SOMNEX admin deletes media" on storage.objects
  for delete to authenticated using (bucket_id = 'somnex-media' and public.is_somnex_admin());

-- One-time, idempotent migration of the existing featured project into the games table.
insert into public.studio_games (
  slug, title, subtitle, description, genre, engine, platform, status,
  progress, progress_note, is_featured, is_published, sort_order
)
select
  'featured-project',
  coalesce(nullif(content->>'gameTitle',''), 'UNTITLED HORROR PROJECT'),
  coalesce(content->>'gameSubtitle',''),
  coalesce(content->>'gameDescription',''),
  coalesce(content->>'genre',''),
  coalesce(content->>'engine',''),
  coalesce(content->>'platform',''),
  coalesce(content->>'status','IN DEVELOPMENT'),
  greatest(0, least(100, coalesce((content->>'progress')::integer, 0))),
  coalesce(content->>'progressNote',''),
  true, true, 0
from public.site_content
where id = 'main'
on conflict (slug) do nothing;

commit;

-- After running: open Table Editor and confirm all 9 application tables exist.
-- Configure Auth -> URL Configuration:
-- Site URL: https://somnex.studio
-- Redirect URL: https://somnex.studio/admin.html
-- Disable public sign-ups; use the pre-created administrator account.
