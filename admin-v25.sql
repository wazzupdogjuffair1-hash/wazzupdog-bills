create table if not exists public.board_reads(post uuid references public.board on delete cascade,
  name text not null, role text not null, ts timestamptz not null default now(), primary key(post,name,role));
alter table public.board_reads enable row level security;
revoke all on public.board_reads from anon, authenticated;
grant select, insert on public.board_reads to authenticated;
drop policy if exists reads_see on public.board_reads;
create policy reads_see on public.board_reads for select to authenticated using (auth.jwt()->>'email' like '%@wazzup.app');
drop policy if exists reads_add on public.board_reads;
create policy reads_add on public.board_reads for insert to authenticated
  with check (auth.jwt()->>'email' = role||'@wazzup.app');

-- حذف أمر الشراء نهائياً للمدير
grant delete on public.po to authenticated;
drop policy if exists po_delete on public.po;
create policy po_delete on public.po for delete to authenticated using (auth.jwt()->>'email' = 'admin@wazzup.app');
do $$ begin
  if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and tablename='board_reads')
  then alter publication supabase_realtime add table public.board_reads; end if;
end $$;
notify pgrst, 'reload schema';
