import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:campus_app/features/attendance/attendance_repository.dart';
import 'package:campus_app/features/attendance/attendance_stage1_rules.dart';

void main() {
  test('R01: reopen draft stored1/current2/worklist2 tetap perlu refresh', () {
    expect(
      attendanceDraftNeedsReconcile({
        'state': 'draft',
        'event_revision': 1,
        'current_event_revision': 2,
        'snapshot_roster_digest': 'same',
        'current_roster_digest': 'same',
      }),
      true,
    );
    expect(
      attendanceDraftNeedsReconcile({
        'state': 'draft',
        'event_revision': 2,
        'current_event_revision': 2,
        'snapshot_roster_digest': 'same',
        'current_roster_digest': 'same',
      }),
      false,
    );
    expect(
      () => attendanceDraftNeedsReconcile({
        'state': 'draft',
        'event_revision': 1,
        'snapshot_roster_digest': 'same',
        'current_roster_digest': 'same',
      }),
      throwsFormatException,
    );
  });

  test('R02: certain business denials versus uncertain gateway/unknown', () {
    for (final code in ['42501', 'PT409', '22023', '23505', 'PGRST202']) {
      expect(
        classifyAttendanceRpcError(
          PostgrestException(message: 'test', code: code),
        ).uncertain,
        false,
        reason: code,
      );
    }
    for (final code in ['502', '503', '504', 'PGRST000', '08006', 'XX000']) {
      expect(
        classifyAttendanceRpcError(
          PostgrestException(message: 'test', code: code),
        ).uncertain,
        true,
        reason: code,
      );
    }
  });
}
