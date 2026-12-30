create table if not exists public.avatars(id text primary key, img text not null);
alter table public.avatars enable row level security;
revoke all on public.avatars from anon, authenticated;
grant select, insert, update on public.avatars to authenticated;
drop policy if exists avatars_read on public.avatars;
create policy avatars_read on public.avatars for select to authenticated using (auth.jwt()->>'email' like '%@wazzup.app');
drop policy if exists avatars_write on public.avatars;
create policy avatars_write on public.avatars for all to authenticated
  using (auth.jwt()->>'email' in ('admin@wazzup.app', id||'@wazzup.app'))
  with check (auth.jwt()->>'email' in ('admin@wazzup.app', id||'@wazzup.app'));
notify pgrst, 'reload schema';
