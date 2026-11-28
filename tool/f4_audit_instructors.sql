-- F-04 READ ONLY. Run in Supabase SQL Editor, before and after onboarding.
-- This query never changes Cloud data and does not return passwords or Auth emails.
select o.course_code, c.name as course_name, c.credits,
  o.class_code, o.lecturer as schedule_label,
  p.full_name as authorized_instructor,
  (i.active is true and p.role='lecturer' and p.is_enabled is true
    and sid.user_id is not null and sid.email_delivery_enabled is false) as mapping_usable,
  case when i.offering_id is null then 'NOT MAPPED'
       when i.active is false then 'INACTIVE'
       when p.role is distinct from 'lecturer' or p.is_enabled is distinct from true then 'INVALID ROLE'
       when sid.user_id is null then 'LOGIN ID MISSING'
       when sid.email_delivery_enabled is distinct from false then 'DEMO EMAIL RECOVERY ENABLED'
       when o.lecturer is distinct from p.full_name then 'SCHEDULE LABEL MISMATCH'
       else 'READY' end as f4_status,
  (s.user_id is not null) as accidentally_student,
  (staff.user_id is not null) as accidentally_privileged_staff
from public.students s0
join public.m2_krs k on k.user_id=s0.user_id and k.period_id='2026-1' and k.status='approved'
join public.m2_krs_items ki on ki.user_id=k.user_id and ki.period_id=k.period_id
join public.m2_offerings o on o.id=ki.offering_id
join public.m2_courses c on c.code=o.course_code
left join private.m2_permission_instructors i on i.offering_id=o.id
left join public.profiles p on p.id=i.instructor_id
left join private.m2_staff_identities sid on sid.user_id=i.instructor_id
left join public.students s on s.user_id=i.instructor_id
left join private.m2_staff staff on staff.user_id=i.instructor_id
where s0.nim='20240801001'
order by o.course_code;

-- Expected AFTER binding: exactly 7 rows, each READY, no student/staff privilege.
select (select count(*) from public.m2_krs_items ki join public.students s on s.user_id=ki.user_id
        where s.nim='20240801001' and ki.period_id='2026-1') as dante_krs_courses,
       (select sum(c.credits) from public.m2_krs_items ki join public.students s on s.user_id=ki.user_id
         join public.m2_offerings o on o.id=ki.offering_id join public.m2_courses c on c.code=o.course_code
         where s.nim='20240801001' and ki.period_id='2026-1') as dante_credits,
       (select count(*) from private.m2_permission_instructors where active) as total_active_offering_mappings;
