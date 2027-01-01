alter table public.invoices add column if not exists cat text;
alter table public.invoices add column if not exists paid_at timestamptz;
create table if not exists public.po(id uuid primary key default gen_random_uuid(),
  co uuid not null references public.companies, br text not null references public.branches,
  items text not null, total numeric(12,3) not null default 0 check(total>=0),
  status text not null default 'pending' check(status in ('pending','approved','received','cancelled')),
  inv uuid unique references public.invoices on delete set null, by_name text, ts timestamptz not null default now());
alter table public.po enable row level security;
revoke all on public.po from anon, authenticated;
grant select, insert, update on public.po to authenticated;
drop policy if exists po_read on public.po;
create policy po_read on public.po for select to authenticated
  using (auth.jwt()->>'email' in ('admin@wazzup.app','accountant@wazzup.app', br||'@wazzup.app'));
drop policy if exists po_add on public.po;
create policy po_add on public.po for insert to authenticated
  with check (auth.jwt()->>'email' = 'admin@wazzup.app' or (auth.jwt()->>'email' = br||'@wazzup.app' and status='pending' and inv is null));
drop policy if exists po_edit on public.po;
create policy po_edit on public.po for update to authenticated
  using (auth.jwt()->>'email' = 'admin@wazzup.app' or (auth.jwt()->>'email' = br||'@wazzup.app' and status='approved'))
  with check (auth.jwt()->>'email' = 'admin@wazzup.app' or (auth.jwt()->>'email' = br||'@wazzup.app' and status='received'));

-- الفرع لا يغير محتوى الأمر، فقط يستلمه ويطابقه بفاتورة
create or replace function public.guard_po() returns trigger language plpgsql set search_path='' as $$
begin
  if coalesce(auth.jwt()->>'email','') <> 'admin@wazzup.app' then
    new.co:=old.co; new.br:=old.br; new.items:=old.items; new.total:=old.total; new.ts:=old.ts; new.by_name:=old.by_name;
  end if;
  if new.inv is not null and not exists(select 1 from public.invoices i where i.id=new.inv and i.co=new.co and i.br=new.br)
    then raise exception 'Invoice does not match supplier and branch'; end if;
  return new;
end $$;
drop trigger if exists guard_po on public.po;
create trigger guard_po before update on public.po for each row execute function public.guard_po();
do $$ begin
  if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and tablename='po')
  then alter publication supabase_realtime add table public.po; end if;
end $$;
notify pgrst, 'reload schema';
