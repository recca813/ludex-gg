-- Ludex content site schema
-- Run this in Supabase Dashboard -> SQL Editor -> New query -> Run
-- This replaces the old game-platform tables (profiles/games/comments/scores/likes/subs)
-- with a single table for deals + news posts.
--
-- WARNING: this is the from-scratch setup for a NEW project. Do NOT re-run the whole
-- file on the live database. To apply a later change, run only that change's block.
-- The drop below is commented out so an accidental full run can't wipe live posts.

-- drop table if exists public.posts cascade;

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('deal', 'news')),
  title text not null,
  summary text,
  url text not null unique,
  image_url text,
  store_or_source text,
  price_current numeric,
  price_original numeric,
  discount_pct numeric,
  published_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index posts_kind_published_idx on public.posts (kind, published_at desc);

alter table public.posts enable row level security;

-- Anyone (anon key) can read
create policy "Public read access"
  on public.posts for select
  using (true);

-- Only the service_role key can insert/update/delete (n8n uses this, not the anon key)
create policy "Service role write access"
  on public.posts for all
  using (auth.role() = 'service_role')
  with check (auth.role() = 'service_role');

-- Newsletter signups (deal digest)
create table if not exists public.subscribers (
  id uuid primary key default gen_random_uuid(),
  email text not null unique,
  subscribed_at timestamptz not null default now()
);

alter table public.subscribers enable row level security;

-- Anon key (site visitors) can insert their own email, nothing else
create policy "Public insert signup"
  on public.subscribers for insert
  with check (true);

-- Only service_role (n8n) can read the list to send digests
create policy "Service role read access"
  on public.subscribers for select
  using (auth.role() = 'service_role');

-- Unsubscribe: anon may delete exactly one subscriber, identified by the
-- unguessable id that the digest email puts in each recipient's link.
create or replace function public.unsubscribe(p_id uuid)
returns boolean
language sql
security definer
set search_path = public
as $$
  with d as (delete from public.subscribers where id = p_id returning 1)
  select exists (select 1 from d);
$$;
revoke all on function public.unsubscribe(uuid) from public;
grant execute on function public.unsubscribe(uuid) to anon;
