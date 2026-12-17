-- SOMNEX STUDIOS secure content store
-- 1) Create the admin user in Supabase Authentication first.
-- 2) Replace 64581f3a-7c17-478d-87c9-aa8499a6135a below with that user's Auth UID.
-- 3) Run this whole script in Supabase SQL Editor.

create table if not exists public.site_content (
  id text primary key check (id = 'main'),
  content jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.site_content enable row level security;

-- Visitors can read the published studio content.
drop policy if exists "Public can read SOMNEX content" on public.site_content;
create policy "Public can read SOMNEX content"
  on public.site_content for select
  to anon, authenticated
  using (true);

-- ONLY the chosen admin Auth UID can create or change the content row.
drop policy if exists "SOMNEX admin can insert content" on public.site_content;
create policy "SOMNEX admin can insert content"
  on public.site_content for insert
  to authenticated
  with check (auth.uid() = '64581f3a-7c17-478d-87c9-aa8499a6135a'::uuid and id = 'main');

drop policy if exists "SOMNEX admin can update content" on public.site_content;
create policy "SOMNEX admin can update content"
  on public.site_content for update
  to authenticated
  using (auth.uid() = '64581f3a-7c17-478d-87c9-aa8499a6135a'::uuid and id = 'main')
  with check (auth.uid() = '64581f3a-7c17-478d-87c9-aa8499a6135a'::uuid and id = 'main');

-- Explicit table privileges: visitors can read; authenticated users can attempt
-- writes, but RLS above still restricts those writes to the one admin UUID.
revoke all on table public.site_content from anon, authenticated;
grant select on table public.site_content to anon, authenticated;
grant insert, update on table public.site_content to authenticated;

-- No delete policy or DELETE grant is intentionally created.

-- Initial public content is copied from content.json by the admin dashboard
-- on first save, or can be inserted manually after deployment.
