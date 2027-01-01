alter table public.invoices add column if not exists chk text check (chk in ('ok','bad'));
alter table public.invoices add column if not exists chk_note text;
alter table public.invoices add column if not exists chk_by text;

create or replace function public.set_check(inv uuid, result text, note text, who text) returns void
language plpgsql security definer set search_path='' as $$
begin
  if coalesce(auth.jwt()->>'email','') not in ('admin@wazzup.app','accountant@wazzup.app') then raise exception 'Not allowed'; end if;
  update public.invoices set chk=result, chk_note=note, chk_by=who where id=inv;
end $$;
revoke all on function public.set_check(uuid,text,text,text) from public, anon;
grant execute on function public.set_check(uuid,text,text,text) to authenticated;

-- أي تعديل على الفاتورة يلغي علامة المطابقة
create or replace function public.zz_check() returns trigger language plpgsql set search_path='' as $$
begin
  if tg_op='INSERT' then new.chk:=null; new.chk_note:=null; new.chk_by:=null;
  elsif (new.total,new.no,new.co,new.date) is distinct from (old.total,old.no,old.co,old.date) then new.chk:=null; new.chk_note:=null; new.chk_by:=null;
  elsif coalesce(auth.jwt()->>'email','') not in ('admin@wazzup.app','accountant@wazzup.app') then new.chk:=old.chk; new.chk_note:=old.chk_note; new.chk_by:=old.chk_by;
  end if;
  return new;
end $$;
drop trigger if exists zz_check on public.invoices;
create trigger zz_check before insert or update on public.invoices for each row execute function public.zz_check();
notify pgrst, 'reload schema';
