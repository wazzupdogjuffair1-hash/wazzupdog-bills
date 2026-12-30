-- المدير يغير كلمة مرور أي حساب
create extension if not exists pgcrypto with schema extensions;
create or replace function public.admin_set_password(target text, pw text) returns void
language plpgsql security definer set search_path='' as $$
declare uid uuid;
begin
  if coalesce(auth.jwt()->>'email','') <> 'admin@wazzup.app' then raise exception 'Manager only'; end if;
  if length(pw) < 6 then raise exception 'Password too short'; end if;
  select id into uid from auth.users where email = target||'@wazzup.app';
  if uid is null then raise exception 'Account not found'; end if;
  if exists(select 1 from auth.users where id<>uid and email like '%@wazzup.app' and encrypted_password = extensions.crypt(pw, encrypted_password))
    then raise exception 'Password already used by another account'; end if;
  update auth.users set encrypted_password = extensions.crypt(pw, extensions.gen_salt('bf')), updated_at = now() where id = uid;
  if uid <> auth.uid() then delete from auth.sessions where user_id = uid; end if;
end $$;
revoke all on function public.admin_set_password(text,text) from public, anon;
grant execute on function public.admin_set_password(text,text) to authenticated;

-- المدير وحده يرى من المتصل
drop policy if exists s on public.presence;
drop policy if exists presence_read on public.presence;
create policy presence_read on public.presence for select to authenticated
  using (auth.jwt()->>'email' = 'admin@wazzup.app');
