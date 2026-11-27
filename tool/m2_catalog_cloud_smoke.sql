-- Planning 5B: focused SQL validation. Every session fixture rolls back.
-- SQL role/claim setup validates deployed RLS, not a fresh HTTP Auth login.
begin;
set local statement_timeout='30s';
do $$ declare n integer:=0; r record; t text; u uuid; sid uuid; begin
 for r in select * from (values(2012,67),(2017,62),(2019,86),(2022,71),(2026,23)) x(year,expected) loop
   assert (select count(*) from public.m2_catalog_courses c join public.m2_curricula v on v.id=c.curriculum_id where v.year=r.year)=r.expected, 'catalog year count'; n:=n+1;
 end loop;
 assert (select count(*) from public.m2_catalog_evidence)=442, 'evidence count'; n:=n+1;
 assert (select count(*) from public.m2_catalog_sources)=8, 'source count'; n:=n+1;
 assert (select count(*) from public.m2_catalog_equivalence_rules)=0, 'no fabricated rules'; n:=n+1;
 assert (select count(*) from public.m2_catalog_equivalence_members)=0, 'no fabricated mappings'; n:=n+1;
 assert not exists(select 1 from public.m2_catalog_courses where semester=10 or name='-'), 'quarantine excluded'; n:=n+1;
 assert (select count(*) from public.m2_catalog_selection_members)=11, 'religion alternatives'; n:=n+1;
 assert (select sum(c.credits) from public.m2_catalog_courses c join public.m2_curricula v on v.id=c.curriculum_id
   where v.year=2022 and c.semester between 1 and 8 and c.catalog_role<>'selection_alternative')=169, '2022 catalog excludes double religion count'; n:=n+1;
 assert (select count(*) from public.m2_catalog_legacy_links)=19, 'legacy linked only'; n:=n+1;
 assert not exists(select 1 from public.m2_catalog_courses c left join public.m2_catalog_evidence e on e.course_id=c.id where e.course_id is null), 'all courses have evidence'; n:=n+1;
 assert not exists(select curriculum_id,code from public.m2_catalog_courses group by curriculum_id,code having count(*)>1), 'no duplicate versions'; n:=n+1;
 foreach t in array array['m2_curricula','m2_catalog_sources','m2_catalog_courses','m2_catalog_evidence','m2_catalog_selection_groups',
   'm2_catalog_selection_members','m2_catalog_legacy_links','m2_catalog_equivalence_rules','m2_catalog_equivalence_members'] loop
   assert (select relrowsecurity from pg_class where oid=('public.'||t)::regclass), 'RLS enabled'; n:=n+1;
   assert not has_table_privilege('anon','public.'||t,'select,insert,update,delete'), 'anon denied'; n:=n+1;
   assert has_table_privilege('authenticated','public.'||t,'select')
     and not has_table_privilege('authenticated','public.'||t,'insert,update,delete'), 'authenticated read only'; n:=n+1;
 end loop;
 assert not (select prosecdef from pg_proc where oid='public.m2_reference_catalog(integer,text)'::regprocedure), 'RPC invoker'; n:=n+1;
 assert not has_function_privilege('anon','public.m2_reference_catalog(integer,text)','execute'), 'anonymous RPC denied'; n:=n+1;
 select user_id into strict u from public.students where nim='20240801001';
 assert (select sum(c.credits) from public.m2_krs_items i join public.m2_offerings o on o.id=i.offering_id
   join public.m2_courses c on c.code=o.course_code where i.user_id=u and i.period_id='2026-1')=19, 'Dante 19 SKS'; n:=n+1;
 assert (select status='approved' and version=1 from public.m2_krs where user_id=u and period_id='2026-1'), 'Dante approved'; n:=n+1;
 assert (select curriculum='2026' and semester=1 and status='active' from public.m2_registrations where user_id=u and period_id='2026-1'), 'Dante registration'; n:=n+1;
 assert not exists(select 1 from public.m2_equivalences where user_id=u), 'Dante no equivalence'; n:=n+1;
 -- Existing Auth session only; no Auth account/session creation or persistent renewal.
 select id into strict sid from auth.sessions where user_id=u order by created_at desc limit 1;
 insert into private.app_sessions(session_id,user_id,started_at,expires_at)
 values(sid,u,now(),now()+interval '5 minutes')
 on conflict(session_id) do update set expires_at=excluded.expires_at,revoked_at=null;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'session_id',sid,'role','authenticated')::text,true);
 perform set_config('m2.catalog_checks',n::text,true);
end $$;
set local role authenticated;
do $$ declare j jsonb; n integer:=current_setting('m2.catalog_checks')::integer; denied boolean:=false; begin
 assert private.profile_session_valid(), 'valid isolated session'; n:=n+1;
 j:=public.m2_reference_catalog(2026);
 assert jsonb_array_length(j->'curricula')=5, 'five curriculum choices'; n:=n+1;
 assert jsonb_array_length(j->'courses')=23, '2026 read contract'; n:=n+1;
 assert j->>'reference_only'='true', 'reference not operational KRS'; n:=n+1;
 assert (j->>'server_now')::timestamptz=now(), 'server time'; n:=n+1;
 assert jsonb_array_length(j->'my_equivalences')=0 and jsonb_array_length(j->'equivalence_rules')=0, 'separate empty rule/decision'; n:=n+1;
 assert jsonb_array_length(public.m2_reference_catalog(2022)->'courses')=71, '2022 read contract'; n:=n+1;
 assert jsonb_array_length(public.m2_reference_catalog(1999)->'courses')=0, 'missing year is empty'; n:=n+1;
 assert jsonb_array_length(public.m2_reference_catalog(2026,'Unknown')->'courses')=0, 'program isolation'; n:=n+1;
 begin
   insert into public.m2_curricula(program,year,revision,coverage,notes) values('DENIED',2026,'fixture','partial','');
 exception when insufficient_privilege then denied:=true; end;
 assert denied,'client writes denied'; n:=n+1;
 perform set_config('m2.catalog_checks',n::text,true);
end $$;
reset role;
do $$ begin
 update private.app_sessions set expires_at=now()-interval '1 second'
 where session_id=(current_setting('request.jwt.claims')::jsonb->>'session_id')::uuid;
end $$;
set local role authenticated;
do $$ declare n integer:=current_setting('m2.catalog_checks')::integer; denied boolean:=false; begin
 assert not private.profile_session_valid(), 'expired fixture session'; n:=n+1;
 assert (select count(*) from public.m2_catalog_courses)=0, 'expired session RLS'; n:=n+1;
 begin perform public.m2_reference_catalog(2026); exception when insufficient_privilege then denied:=true; end;
 assert denied,'expired RPC denied'; n:=n+1;
 perform set_config('m2.catalog_checks',n::text,true);
end $$;
reset role;
set local role anon;
do $$ declare n integer:=current_setting('m2.catalog_checks')::integer; denied boolean:=false; begin
 begin perform public.m2_reference_catalog(2026); exception when insufficient_privilege then denied:=true; end;
 assert denied,'anon RPC runtime denied'; n:=n+1;
 denied:=false;
 begin perform 1 from public.m2_catalog_courses; exception when insufficient_privilege then denied:=true; end;
 assert denied,'anon table runtime denied'; n:=n+1;
 perform set_config('m2.catalog_checks',n::text,true);
end $$;
reset role;
select current_setting('m2.catalog_checks')::integer as assertions_passed, 'ROLLBACK' as fixture_cleanup;
rollback;
