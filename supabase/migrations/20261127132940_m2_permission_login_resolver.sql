-- Resolve permission-only staff through existing active assignments.
-- No Auth identities/passwords, role grants, RLS, or academic records are changed.
create or replace function private.m2_resolve_login(p_nim text)
returns text language sql security definer set search_path='' as $$
 select coalesce(
  (select u.email from auth.users u join public.profiles p on p.id=u.id
   join public.students s on s.user_id=p.id
   where s.nim=p_nim and p.is_enabled and p.role='student'
     and p_nim <> 'bap-demo-1'),
  (select u.email from auth.users u join public.profiles p on p.id=u.id
   join private.m2_staff_identities i on i.user_id=p.id
   where i.login_id=p_nim and p.is_enabled and p.role in ('lecturer','bap')
     and (p_nim <> 'bap-demo-1' or (p.role='bap' and not i.email_delivery_enabled))
     and (
       exists(select 1 from private.m2_staff s where s.user_id=p.id)
       or (p.role='lecturer' and (
         exists(select 1 from private.m2_permission_advisors a where a.advisor_id=p.id and a.active)
         or exists(select 1 from private.m2_permission_instructors a where a.instructor_id=p.id and a.active)))
       or (p.role='bap' and exists(
         select 1 from private.m2_permission_monitors m where m.user_id=p.id and m.active))
     ))
 );
$$;
revoke all on function private.m2_resolve_login(text) from public,anon,authenticated;
grant execute on function private.m2_resolve_login(text) to service_role;
