import 'dart:convert';

/// Identitas operasi dibuat satu kali; network retry tidak boleh mengambil
/// status/versi terbaru dengan request_key lama.
class AttendancePendingOperation {
  AttendancePendingOperation(this.action, Map<String, dynamic> payload)
    : _encodedPayload = jsonEncode(payload),
      requestKey = payload['request_key'] as String,
      sessionId = payload['session_id']?.toString(),
      expectedVersion = payload['expected_version'] as int;

  final String action;
  final String _encodedPayload;
  final String requestKey;
  final String? sessionId;
  final int expectedVersion;
  Map<String, dynamic> get payload =>
      Map<String, dynamic>.from(jsonDecode(_encodedPayload) as Map);

  /// Ketika pengguna mengubah formulir, payload frozen tetap utuh.
  bool matches(String nextAction, Map<String, dynamic> candidate) =>
      action == nextAction && _encodedPayload == jsonEncode(candidate);
}

/// Error server pasti (misal PT409) tidak disamakan dengan respons hilang.
/// Status belum dapat dipastikan WAJIB dibaca ulang sebelum retry identik.
bool requiresAttendanceReconciliation({required bool uncertain}) => uncertain;
