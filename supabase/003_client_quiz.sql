-- ARISE Client Portal: invited clients take the identity quiz after signing in.
-- Adds the "quiz" collection to what a client can read and write for himself.
-- Run after 002_client_access.sql. Safe to run more than once.

drop policy if exists "clients read own data" on public.docs;
create policy "clients read own data" on public.docs for select to authenticated
  using (collection in ('checks','journal','dayNotes','clientTasks','bread','quiz')
         and data->>'clientId' = public.my_client_id());

drop policy if exists "clients add own data" on public.docs;
create policy "clients add own data" on public.docs for insert to authenticated
  with check (
    (collection in ('checks','journal','dayNotes','bread','quiz') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'));

drop policy if exists "clients change own data" on public.docs;
create policy "clients change own data" on public.docs for update to authenticated
  using (
    (collection in ('checks','journal','dayNotes','bread','quiz') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'))
  with check (
    (collection in ('checks','journal','dayNotes','bread','quiz') and data->>'clientId' = public.my_client_id())
    or (collection = 'clientTasks' and data->>'clientId' = public.my_client_id() and data->>'by' = 'client'));
