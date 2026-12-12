-- D26-M1 A01/A02/A05/A10: pemeriksaan BACA-SAJA setelah forward-fix diterapkan.
-- Jalankan hanya pada project Supabase yang benar. Tidak mengubah data.
-- Hasil 0 pada jumlah pelanggaran tidak menggantikan tes dua koneksi.

select count(*) as invalid_final_null_count
from private.d26_m1_attendance_sessions s
join private.d26_m1_attendance_records r on r.session_id=s.id
where s.state='final' and r.status is null;

select count(*) as audit_with_record_delta_count
from private.d26_m1_attendance_audit a
where a.safe_delta ? 'records';

select count(*) as missing_audit_delta_count
from private.d26_m1_attendance_audit a
where a.occurred_at >= date '2026-12-11' and not a.safe_delta ? 'records';

select p.proname, p.prosecdef as security_definer,
       (p.prosrc like '%Status final tidak boleh Belum Dicatat%') as has_final_null_guard,
       (p.prosrc like '%v_notice_all%') as has_review_notification,
       (p.prosrc like '%v_record_delta%') as has_safe_delta,
       (p.prosrc like '%a.expires_at>clock_timestamp()%') as has_session_recheck
from pg_proc p
join pg_namespace n on n.oid=p.pronamespace
where n.nspname='private' and p.proname='d26_m1_attendance_command_impl';
