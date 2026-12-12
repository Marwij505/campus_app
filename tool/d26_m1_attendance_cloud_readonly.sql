-- D26-M1 CP2–CP8: PEMERIKSAAN SUPABASE SETELAH migrasi (read-only).
-- Jalankan pada SQL Editor PROYEK campus-app yang benar, setelah membandingkan baseline.
-- Jangan tempel password/service-role/token di screenshot.

-- A. Pastikan tiga tabel ada dan RLS wajib aktif.
select n.nspname as schema_name,c.relname as table_name,c.relrowsecurity as rls_enabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='private' and c.relname in
 ('d26_m1_attendance_sessions','d26_m1_attendance_records','d26_m1_attendance_audit')
order by c.relname;

-- B. Hanya empat endpoint RPC publik, signature tepat.
select n.nspname as schema_name,p.proname as function_name,
 pg_get_function_identity_arguments(p.oid) as arguments,
 p.prosecdef as security_definer,
 has_function_privilege('anon',p.oid,'EXECUTE') as anon_execute,
 has_function_privilege('authenticated',p.oid,'EXECUTE') as authenticated_execute
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.proname like 'd26_m1_attendance_%'
order by p.proname;

-- C. Tidak ada table grant mentah untuk anon/authenticated.
select c.relname as table_name,
 has_table_privilege('anon',c.oid,'SELECT') as anon_select,
 has_table_privilege('authenticated',c.oid,'SELECT') as authenticated_select,
 has_table_privilege('authenticated',c.oid,'INSERT,UPDATE,DELETE') as authenticated_write
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='private' and c.relname like 'd26_m1_attendance_%'
order by c.relname;

-- D. Data November tidak dihancurkan. Angka wajar berbeda jika ada perubahan sah.
select (select count(*) from public.students) as students,
       (select count(*) from public.m2_krs) as krs,
       (select count(*) from public.m2_events) as events,
       (select count(*) from private.d26_m1_attendance_sessions) as attendance_sessions,
       (select count(*) from private.d26_m1_attendance_records) as attendance_records,
       (select count(*) from private.d26_m1_attendance_audit) as attendance_audit;

-- E. Pemeriksaan perubahan tanpa membeberkan data pribadi.
select s.state,count(*) as sessions,count(r.student_id) as roster_records
from private.d26_m1_attendance_sessions s
left join private.d26_m1_attendance_records r on r.session_id=s.id
group by s.state order by s.state;
