-- F-04 / SIAKAD M2: ADMIN-ONLY ONE-TIME DEMO INSTRUCTOR ASSIGNMENTS.
-- Stage as a NEW Supabase CLI migration after the six demo Auth users are
-- provisioned and the isolated SQL test has passed. DO NOT push before approval.
-- One DO statement is atomic: any RAISE EXCEPTION rolls back every F-04 write.
-- This template is NOT in supabase/migrations/ yet.
-- No Auth user, password, session, staff-wide privilege, KRS or payment is created/modified here.
-- All emails and IDs below are FICTIONAL demo identifiers, NOT real university NIDN.
-- The six demo Auth accounts must already exist with these emails and confirmed status.
-- Run tool/f4_audit_instructors.sql both before and after this script.

do $f4$
declare
  student_uid uuid;
  old_instructor_uid uuid;
  new_instructor_uid uuid;
  rec record;
  target_offering text;
  prior_lecturer text;
  courses text[];
  n integer;
begin
  -- Use the established student, semester and approved KRS, NOT arbitrary course codes.
  select s.user_id into strict student_uid
  from public.students s join public.profiles p on p.id=s.user_id
  where s.nim='20240801001' and p.role='student' and p.is_enabled;

  select array_agg(o.course_code order by o.course_code) into courses
  from public.m2_krs k
  join public.m2_krs_items ki on ki.user_id=k.user_id and ki.period_id=k.period_id
  join public.m2_offerings o on o.id=ki.offering_id
  where k.user_id=student_uid and k.period_id='2026-1' and k.status='approved'
    and o.class_code='DEMO-R' and o.track='regular';
  if courses is distinct from array['CSF101','CSF102','CSF103','CSF104','MKU102','MKU107','MKU111']::text[] then
    raise exception 'F-04 ABORT: approved Dante DEMO-R KRS changed; do not guess assignments';
  end if;

  -- Existing Andika/CSF101 mapping is a hard prerequisite; never overwrite it.
  select i.instructor_id into strict old_instructor_uid
  from private.m2_permission_instructors i
  join public.m2_offerings o on o.id=i.offering_id
  join public.profiles p on p.id=i.instructor_id
  join private.m2_staff_identities sid on sid.user_id=i.instructor_id
  where o.id='2026-1-regular-CSF101' and i.active
    and p.role='lecturer' and p.is_enabled
    and sid.login_id='0314119001' and not sid.email_delivery_enabled
    and p.full_name='Andika Prasetyo, S.Kom., M.Kom.';
  if exists(select 1 from private.m2_staff where user_id=old_instructor_uid) then
    raise exception 'F-04 ABORT: Andika has unexpected global staff powers';
  end if;

  -- No impersonation: accounts are created by the project owner in Supabase Auth.
  -- Name, login_id (10 digits), email and class are intentionally confined to this manifest.
  for rec in
    select * from (values
      ('CSF102','dosen.csf102@example.com','0314990102','Bagas Setiawan, S.Kom., M.Kom.','Dosen Simulasi 2'),
      ('CSF103','dosen.csf103@example.com','0314990103','Ratna Puspitasari, S.Si., M.Si.','Dosen Simulasi 3'),
      ('CSF104','dosen.csf104@example.com','0314990104','Dimas Mahendra, S.Kom., M.Kom.','Dosen Simulasi 4'),
      ('MKU102','dosen.mku102@example.com','0314990202','Samuel Pratama, S.Pd., M.Pd.','Dosen Simulasi 6'),
      ('MKU107','dosen.mku107@example.com','0314990207','Putri Lestari, S.Pd., M.Pd.','Dosen Simulasi 10'),
      ('MKU111','dosen.mku111@example.com','0314990211','Olivia Hartono, S.S., M.Hum.','Dosen Simulasi 11')
    ) as manifest(course_code,demo_email,demo_login,full_name,legacy_label)
  loop
    target_offering:='2026-1-regular-'||rec.course_code;
    if not exists(
      select 1 from public.m2_krs_items ki
      where ki.user_id=student_uid and ki.period_id='2026-1' and ki.offering_id=target_offering
    ) then
      raise exception 'F-04 ABORT: % not in Dante approved KRS', rec.course_code;
    end if;

    select u.id into new_instructor_uid
    from auth.users u
    where lower(u.email)=lower(rec.demo_email)
      and u.email_confirmed_at is not null and u.deleted_at is null
      and (u.banned_until is null or u.banned_until<=now());
    if new_instructor_uid is null then
      raise exception 'F-04 ABORT: missing/unconfirmed Auth demo account for %',rec.course_code;
    end if;
    if exists(select 1 from public.students where user_id=new_instructor_uid)
      or exists(select 1 from private.m2_staff where user_id=new_instructor_uid)
      or exists(select 1 from private.m2_permission_advisors where advisor_id=new_instructor_uid)
      or exists(select 1 from private.m2_permission_monitors where user_id=new_instructor_uid)
    then
      raise exception 'F-04 ABORT: % account has unrelated student/staff/PA/BAP rights',rec.course_code;
    end if;

    insert into public.profiles(id,full_name,role,is_enabled)
      values(new_instructor_uid,rec.full_name,'lecturer',true)
      on conflict(id) do nothing;
    if not exists(
      select 1 from public.profiles
      where id=new_instructor_uid and full_name=rec.full_name
        and role='lecturer' and is_enabled
    ) then
      raise exception 'F-04 ABORT: existing profile mismatch for %; no roles overwritten',rec.course_code;
    end if;

    insert into private.m2_staff_identities(user_id,login_id,email_delivery_enabled)
      values(new_instructor_uid,rec.demo_login,false)
      on conflict(user_id) do nothing;
    if not exists(
      select 1 from private.m2_staff_identities
      where user_id=new_instructor_uid and login_id=rec.demo_login
        and not email_delivery_enabled
    ) then
      raise exception 'F-04 ABORT: staff identity mismatch for %',rec.course_code;
    end if;

    insert into private.m2_permission_instructors(offering_id,instructor_id,active,assignment_basis)
      values(target_offering,new_instructor_uid,true,
        'F-04 demo appointment for Dante DEMO-R approved by project owner on 2026-11-28')
      on conflict(offering_id) do nothing;
    if not exists(
      select 1 from private.m2_permission_instructors
      where offering_id=target_offering and instructor_id=new_instructor_uid and active
    ) then
      raise exception 'F-04 ABORT: existing instructor mapping differs for %',rec.course_code;
    end if;

    -- Keep schedule labels aligned with the actual scoped authorized instructor.
    select lecturer into strict prior_lecturer from public.m2_offerings
      where id=target_offering and period_id='2026-1' and class_code='DEMO-R'
        and track='regular' and program='Teknik Informatika' for update;
    if prior_lecturer is distinct from rec.legacy_label
       and prior_lecturer is distinct from rec.full_name then
      raise exception 'F-04 ABORT: unexpected existing lecturer label for %',rec.course_code;
    end if;
    update public.m2_offerings set lecturer=rec.full_name where id=target_offering;
  end loop;

  -- Existing CSF101 displayed label was generic; do NOT change Andika's mapping.
  select lecturer into strict prior_lecturer from public.m2_offerings
    where id='2026-1-regular-CSF101' and class_code='DEMO-R' for update;
  if prior_lecturer is distinct from 'Dosen Simulasi 1'
     and prior_lecturer is distinct from 'Andika Prasetyo, S.Kom., M.Kom.' then
    raise exception 'F-04 ABORT: Andika schedule label differs unexpectedly';
  end if;
  update public.m2_offerings set lecturer='Andika Prasetyo, S.Kom., M.Kom.'
    where id='2026-1-regular-CSF101';

  select count(*) into n from public.m2_krs_items ki
    join private.m2_permission_instructors i on i.offering_id=ki.offering_id and i.active
    join public.profiles p on p.id=i.instructor_id and p.role='lecturer' and p.is_enabled
    join private.m2_staff_identities sid on sid.user_id=i.instructor_id and not sid.email_delivery_enabled
    where ki.user_id=student_uid and ki.period_id='2026-1';
  if n<>7 then
    raise exception 'F-04 ABORT: expected 7 active verified instructor mappings, got %',n;
  end if;
  if exists (
    select 1 from public.m2_krs_items ki
    join public.m2_offerings o on o.id=ki.offering_id
    join private.m2_permission_instructors i on i.offering_id=o.id
    join public.profiles p on p.id=i.instructor_id
    where ki.user_id=student_uid and ki.period_id='2026-1'
      and o.lecturer is distinct from p.full_name
  ) then
    raise exception 'F-04 ABORT: schedule label and authorized instructor diverged';
  end if;
end $f4$;
