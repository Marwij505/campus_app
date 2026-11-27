import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/account_operation.dart';
import '../../data/profile_repository.dart';

typedef PermissionJson = Map<String, dynamic>;

List<PermissionJson> permissionRows(dynamic value) =>
    (value as List? ?? const [])
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();

abstract class PermissionRepository {
  String? get userId;
  Future<PermissionJson> load();
  Future<PermissionJson> command(String action, PermissionJson data);
  Future<PermissionJson> fileCommand(String action, PermissionJson data);
  Future<void> upload(PermissionJson data, Uint8List bytes);
  Future<Uint8List> download(String id);

  static String newRequestKey() {
    final raw = AccountOperation.newId();
    return '${raw.substring(0, 8)}-${raw.substring(8, 12)}-'
        '4${raw.substring(13, 16)}-8${raw.substring(17, 20)}-${raw.substring(20)}';
  }
}

class SupabasePermissionRepository implements PermissionRepository {
  SupabasePermissionRepository(this.client);
  final SupabaseClient client;

  @override
  String? get userId => client.auth.currentUser?.id;

  Future<PermissionJson> _call(String name, [PermissionJson? params]) async {
    final operation = AccountOperation(client, null);
    try {
      final result = await client
          .rpc(name, params: params)
          .timeout(const Duration(seconds: 25));
      operation.check();
      if (result is! Map) {
        throw const ProfileException('Respons izin tidak valid. Muat ulang.');
      }
      return Map<String, dynamic>.from(result);
    } on PostgrestException catch (error) {
      operation.check();
      throw ProfileException(switch (error.code) {
        'PT409' =>
          'Pengajuan atau jadwal berubah. Muat ulang sebelum melanjutkan.',
        '23505' =>
          'Sudah ada pengajuan aktif atau disetujui untuk pertemuan ini.',
        '42501' =>
          'Sesi, penugasan, atau hak akses tidak lagi sesuai. Muat ulang.',
        '22023' => error.message,
        _ => 'Operasi izin gagal. Muat ulang untuk memastikan statusnya.',
      });
    } catch (_) {
      operation.check();
      // A timeout is not evidence that the transaction failed. Caller keeps its key.
      throw const ProfileException(
        'Hasil belum dapat dikonfirmasi. Muat ulang atau ulangi dengan isian yang sama.',
      );
    }
  }

  @override
  Future<PermissionJson> load() => _call('m2_permission_inbox');

  @override
  Future<PermissionJson> command(String action, PermissionJson data) =>
      _call('m2_permission_command', {'p_action': action, 'p_data': data});

  @override
  Future<PermissionJson> fileCommand(String action, PermissionJson data) =>
      _call('m2_permission_file', {'p_action': action, 'p_data': data});

  Future<dynamic> _file(PermissionJson input) async {
    final operation = AccountOperation(client, null);
    try {
      final response = await client.functions
          .invoke('permission-file', body: input)
          .timeout(const Duration(seconds: 30));
      operation.check();
      if (response.status != 200) throw const FormatException();
      return response.data;
    } catch (_) {
      operation.check();
      throw const ProfileException(
        'Lampiran belum dapat dikonfirmasi. Muat ulang atau ulangi unggahan yang sama.',
      );
    }
  }

  @override
  Future<void> upload(PermissionJson data, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > 524288) {
      throw const ProfileException('Berkas harus berukuran 1–512 KB.');
    }
    final result = await _file({
      ...data,
      'action': 'upload',
      'base64': base64Encode(bytes),
    });
    if (result is! Map || result['state'] != 'ready') {
      throw const ProfileException('Unggahan belum terverifikasi. Muat ulang.');
    }
  }

  @override
  Future<Uint8List> download(String id) async {
    final result = await _file({'action': 'download', 'id': id});
    if (result is! List<int> || result.isEmpty || result.length > 524288) {
      throw const ProfileException('Isi lampiran tidak valid.');
    }
    return Uint8List.fromList(result);
  }
}
