// D26-M1 tahap 1: aturan payload UI yang tidak menggantikan validasi server.
// Dipisah agar regresi status final dan pengakuan izin dapat diuji tanpa Cloud.

bool isFinalAttendanceStatusAllowed(String? status) =>
    status == 'H' || status == 'I' || status == 'S' || status == 'A';

bool needsAttendancePermissionReview(
  Map<String, dynamic> record,
  String? status,
) {
  if (status != 'A' || record['approved_permission_id'] == null) return false;
  return record['reviewed_permission_id'] != record['approved_permission_id'] ||
      record['reviewed_permission_version'] !=
          record['approved_permission_version'];
}

// Hanya ID/version, tidak menyalin alasan medis atau file izin.
Map<String, dynamic> attendanceAcknowledgementFields(
  Map<String, dynamic> record,
  String? status,
  String reason,
) {
  if (status != 'A' || record['approved_permission_id'] == null) {
    return <String, dynamic>{};
  }
  final version = record['approved_permission_version'];
  final trimmed = reason.trim();
  if (version is! int ||
      version <= 0 ||
      trimmed.runes.length < 3 ||
      trimmed.runes.length > 500) {
    throw const FormatException(
      'Review Alpa memerlukan version izin dan alasan 3 sampai 500 karakter.',
    );
  }
  return <String, dynamic>{
    'reviewed_permission_id': record['approved_permission_id'],
    'reviewed_permission_version': version,
    'review_reason': trimmed,
  };
}

bool attendanceEventNeedsReview(Map<String, dynamic>? session) {
  if (session == null || session['state'] != 'final') return false;
  if (session['event_revision'] == null ||
      session['current_event_revision'] == null) {
    return false;
  }
  return session['event_revision'] != session['current_event_revision'];
}

/// R01: evaluasi draf menggunakan revisi yang DISIMPAN saat sesi dibuat,
/// bukan revisi kartu worklist terkini. Field yang hilang bukan bukti sinkron.
bool attendanceDraftNeedsReconcile(Map<String, dynamic>? session) {
  if (session == null || session['state'] == 'final') return false;
  final stored = session['event_revision'];
  final current = session['current_event_revision'];
  final previousRoster = session['snapshot_roster_digest'];
  final currentRoster = session['current_roster_digest'];
  if (stored == null ||
      current == null ||
      previousRoster == null ||
      currentRoster == null) {
    throw const FormatException('Snapshot draf tidak lengkap. Muat ulang.');
  }
  return stored != current || previousRoster != currentRoster;
}
