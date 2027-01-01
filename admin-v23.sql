alter table public.invoices add column if not exists note text;
alter table public.invoices add column if not exists note_by text;
create or replace function public.set_note(inv uuid, txt text, who text) returns void
language plpgsql security definer set search_path='' as $$
begin
  update public.invoices set note=nullif(left(txt,500),''), note_by=who where id=inv
    and coalesce(auth.jwt()->>'email','') in ('admin@wazzup.app','accountant@wazzup.app', br||'@wazzup.app');
  if not found then raise exception 'Not allowed'; end if;
end $$;
revoke all on function public.set_note(uuid,text,text) from public, anon;
grant execute on function public.set_note(uuid,text,text) to authenticated;
notify pgrst, 'reload schema';
