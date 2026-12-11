// Sinkronisasi Izin Online lintas peran via Supabase PostgREST:
// Mahasiswa (submit/revisi) <-> BAP (approve/reject/revision) <-> Dosen Akademik & Dosen Pembimbing (Hasil Izin).

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../features/leave/leave_models.dart';
import 'supabase_config.dart';

class SupabaseLeaveSync {
  SupabaseLeaveSync({
    SupabaseConfig? config,
    http.Client Function()? clientFactory,
  }) : config = config ?? SupabaseConfig.fromEnvironment,
       _clientFactory = clientFactory ?? http.Client.new;

  final SupabaseConfig config;
  final http.Client Function() _clientFactory;

  bool get isEnabled => config.isConfigured;

  /// Mengambil seluruh pengajuan izin lintas peran dari tabel `leave_requests`.
  Future<List<LeaveRequest>> fetchAll() async {
    if (!config.isConfigured) return const [];
    final client = _clientFactory();
    try {
      final response = await client
          .get(
            config.restUri('leave_requests', {'order': 'submitted_at.asc'}),
            headers: config.headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(_fromRow)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      client.close();
    }
  }

  /// Menyimpan atau memperbarui satu pengajuan izin ke Supabase (upsert by `id`).
  Future<void> upsert(LeaveRequest request) async {
    if (!config.isConfigured) return;
    final client = _clientFactory();
    try {
      final headers = {
        ...config.headers(),
        'Prefer': 'resolution=merge-duplicates',
      };
      await client
          .post(
            config.restUri('leave_requests', {'on_conflict': 'id'}),
            headers: headers,
            body: jsonEncode(_toRow(request)),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Tetap biarkan state lokal bekerja saat jaringan offline.
    } finally {
      client.close();
    }
  }

  static Map<String, dynamic> _toRow(LeaveRequest r) => {
    'id': r.id,
    'student_nim': r.studentId,
    'student_name': r.draft.value('Nama'),
    'leave_type': r.draft.value('Jenis izin'),
    'start_date': r.draft.value('Tanggal mulai'),
    'end_date': r.draft.value('Tanggal akhir'),
    'reason': r.draft.value('Alasan'),
    'recipient_codes': r.recipients.toList(),
    'status': r.status.name,
    'note': r.note,
    'reviewer': r.reviewer,
    'reviewed_at': r.reviewedAt?.toUtc().toIso8601String(),
    'submitted_at': r.submittedAt.toUtc().toIso8601String(),
    'version': r.version,
    'courses_json': [
      for (final c in r.draft.classes)
        {
          'course': c.course,
          'classCode': c.classCode,
          'date': c.date,
          'lecturerCode': c.lecturerCode,
        },
    ],
    'events_json': [
      for (final e in r.events)
        {
          'at': e.at.toUtc().toIso8601String(),
          'actor': e.actor,
          'description': e.description,
        },
    ],
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  static LeaveRequest _fromRow(Map<String, dynamic> r) {
    final draft = LeaveDraft();
    draft.fields['Nama'] = _str(r['student_name']);
    draft.fields['Program studi'] = 'Teknik Informatika';
    draft.fields['Jenis izin'] = _str(r['leave_type'], 'Sakit');
    draft.fields['Tanggal mulai'] = _str(r['start_date']);
    draft.fields['Tanggal akhir'] = _str(r['end_date']);
    draft.fields['Alasan'] = _str(r['reason']);

    final rawCourses = r['courses_json'];
    final classes = <LeaveClass>[];
    if (rawCourses is List && rawCourses.isNotEmpty) {
      for (final c in rawCourses.whereType<Map<String, dynamic>>()) {
        classes.add(
          LeaveClass(
            course: _str(c['course']),
            classCode: _str(c['classCode']),
            date: _str(c['date']),
            lecturerCode: _str(c['lecturerCode']),
          ),
        );
      }
    } else if (r['recipient_codes'] is List) {
      for (final code in (r['recipient_codes'] as List).whereType<String>()) {
        classes.add(
          LeaveClass(
            course: 'Perkuliahan Terdampak',
            classCode: 'A',
            date: _str(r['start_date']),
            lecturerCode: code,
          ),
        );
      }
    }
    draft.classes
      ..clear()
      ..addAll(classes.isEmpty ? [LeaveClass()] : classes);

    final rawEvents = r['events_json'];
    final events = rawEvents is List
        ? rawEvents
            .whereType<Map<String, dynamic>>()
            .map(
              (e) => LeaveEvent(
                DateTime.tryParse(_str(e['at'])) ?? DateTime.now(),
                _str(e['actor']),
                _str(e['description']),
              ),
            )
            .toList()
        : <LeaveEvent>[];

    final status = switch (r['status']) {
      'approved' => LeaveStatus.approved,
      'rejected' => LeaveStatus.rejected,
      'revision' => LeaveStatus.revision,
      _ => LeaveStatus.pending,
    };

    return LeaveRequest(
      id: _str(r['id']),
      studentId: _str(r['student_nim']),
      draft: draft,
      submittedAt:
          DateTime.tryParse(_str(r['submitted_at'])) ?? DateTime.now(),
      version: r['version'] is num ? (r['version'] as num).toInt() : 1,
      status: status,
      note: _str(r['note']),
      reviewer: r['reviewer'] as String?,
      reviewedAt: r['reviewed_at'] is String
          ? DateTime.tryParse(r['reviewed_at'] as String)
          : null,
      events: events,
    );
  }

  static String _str(Object? v, [String fallback = '']) =>
      v is String ? v : fallback;
}
