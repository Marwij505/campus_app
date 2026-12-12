import 'dart:async';

// Desember 2026 — satu pintu baca/tulis presensi SIMULASI.
// Tidak menyimpan token atau data antarakun; pemilik dan scope diperiksa server.
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/account_operation.dart';
import '../../data/profile_repository.dart';

typedef AttendanceJson = Map<String, dynamic>;

class AttendanceException implements Exception {
  const AttendanceException(this.message, {this.uncertain = false});
  final String message;
  final bool uncertain;
  @override
  String toString() => message;
}

/// Kode yang diketahui pasti gagal tidak boleh dianggap mungkin commit.
/// Gateway, respons tidak valid dan kode tidak dikenal: mutasi mungkin sukses.
AttendanceException classifyAttendanceRpcError(PostgrestException error) {
  final code = (error.code ?? '').trim().toUpperCase();
  if (code == '42501' || code == 'PGRST301') {
    return const AttendanceException(
      'Sesi atau hak akses tidak valid. Masuk ulang jika perlu.',
    );
  }
  if (code == 'PT409' || code == '23505') {
    return const AttendanceException(
      'Data telah berubah. Muat ulang sebelum menyimpan.',
    );
  }
  if (code == '22023' || code == '22P02' || code == '23514') {
    return const AttendanceException(
      'Input presensi tidak sesuai ketentuan. Periksa status dan alasan.',
    );
  }
  if (code == 'PGRST202' || code == '42883') {
    return const AttendanceException(
      'Backend presensi belum diterapkan. Periksa migrasi Supabase.',
    );
  }
  // 5xx, 08xxx, HTTP 504/502/503, dan kode yang tidak dikenali tidak
  // mengkonfirmasi rollback: jangan membuang frozen request key.
  return const AttendanceException(
    'Respons server belum dapat dipastikan. Periksa hasil sebelum retry identik.',
    uncertain: true,
  );
}

class AttendanceRepository {
  AttendanceRepository(this.client);
  final SupabaseClient client;

  Future<AttendanceJson> _call(String procedure, AttendanceJson args) async {
    // AccountOperation mencegah respons sesi pengguna sebelumnya digunakan.
    final guard = AccountOperation(client, null);
    try {
      final result = await client
          .rpc(procedure, params: args)
          .timeout(const Duration(seconds: 25));
      guard.check();
      if (result is! Map) {
        throw const AttendanceException(
          'Respons server tidak lengkap. Periksa hasil sebelum retry.',
          uncertain: true,
        );
      }
      final json = Map<String, dynamic>.from(result);
      if (json['contract_version'] != 1 || json['simulation'] == false) {
        // Receipt mutasi tidak punya field simulation; contract_version tetap wajib.
        throw const AttendanceException(
          'Versi kontrak presensi tidak sesuai; hasil belum dapat dipastikan.',
          uncertain: true,
        );
      }
      return json;
    } on PostgrestException catch (error) {
      throw classifyAttendanceRpcError(error);
    } on TimeoutException {
      throw const AttendanceException(
        'Respons server belum diterima. Baca hasil terbaru sebelum retry.',
        uncertain: true,
      );
    } on ProfileException catch (e) {
      throw AttendanceException(e.message);
    } on AttendanceException {
      rethrow;
    } catch (_) {
      // Putus jaringan setelah request terkirim dapat berarti server sudah commit.
      throw const AttendanceException(
        'Koneksi terputus; hasil operasi belum pasti.',
        uncertain: true,
      );
    }
  }

  Future<AttendanceJson> capabilities(
    String period, {
    AttendanceJson? cursor,
  }) => _call('d26_m1_attendance_capabilities', {
    'p_period': period,
    'p_cursor': cursor,
    'p_limit': 50,
  });

  Future<AttendanceJson> read(
    String mode,
    String period, {
    AttendanceJson filters = const {},
    AttendanceJson? cursor,
  }) => _call('d26_m1_attendance_read', {
    'p_mode': mode,
    'p_period': period,
    'p_filters': filters,
    'p_cursor': cursor,
    'p_limit': 50,
  });

  Future<AttendanceJson> command(String action, AttendanceJson payload) async {
    final result = await _call('d26_m1_attendance_command', {
      'p_action': action,
      'p_data': payload,
    });
    if (result['ok'] != true) {
      throw const AttendanceException(
        'Perintah belum dikonfirmasi; baca hasil terbaru sebelum retry.',
        uncertain: true,
      );
    }
    return result;
  }

  // Resolver notifikasi tidak menandai dibaca; tetap operasi baca saja.
  Future<AttendanceJson> notification(String id) =>
      _call('d26_m1_attendance_notice', {'p_notification_id': id});
}
