// Mengurus pemeriksaan akun, batas sesi, dan logout melalui Supabase Auth
// (dengan fallback demo lokal jika SupabaseConfig belum diisi).

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'student_profile.dart';
import 'supabase_config.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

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
    final id = identity.trim();
    if (SupabaseConfig.isConfigured) {
      return _loginSupabase(id, password);
    }
    return _loginDemo(id, password);
  }

  Future<StudentProfile> _loginSupabase(
    String identity,
    String password,
  ) async {
    final email = identity.contains('@')
        ? identity.toLowerCase()
        : '${identity.toLowerCase()}@kampus.ac.id';
    final client = sb.Supabase.instance.client;

    try {
      final res = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final uid = res.user?.id;
      if (uid == null) {
        throw const AuthException('NIM / NIP atau password salah.');
      }

      final profile = await client
          .from('profiles')
          .select('nim, name, role, program, semester')
          .eq('id', uid)
          .maybeSingle();

      if (profile == null) {
        await client.auth.signOut();
        throw const AuthException(
          'Profil akun belum terdaftar di tabel profiles Supabase.',
        );
      }

      final role = switch (profile['role'] as String?) {
        'finance' => UserRole.finance,
        'bap' => UserRole.bap,
        'lecturer' => UserRole.lecturer,
        _ => UserRole.student,
      };

      _expiresAt = _now().add(sessionDuration);
      _user = StudentProfile(
        nim: (profile['nim'] as String?) ?? identity,
        role: role,
        name: (profile['name'] as String?) ?? '',
        major: (profile['program'] as String?) ?? '',
        semester: (profile['semester'] as num?)?.toInt() ?? 1,
      );
      return _user!;
    } on sb.AuthException {
      throw const AuthException('NIM / NIP atau password salah.');
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Gagal terhubung ke server Supabase.');
    }
  }

  Future<StudentProfile> _loginDemo(String identity, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));

    final validIdentity = [
      '20240801001',
      '20240801002',
      'BAP001',
      'DOS001',
      'DOS002',
      'FIN001',
      'KEU001',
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
        'FIN001' || 'KEU001' => UserRole.finance,
        _ => UserRole.student,
      },
    );
    return _user!;
  }

  Future<void> requestReset(String email) async {
    if (SupabaseConfig.isConfigured) {
      await sb.Supabase.instance.client.auth.resetPasswordForEmail(
        email.trim(),
      );
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }

  void logout() {
    _expiresAt = null;
    _user = null;
    if (SupabaseConfig.isConfigured) {
      sb.Supabase.instance.client.auth.signOut().ignore();
    }
  }
}
