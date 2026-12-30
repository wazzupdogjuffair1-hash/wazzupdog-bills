alter table public.invoices add column if not exists pay text check (pay in ('cash','credit','paid'));
notify pgrst, 'reload schema';
