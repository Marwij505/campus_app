import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'package:campus_app/features/attendance/attendance_page.dart';
import 'package:campus_app/features/attendance/attendance_repository.dart';

// ============================================================
// CAMPUS APP - D26 M1
// R01 ATTENDANCE EDITOR WIDGET REGRESSION TEST
// ============================================================
//
// Tujuan:
// 1. Menguji tampilan perubahan revisi jadwal.
// 2. Menguji tombol rekonsiliasi draf.
// 3. Menguji beberapa ukuran layar dan skala teks.
// 4. Tidak membuat SupabaseClient sungguhan.
// 5. Tidak menggunakan pumpAndSettle.
// 6. Tidak mengakses database atau jaringan.
//
// ============================================================

// Repository simulasi murni.
// Mengimplementasikan kontrak repository tanpa membuat
// koneksi Supabase, HTTP client, maupun auth timer.

class _FakeAttendanceRepository implements AttendanceRepository {
  int readCount = 0;

  @override
  SupabaseClient get client {
    throw StateError('SupabaseClient tidak boleh digunakan dalam widget test.');
  }

  @override
  Future<AttendanceJson> capabilities(
    String period, {
    AttendanceJson? cursor,
  }) async {
    throw StateError('Capabilities tidak diperlukan dalam pengujian editor.');
  }

  @override
  Future<AttendanceJson> read(
    String mode,
    String period, {
    AttendanceJson filters = const {},
    AttendanceJson? cursor,
  }) async {
    readCount++;

    if (period != '2026-1') {
      throw StateError('Periode tidak sesuai.');
    }

    if (mode != 'instructor_roster') {
      throw StateError('Unexpected read mode: $mode');
    }

    if (filters['session_id'] != 'session-fixture') {
      throw StateError('Session filter tidak sesuai.');
    }

    if (cursor != null) {
      throw StateError('Cursor tambahan tidak diharapkan.');
    }

    // Snapshot tersimpan memakai revisi 1,
    // sedangkan jadwal terkini sudah revisi 2.
    // Editor wajib menampilkan peringatan rekonsiliasi.

    return <String, dynamic>{
      'data': <String, dynamic>{
        'session_id': 'session-fixture',
        'state': 'draft',
        'version': 1,
        'event_revision': 1,
        'current_event_revision': 2,
        'snapshot_roster_digest': 'same',
        'current_roster_digest': 'same',
        'added_count': 0,
        'removed_count': 0,
        'records': <AttendanceJson>[],
      },
      'next_cursor': null,
    };
  }

  @override
  Future<AttendanceJson> command(String action, AttendanceJson payload) async {
    throw StateError('Mutasi tidak diizinkan dalam widget test: $action');
  }

  @override
  Future<AttendanceJson> notification(String id) async {
    throw StateError('Notifikasi tidak diperlukan dalam widget test.');
  }
}

// ============================================================
// TEST CASES
// ============================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const widths = <double>[320.0, 390.0, 820.0, 1280.0];

  const scales = <double>[1.0, 2.0];

  for (final width in widths) {
    for (final scale in scales) {
      testWidgets('R01 editor stale revision shown at '
          '$width scale $scale', (WidgetTester tester) async {
        // ==================================================
        // STEP 1 - KONFIGURASI LAYAR
        // ==================================================

        tester.view.devicePixelRatio = 1.0;

        tester.view.physicalSize = Size(width, 1800.0);

        addTearDown(tester.view.resetPhysicalSize);

        addTearDown(tester.view.resetDevicePixelRatio);

        // ==================================================
        // STEP 2 - REPOSITORY TANPA SUPABASE CLIENT
        // ==================================================

        final repository = _FakeAttendanceRepository();

        // ==================================================
        // STEP 3 - RENDER EDITOR
        // ==================================================

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              );
            },
            home: AttendanceEditorPage(
              repository: repository,
              period: '2026-1',
              event: <String, dynamic>{
                'session_id': 'session-fixture',
                'event_id': 'event-fixture',
                'event_revision': 2,
                'meeting': 1,
              },
            ),
          ),
        );

        // ==================================================
        // STEP 4 - RENDER TERBATAS
        // ==================================================
        //
        // Future dari fake repository akan diproses
        // melalui microtask pada pump berikutnya.
        //
        // Tidak menggunakan pumpAndSettle yang bisa
        // terjebak ketika ada animasi aktif.

        await tester.pump();

        await tester.pump(const Duration(milliseconds: 100));

        // ==================================================
        // STEP 5 - VERIFIKASI DATA
        // ==================================================

        expect(
          repository.readCount,
          1,
          reason: 'Editor harus membaca roster simulasi sekali.',
        );

        // ==================================================
        // STEP 6 - VERIFIKASI PERUBAHAN REVISI
        // ==================================================

        expect(
          find.textContaining('Perubahan roster/jadwal terdeteksi'),
          findsOneWidget,
          reason: 'Perubahan revisi 1 ke 2 harus terdeteksi.',
        );

        // ==================================================
        // STEP 7 - VERIFIKASI TOMBOL REKONSILIASI
        // ==================================================

        expect(
          find.textContaining('Tinjau & sinkronkan roster draf'),
          findsOneWidget,
          reason: 'Tombol rekonsiliasi harus tersedia.',
        );

        // ==================================================
        // STEP 8 - PASTIKAN TIDAK ADA EXCEPTION WIDGET
        // ==================================================

        expect(tester.takeException(), isNull);

        // ==================================================
        // STEP 9 - BERSIHKAN WIDGET TREE
        // ==================================================

        await tester.pumpWidget(const SizedBox.shrink());

        await tester.pump();
      });
    }
  }
}
