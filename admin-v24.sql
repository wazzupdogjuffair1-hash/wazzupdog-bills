create table if not exists public.board(id uuid primary key default gen_random_uuid(),
  txt text not null check(length(txt) between 1 and 1000), by_name text,
  role text not null default split_part(auth.jwt()->>'email','@',1), ts timestamptz not null default now());
alter table public.board enable row level security;
revoke all on public.board from anon, authenticated;
grant select, insert, delete on public.board to authenticated;
drop policy if exists board_read on public.board;
create policy board_read on public.board for select to authenticated using (auth.jwt()->>'email' like '%@wazzup.app');
drop policy if exists board_add on public.board;
create policy board_add on public.board for insert to authenticated
  with check (auth.jwt()->>'email' like '%@wazzup.app' and role = split_part(auth.jwt()->>'email','@',1));
drop policy if exists board_del on public.board;
create policy board_del on public.board for delete to authenticated
  using (auth.jwt()->>'email' in ('admin@wazzup.app', role||'@wazzup.app'));
do $$ begin
  if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and tablename='board')
  then alter publication supabase_realtime add table public.board; end if;
end $$;
notify pgrst, 'reload schema';
