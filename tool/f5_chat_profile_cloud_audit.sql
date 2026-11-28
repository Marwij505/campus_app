-- F-05 post-deploy read-only checks, run from Supabase SQL Editor.
-- This runs with the SQL Editor admin context, NOT a student's JWT.
-- Passing this audit does NOT replace end-to-end session testing in Planning 8.
select version, name from supabase_migrations.schema_migrations
where name = 'f5_chat_profile_context' order by version desc;

select n.nspname || '.' || p.proname as function_name,
       p.prosecdef as security_definer,
       has_function_privilege('anon', p.oid, 'EXECUTE') as anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_execute,
       coalesce(array_to_string(p.proconfig, ';'), '') as settings
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where p.proname='m2_chat_profile_context'
  and n.nspname in ('private','public')
order by n.nspname;

-- Does not fetch another student's profile through the RPC; it only verifies
-- authoritative source rows for Dante under an ADMIN review context.
select r.period_id, r.entry_year, r.semester, r.campus,
       case when a.active and p.role='lecturer' and p.is_enabled
             then p.full_name else null end as permission_advisor
from public.students s
join public.m2_registrations r on r.user_id=s.user_id
left join private.m2_permission_advisors a
  on a.student_id=r.user_id and a.period_id=r.period_id and a.active
left join public.profiles p on p.id=a.advisor_id
where s.nim='20240801001'
order by r.period_id;
