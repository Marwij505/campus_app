// Mengurus pemeriksaan akun, batas sesi, dan logout.
//
// Saat ini akun masih demo dan sesi hanya berada di memori.
// Belum terhubung ke backend atau database.
// Ketika proses aplikasi ditutup, sesi ikut hilang.

import 'student_profile.dart';

/// Kesalahan login yang pesannya boleh ditampilkan kepada pengguna.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

/// Memisahkan pemeriksaan akun dari kode tampilan login.
class AuthService {
  AuthService({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  static const sessionDuration = Duration(minutes: 30);

  DateTime? _expiresAt;
  StudentProfile? _user;
  StudentProfile? get currentUser => hasSession ? _user : null;

  bool get hasSession {
    final expiresAt = _expiresAt;
    return expiresAt != null && _now().isBefore(expiresAt);
  }

  Duration get remainingSession {
    final expiresAt = _expiresAt;
    if (expiresAt == null) return Duration.zero;
    final remaining = expiresAt.difference(_now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<StudentProfile> login({
    required String identity,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));

<<<<<<< Updated upstream
    // Akun mahasiswa, pemeriksa BAP, dosen, dan staf keuangan khusus simulasi lokal.
=======
>>>>>>> Stashed changes
    final validIdentity = [
      '20240801001',
      '20240801002',
      'BAP001',
      'DOS001',
      'DOS002',
<<<<<<< Updated upstream
      'KEU001',
      'KEU002',
=======
      'FIN001',
      'KEU001',
>>>>>>> Stashed changes
    ].contains(identity);

    if (!validIdentity || password != '123456') {
      throw const AuthException('NIM / NIP atau password salah.');
    }

    _expiresAt = _now().add(sessionDuration);
    _user = StudentProfile(
      nim: identity,
      role: switch (identity) {
        'BAP001' => UserRole.bap,
        'DOS001' || 'DOS002' => UserRole.lecturer,
<<<<<<< Updated upstream
        'KEU001' || 'KEU002' => UserRole.finance,
=======
        'FIN001' || 'KEU001' => UserRole.finance,
>>>>>>> Stashed changes
        _ => UserRole.student,
      },
    );
    return _user!;
  }

  Future<void> requestReset(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }

  void logout() {
    _expiresAt = null;
    _user = null;
  }
}
