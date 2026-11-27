-- ADMIN ONLY, after 6.1 migration and Auth admin provisioning; NOT a test script.
-- Account/email authorized and revised by owner 26 Nov 2026; treated as dummy.
-- Never sends email, changes a password, or edits a schedule.
begin;
do $$ declare uid uuid; offering text; begin
 select id into strict uid from auth.users where lower(email)='andika.prasetyo@gmail.com'
   and email_confirmed_at is not null and deleted_at is null and (banned_until is null or banned_until<=now());
 select id into strict offering from public.m2_offerings where period_id='2026-1'
   and course_code='CSF101' and class_code='DEMO-R' and track='regular' and program='Teknik Informatika';
 insert into public.profiles(id,full_name,role,is_enabled)
 values(uid,'Andika Prasetyo, S.Kom., M.Kom.','lecturer',true) on conflict(id) do nothing;
 if not exists(select 1 from public.profiles where id=uid and full_name='Andika Prasetyo, S.Kom., M.Kom.'
   and role='lecturer' and is_enabled) then raise exception 'Profil existing berbeda; tidak ditimpa'; end if;
 insert into private.m2_staff_identities(user_id,login_id,email_delivery_enabled)
 values(uid,'0314119001',false) on conflict(user_id) do nothing;
 if not exists(select 1 from private.m2_staff_identities where user_id=uid and login_id='0314119001'
   and not email_delivery_enabled) then raise exception 'Identitas/demo guard berbeda; tidak ditimpa'; end if;
 insert into private.m2_permission_instructors(offering_id,instructor_id,assignment_basis)
 values(offering,uid,'Akun demo dan penugasan CSF101 DEMO-R disetujui pemilik proyek 26 November 2026')
 on conflict(offering_id) do nothing;
 if not exists(select 1 from private.m2_permission_instructors where offering_id=offering and instructor_id=uid and active)
   then raise exception 'Pengampu existing berbeda; tidak ditimpa'; end if;
 if exists(select 1 from private.m2_staff where user_id=uid) then
   raise exception 'Akun pengampu memiliki hak M2 tambahan; tinjau sebelum melanjutkan'; end if;
end $$;
commit;
