-- User-authorized login rename only. Auth UUID/password, grants and academic data stay intact.
alter table private.m2_staff_identities
 drop constraint m2_staff_identities_login_id_check,
 add constraint m2_staff_identities_login_id_check
 check(login_id ~ '^[0-9]{6,20}$' or (login_id='bap-demo-1' and not email_delivery_enabled));

do $$ declare target uuid; begin
 select i.user_id into strict target from private.m2_staff_identities i
 join public.profiles p on p.id=i.user_id join auth.users u on u.id=p.id
 where i.login_id in ('112233','bap-demo-1') and p.full_name='Yanto'
   and p.role='bap' and p.is_enabled and not i.email_delivery_enabled
   and lower(u.email)='yantokurniawan7@gmail.com';
 if exists(select 1 from private.m2_staff_identities where login_id='bap-demo-1' and user_id<>target)
   or exists(select 1 from public.students where nim='bap-demo-1') then
   raise exception 'Login alias conflict; no account changed';
 end if;
 update private.m2_staff_identities set login_id='bap-demo-1'
 where user_id=target and login_id='112233';
 if not exists(select 1 from private.m2_staff_identities where user_id=target and login_id='bap-demo-1' and not email_delivery_enabled) then
   raise exception 'BAP alias invariant failed';
 end if;
end $$;
