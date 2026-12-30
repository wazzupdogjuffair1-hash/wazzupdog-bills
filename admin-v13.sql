drop policy if exists invoices_branch_fix on public.invoices;
create policy invoices_branch_fix on public.invoices for update to authenticated
  using (auth.jwt()->>'email' = br||'@wazzup.app' and deleted is null
    and ts > now() - make_interval(hours => coalesce((select (data->>'win')::int from public.settings where id=1),0)))
  with check (auth.jwt()->>'email' = br||'@wazzup.app');

create or replace function public.guard_invoice() returns trigger language plpgsql set search_path='' as $$
begin
  if coalesce(auth.jwt()->>'email','') = 'admin@wazzup.app' then return new; end if;
  if tg_op = 'INSERT' then new.ts := now(); return new; end if;
  new.ts := old.ts; new.file := old.file; new.shot := old.shot; new.by_name := old.by_name;
  if new.pay = 'paid' and old.pay is distinct from 'paid' then raise exception 'Manager only'; end if;
  return new;
end $$;
drop trigger if exists guard_invoice on public.invoices;
create trigger guard_invoice before insert or update on public.invoices
  for each row execute function public.guard_invoice();
notify pgrst, 'reload schema';
