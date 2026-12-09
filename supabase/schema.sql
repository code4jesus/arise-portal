-- ARISE Client Portal: database setup.
-- Run this whole file once in Supabase: SQL Editor > New query > paste > Run.
-- Before running, change the email on the last line to the one you sign in with.

-- 1. Everything the portal stores lives in one table of documents.
create table if not exists public.docs (
  collection text not null,
  id         text not null,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (collection, id)
);
create index if not exists docs_client_idx on public.docs (collection, (data->>'clientId'));

-- 2. Who counts as an admin (you). Add more rows later for other coaches.
create table if not exists public.admins (
  email text primary key
);

-- 3. Security: only signed-in admins can read or change anything.
--    Clients get their own access when the login system is built.
alter table public.docs   enable row level security;
alter table public.admins enable row level security;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where email = lower(auth.jwt() ->> 'email'));
$$;

drop policy if exists "admins read docs"  on public.docs;
drop policy if exists "admins write docs" on public.docs;
create policy "admins read docs"  on public.docs for select to authenticated using (public.is_admin());
create policy "admins write docs" on public.docs for all    to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "see own admin row" on public.admins;
create policy "see own admin row" on public.admins for select to authenticated
  using (email = lower(auth.jwt() ->> 'email'));

-- Table access for signed-in users (the policies above still decide which rows).
-- Nobody signed out gets anything, and TRUNCATE (which skips the rules) is off.
revoke all on public.docs, public.admins from anon;
revoke truncate, trigger, references on public.docs, public.admins from authenticated;
grant select, insert, update, delete on public.docs to authenticated;
grant select on public.admins to authenticated;
revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- 4. Merge fields into a document (used for "update"). Runs with the caller's rights,
--    so the rules above still apply.
create or replace function public.doc_merge(p_collection text, p_id text, p_patch jsonb)
returns void language sql security invoker set search_path = public as $$
  update public.docs
     set data = data || p_patch, updated_at = now()
   where collection = p_collection and id = p_id;
$$;

revoke execute on function public.doc_merge(text,text,jsonb) from public, anon;
grant execute on function public.doc_merge(text,text,jsonb) to authenticated;

-- 5. Live updates between tabs and devices.
alter table public.docs replica identity full;
do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; end $$;

-- 6. You. Change this to your sign-in email (lowercase), then run.
insert into public.admins (email) values ('you@example.com') on conflict do nothing;
