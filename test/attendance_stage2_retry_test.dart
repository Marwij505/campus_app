import 'package:flutter_test/flutter_test.dart';
import 'package:campus_app/features/attendance/attendance_retry_policy.dart';

void main() {
  test('A08 payload, key dan expected_version dibekukan', () {
    final payload = <String, dynamic>{
      'request_key': 'key-1', 'session_id': 's-1', 'expected_version': 4,
      'entries': <Map<String, dynamic>>[
        {'student_id': 'u-1', 'status': 'H'}
      ],
    };
    final pending = AttendancePendingOperation('save_batch', payload);
    (payload['entries'] as List).first['status'] = 'A';
    expect((pending.payload['entries'] as List).first['status'], 'H');
    expect(pending.expectedVersion, 4);
    expect(pending.requestKey, 'key-1');
    expect(pending.matches('save_batch', payload), false);
    expect(requiresAttendanceReconciliation(uncertain: true), true);
    expect(requiresAttendanceReconciliation(uncertain: false), false);
  });
}
