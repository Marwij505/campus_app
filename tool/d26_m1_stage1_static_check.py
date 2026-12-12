#!/usr/bin/env python3
"""Pemeriksaan source D26-M1 Stage 1 (bukan tes PostgreSQL/Flutter/Cloud)."""
from pathlib import Path
import hashlib
import re

root = Path(__file__).resolve().parents[1]
legacy = root / 'supabase/migrations/20261209221500_d26_m1_attendance.sql'
patch = root / 'supabase/migrations/20261211090000_d26_m1_attendance_stage1_forward_fix.sql'
ui = root / 'lib/features/attendance/attendance_page.dart'
helper = root / 'lib/features/attendance/attendance_stage1_rules.dart'
spec = root / 'docs/d26_m1_schema_rpc.md'

legacy_sql = legacy.read_text(encoding='utf-8')
new_sql = patch.read_text(encoding='utf-8')
code = ui.read_text(encoding='utf-8')
rule_code = helper.read_text(encoding='utf-8')

checks = {
    'A01 server correct null ditolak': "p_action='correct' and v_status is null" in new_sql,
    'A01 final invariant keseluruhan roster': 'Invariant struktur presensi final' in new_sql,
    'A01 client status final nonnull': 'isFinalAttendanceStatusAllowed(status)' in code,
    'A02 server A->A membandingkan review metadata':
        'r.reviewed_permission_version is distinct from' in new_sql,
    'A02 izin approved dan versi dikunci': 'limit 1 for share' in new_sql,
    'A02 event review-only': "v_event_review:=true" in new_sql and
        "v_changed:=v_changed+1" in new_sql,
    'A02 notice event-wide': 'if v_notice_all then' in new_sql,
    'A02 UI mengirim ack izin': 'attendanceAcknowledgementFields(' in code,
    'A02 UI konfirmasi event review': 'Review revisi jadwal tanpa ubah status' in code,
    'A05 before and after status/reference audit':
        "'before',b.obj,'after',a.obj" in new_sql,
    'A05 tidak ada raw note di safe delta':
        "'has_sickness_note',r.sickness_note is not null" in new_sql and
        "'sickness_note',r.sickness_note" not in new_sql.split('  -- A05: Delta aman')[1],
    'A10 profile dan session row locks':
        'p.role=\'lecturer\' and p.is_enabled for share' in new_sql and
        'a.expires_at>clock_timestamp() for share' in new_sql,
    'A10 assignment row lock':
        new_sql.count('and i.instructor_id=v_actor and i.active for share') >= 3,
    'A10 record locks': 'order by r.student_id for update' in new_sql,
    'A10 sebelum return cek ulang session':
        "a.expires_at>clock_timestamp();" in new_sql,
    'Forward only, dua fungsi replace, tidak ada DDL destructive':
        new_sql.count('create or replace function private.')==2 and
        not re.search(r'\b(drop|truncate|delete\s+from\s+public\.m2_|alter\s+table\s+public\.m2_)\b', new_sql, re.I),
    'Kontrak unchanged': 'Aksi allowlist' in spec.read_text(encoding='utf-8'),
    'UI helper test tersedia': (root/'test/attendance_stage1_rules_test.dart').exists(),
}

for item, ok in checks.items():
    print(('PASS' if ok else 'FAIL') + ' | ' + item)
print('Legacy migration SHA256:', hashlib.sha256(legacy.read_bytes()).hexdigest())
print('Patch migration SHA256: ', hashlib.sha256(patch.read_bytes()).hexdigest())
print('CHECK COUNT: ', sum(checks.values()), '/', len(checks))
assert all(checks.values()), 'Static source check failed (NOT runtime verification)'
print('STATIC SOURCE CHECK PASS. Database, Flutter, race, and Cloud are NOT VERIFIED.')
