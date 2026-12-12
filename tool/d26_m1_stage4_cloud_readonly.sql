-- D26-M1 R01-R07 cloud post-deploy READ ONLY.
-- Does not substitute JWT caller/51+/race tests.
SELECT n.nspname AS schema_name, p.proname AS function_name,
  md5(p.prosrc) AS body_md5,
  pg_get_function_identity_arguments(p.oid) AS signature
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='private' AND p.proname IN (
 'd26_m1_attendance_read_impl','d26_m1_attendance_command_impl',
 'd26_m1_attendance_actor','d26_m1_attendance_validity')
ORDER BY function_name;

SELECT 'sessions' AS kind,count(*) AS total
 FROM private.d26_m1_attendance_sessions
UNION ALL SELECT 'records',count(*) FROM private.d26_m1_attendance_records
UNION ALL SELECT 'audit',count(*) FROM private.d26_m1_attendance_audit;

SELECT version,name FROM supabase_migrations.schema_migrations
WHERE version LIKE '20261211%' ORDER BY version;
