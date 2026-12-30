alter table public.logins add column if not exists name text;
alter table public.invoices add column if not exists by_name text;
notify pgrst, 'reload schema';
