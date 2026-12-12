-- READ-ONLY CP1 V04. User or authorized agent; target campus-app / taqmosufhapstehgeonz.
-- Pure catalog/aggregate SELECTs. No application RPC, mutation or role probing.
-- Result set 1: compare every version/name with the local manifest (23 rows).
select version, name from supabase_migrations.schema_migrations order by version;

-- Result set 2: anonymous aggregate baseline; no names, UUIDs or credentials.
select now() as checked_at,
 (select count(*) from auth.users) as auth_users,
 (select count(*) from public.profiles) as profiles,
 (select count(*) from public.students) as students,
 (select count(*) from public.m2_registrations) as registrations,
 (select count(*) from private.m2_permission_instructors where active) as instructors,
 (select count(distinct instructor_id) from private.m2_permission_instructors where active) as distinct_instructors,
 (select count(*) from private.m2_permission_advisors where active) as advisors,
 (select count(*) from private.m2_permission_monitors where active) as monitors,
 (select count(*) from public.m2_permission_requests) as permission_requests,
 (select count(*) from public.m2_invoices) as invoices,
 (select count(*) from public.m2_allocations) as allocations,
 (select sum(amount) from public.m2_allocations) as allocated_amount,
 (select count(*) from public.m2_equivalences) as equivalences,
 (select count(*) from public.m2_registrations where demo_now is not null) as clock_overrides,
 (select count(*) from pg_class c join pg_namespace n on n.oid=c.relnamespace
   where n.nspname in ('public','private') and c.relkind='r'
   and (c.relname like '%attendance%' or c.relname like '%presensi%')) as attendance_tables;

-- Result set 3: approved enrollment, scoped instructor readiness.
select k.period_id, k.status, count(*) as items, sum(c.credits) as credits,
 count(distinct i.instructor_id) as mapped_instructors
from public.m2_krs k
join public.m2_krs_items ki using(user_id,period_id)
join public.m2_offerings o on o.id=ki.offering_id
join public.m2_courses c on c.code=o.course_code
left join private.m2_permission_instructors i on i.offering_id=o.id and i.active
group by k.period_id,k.status;

-- Result set 4: role/assignment consistency. Every result should be zero.
select
 (select count(*) from private.m2_permission_instructors i join public.profiles p on p.id=i.instructor_id
   where i.active and (p.role<>'lecturer' or not p.is_enabled)) as invalid_instructors,
 (select count(*) from private.m2_permission_advisors a join public.profiles p on p.id=a.advisor_id
   where a.active and (p.role<>'lecturer' or not p.is_enabled)) as invalid_advisors,
 (select count(*) from private.m2_permission_monitors m join public.profiles p on p.id=m.user_id
   where m.active and (p.role<>'bap' or not p.is_enabled)) as invalid_monitors,
 (select count(distinct i.instructor_id) from private.m2_permission_instructors i
   join private.m2_staff s on s.user_id=i.instructor_id where i.active) as instructors_global_staff;

-- Result set 5: exactly eight relevant tables, RLS and privileges.
select n.nspname as schema_name,c.relname as table_name,c.relrowsecurity as rls,
 has_table_privilege('anon',c.oid,'SELECT') as anon_select,
 has_table_privilege('authenticated',c.oid,'SELECT') as authenticated_select,
 has_table_privilege('authenticated',c.oid,'INSERT,UPDATE,DELETE') as authenticated_write
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where c.relkind='r' and (
 (n.nspname='private' and c.relname in ('m2_permission_advisors','m2_permission_instructors','m2_permission_monitors'))
 or (n.nspname='public' and c.relname in ('m2_events','m2_krs','m2_krs_items','m2_permission_requests','m2_notifications')))
order by n.nspname,c.relname;

-- Result set 6: exactly ten function signatures; metadata, not caller tests.
select n.nspname as schema_name,p.oid::regprocedure::text as signature,
 p.prosecdef as security_definer,p.proconfig as settings,
 has_function_privilege('anon',p.oid,'EXECUTE') as anon_execute,
 has_function_privilege('authenticated',p.oid,'EXECUTE') as authenticated_execute
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('public','private') and p.proname in
 ('profile_session_valid','m2_schedule','m2_permission_context','m2_permission_access',
  'm2_permission_command','m2_now','m2_chat_profile_context')
order by n.nspname,p.proname;
