import 'package:flutter_test/flutter_test.dart';
import 'package:campus_app/features/attendance/attendance_stage1_rules.dart';

void main() {
  final approved = <String, dynamic>{
    'student_id': 'student-1',
    'status': 'A',
    'approved_permission_id': 'permission-1',
    'approved_permission_version': 4,
    'reviewed_permission_id': null,
    'reviewed_permission_version': null,
  };

  test('A01: final tidak menerima null, draft tetap boleh null', () {
    for (final value in ['H', 'I', 'S', 'A']) {
      expect(isFinalAttendanceStatusAllowed(value), isTrue);
    }
    expect(isFinalAttendanceStatusAllowed(null), isFalse);
    expect(isFinalAttendanceStatusAllowed(''), isFalse);
    expect(isFinalAttendanceStatusAllowed('_'), isFalse);
  });

  test('A02: Alpa + izin baru membutuhkan acknowledgement yang eksplisit', () {
    expect(needsAttendancePermissionReview(approved, 'A'), isTrue);
    final data = attendanceAcknowledgementFields(
      approved, 'A', 'Izin telah ditinjau',
    );
    expect(data['reviewed_permission_id'], 'permission-1');
    expect(data['reviewed_permission_version'], 4);
    expect(data['review_reason'], 'Izin telah ditinjau');
    expect(data.keys, containsAll(['reviewed_permission_id',
      'reviewed_permission_version', 'review_reason']));
    expect(data, isNot(contains('reason_medical')));
    expect(needsAttendancePermissionReview({
      ...approved,
      'reviewed_permission_id': 'permission-1',
      'reviewed_permission_version': 4,
    }, 'A'), isFalse);
  });

  test('A02: status lain tidak mengirim metadata review', () {
    expect(needsAttendancePermissionReview(approved, 'H'), isFalse);
    expect(attendanceAcknowledgementFields(approved, 'H', ''), isEmpty);
    expect(attendanceAcknowledgementFields({
      ...approved, 'approved_permission_id': null,
    }, 'A', ''), isEmpty);
  });

  test('A02: input review kurang atau version hilang ditolak lokal', () {
    expect(() => attendanceAcknowledgementFields(approved, 'A', 'ab'),
      throwsFormatException);
    expect(() => attendanceAcknowledgementFields({
      ...approved, 'approved_permission_version': null,
    }, 'A', 'Sudah diperiksa'), throwsFormatException);
  });

  test('A02: event review hanya bila revisi berubah pada final', () {
    expect(attendanceEventNeedsReview({
      'state': 'final', 'event_revision': 1, 'current_event_revision': 2,
    }), isTrue);
    expect(attendanceEventNeedsReview({
      'state': 'final', 'event_revision': 2, 'current_event_revision': 2,
    }), isFalse);
    expect(attendanceEventNeedsReview({
      'state': 'draft', 'event_revision': 1, 'current_event_revision': 2,
    }), isFalse);
  });
}
