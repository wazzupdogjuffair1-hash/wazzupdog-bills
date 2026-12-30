-- المحذوفات وتعديل المدير وسجل الدخول
alter table public.invoices add column if not exists deleted timestamptz;
alter table public.companies add column if not exists deleted timestamptz;
alter table public.invoices drop constraint if exists invoices_co_no_key;
create unique index if not exists invoices_active_no on public.invoices(co,no) where deleted is null;
grant update on public.invoices to authenticated;
drop policy if exists invoices_edit on public.invoices;
create policy invoices_edit on public.invoices for update to authenticated
  using (auth.jwt()->>'email'='admin@wazzup.app') with check (auth.jwt()->>'email'='admin@wazzup.app');
drop policy if exists inv_read_linked on storage.objects;
create policy inv_read_linked on storage.objects for select to authenticated
  using (bucket_id='inv' and exists(select 1 from public.invoices i where i.file=storage.objects.name));

create table if not exists public.logins(id bigint generated always as identity primary key,
  role text not null default split_part(auth.jwt()->>'email','@',1), at timestamptz not null default now());
alter table public.logins enable row level security;
revoke all on public.logins from anon, authenticated;
grant select, insert on public.logins to authenticated;
drop policy if exists logins_add on public.logins;
create policy logins_add on public.logins for insert to authenticated
  with check (role=split_part(auth.jwt()->>'email','@',1));
drop policy if exists logins_read on public.logins;
create policy logins_read on public.logins for select to authenticated
  using (auth.jwt()->>'email'='admin@wazzup.app');
