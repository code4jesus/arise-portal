-- ARISE Client Portal: client logins (Phase 1).
-- Run after schema.sql. Safe to run more than once.
--
-- Who can do what:
--   Admins (emails in public.admins): everything, as before.
--   A client (signed in with the email on his client record):
--     reads the program (weeks, verses, tasks, devotionals, Daily Bread setup),
--     reads his own client record and his own check-offs, journal, day notes,
--       tasks and Daily Bread entries,
--     writes his own check-offs, journal, day notes, Daily Bread entries and
--       the tasks he adds himself. He can't touch anyone else's, the program,
--       or your coach notes.
--   Anyone, even signed out: can submit the identity quiz (saved as a lead).
--     They can't read anything back.

-- His client id, found by the email he signed in with.
create or replace function public.my_client_id() returns text
language sql stable security definer set search_path = public as $$
  select id from public.docs
   where collection = 'clients'
     and lower(data->>'email') = lower(auth.jwt() ->> 'email')
     and coalesce(data->>'status', 'active') <> 'archived'
   order by updated_at desc
   limit 1;
$$;
revoke execute on function public.my_client_id() from public, anon;
grant execute on function public.my_client_id() to authenticated;

-- Reading
drop policy if exists "clients read program" on public.docs;
create policy "clients read program" on public.docs for select to authenticated
  using (collection in ('weeks','verses','taskEdits','tasks','devos','breadItems','breadCfg')
         and public.my_client_id() is not null);

drop policy if exists "clients read own record" on public.docs;
create policy "clients read own record" on public.docs for select to authenticated
  using (collection = 'clients' and id = public.my_client_id());

drop policy if exists "clients read own data" on public.docs;
create policy "clients read own data" on public.docs for select to authenticated
  using (collection in ('checks','journal','dayNotes','clientTasks','bread')
         and data->>'clientId' = public.my_client_id());

-- Writing his own entries
drop policy if exists "clients add own data" on public.docs;
create policy "clients add own data" on public.docs for insert to authenticated
  with check (
    (collection in ('checks','journal','dayNotes','bread') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'));

drop policy if exists "clients change own data" on public.docs;
create policy "clients change own data" on public.docs for update to authenticated
  using (
    (collection in ('checks','journal','dayNotes','bread') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'))
  with check (
    (collection in ('checks','journal','dayNotes','bread') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'));

drop policy if exists "clients remove own data" on public.docs;
create policy "clients remove own data" on public.docs for delete to authenticated
  using (
    (collection in ('checks','journal','dayNotes','bread') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'));

-- The public quiz: anyone can submit a lead, no one but admins can read leads.
grant insert on public.docs to anon;
drop policy if exists "anyone submits quiz" on public.docs;
create policy "anyone submits quiz" on public.docs for insert to anon, authenticated
  with check (collection = 'leads' and octet_length(data::text) < 20000);

-- Last activity per client, for the admin list. Runs with the caller's rights,
-- so only admins see every client.
create or replace function public.client_activity()
returns table (client_id text, last_at timestamptz)
language sql stable security invoker set search_path = public as $$
  select data->>'clientId', max(updated_at)
    from public.docs
   where collection in ('checks','journal','dayNotes','clientTasks','bread')
     and data ? 'clientId'
   group by 1;
$$;
revoke execute on function public.client_activity() from public, anon;
grant execute on function public.client_activity() to authenticated;

create index if not exists docs_client_email_idx on public.docs (lower(data->>'email')) where collection = 'clients';
