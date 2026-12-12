import 'package:flutter_test/flutter_test.dart';
import 'package:campus_app/features/attendance/attendance_request_key.dart';

void main() {
  test('UUID mutasi berbentuk v4 dan berbeda pada pemanggilan berulang', () {
    final generated = <String>{};
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    for (var i = 0; i < 250; i++) {
      final key = newAttendanceRequestKey();
      expect(pattern.hasMatch(key), isTrue);
      expect(generated.add(key), isTrue);
    }
  });
}
