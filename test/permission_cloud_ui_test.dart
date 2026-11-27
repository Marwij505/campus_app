import 'dart:async';
import 'dart:typed_data';

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/data/student_profile.dart';
import 'package:campus_app/features/leave/permission_form.dart';
import 'package:campus_app/features/leave/permission_page.dart';
import 'package:campus_app/features/leave/permission_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const student = StudentProfile(
  id: 'student',
  nim: '20240801001',
  name: 'Student fixture',
);
const advisor = StudentProfile(
  id: 'advisor',
  nim: '0221028503',
  name: 'PA fixture',
  role: UserRole.lecturer,
);
const instructor = StudentProfile(
  id: 'instructor',
  nim: '0314119001',
  name: 'Pengampu fixture',
  role: UserRole.lecturer,
);
const monitor = StudentProfile(
  id: 'monitor',
  nim: '112233',
  name: 'BAP fixture',
  role: UserRole.bap,
);

class PermissionFixture implements PermissionRepository {
  PermissionFixture(this.userId);
  @override
  String? userId;
  String status = 'pending_pa';
  int version = 2;
  bool failLoad = false, failCreate = false;
  bool read = false;
  Completer<PermissionJson>? pendingLoad;
  final calls = <PermissionJson>[];
  bool attachmentsSupported = false;
  List<PermissionJson> attachments = [];
  @override
  Future<PermissionJson> fileCommand(String action, PermissionJson data) async {
    calls.add({'action': action, ...data});
    attachments = [];
    version++;
    return {};
  }

  @override
  Future<void> upload(PermissionJson data, Uint8List bytes) async {
    calls.add({'action': 'upload', ...data});
  }

  @override
  Future<Uint8List> download(String id) async =>
      throw StateError('File unavailable');
  PermissionJson get choice => {
    'event_id': 'event-1',
    'offering_id': 'class-1',
    'code': 'CSF101',
    'name': 'Dasar Sistem Informasi',
    'class_code': 'DEMO-R',
    'meeting': 9,
    'starts_at': '2026-11-23T01:00:00Z',
    'ends_at': '2026-11-23T03:00:00Z',
    'instructor_mapped': true,
  };
  PermissionJson get snapshot => {
    'server_now': '2026-11-26T13:00:00Z',
    'attachments_supported': attachmentsSupported,
    'attachments': attachments,
    'choices': [choice],
    'requests': [
      {
        'id': 'request-1',
        'student_id': 'student',
        'advisor_id': 'advisor',
        'instructor_id': 'instructor',
        'status': status,
        'version': version,
        'reason': 'Alasan fixture',
        'submitted_at': '2026-11-26T12:00:00Z',
        'academic_context': {
          ...choice,
          'course_code': 'CSF101',
          'course_name': 'Dasar Sistem Informasi',
          'period_id': '2026-1',
          'student_name': 'Student fixture',
          'student_nim': '20240801001',
        },
      },
    ],
    'audit': [
      {
        'request_id': 'request-1',
        'occurred_at': '2026-11-26T12:00:00Z',
        'actor_name': 'Student fixture',
        'resulting_status': 'pending_pa',
        'reason': 'Alasan fixture',
      },
    ],
    'notifications': [
      {
        'id': 'notice-1',
        'request_id': 'request-1',
        'status': status,
        'created_at': '2026-11-26T12:00:00Z',
        'read_at': read ? '2026-11-26T13:00:00Z' : null,
      },
    ],
  };
  @override
  Future<PermissionJson> load() async {
    if (failLoad) throw StateError('Koneksi tidak tersedia');
    return pendingLoad == null ? snapshot : pendingLoad!.future;
  }

  @override
  Future<PermissionJson> command(String action, PermissionJson data) async {
    calls.add({'action': action, ...data});
    if (action == 'create' && failCreate) throw StateError('Respons terputus');
    if (action == 'decide_pa') {
      status = 'pending_instructor';
      version++;
    }
    if (action == 'decide_instructor') {
      status = 'approved';
      version++;
    }
    if (action == 'read_notification') read = true;
    return {'id': 'request-1', 'status': status, 'version': version};
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    '6.3 lampiran tertunda mengunci submit; pembatalan memakai versi',
    (tester) async {
      final repo = PermissionFixture('student')
        ..status = 'draft'
        ..attachmentsSupported = true
        ..attachments = [
          {
            'id': 'file-1',
            'request_id': 'request-1',
            'file_name': 'bukti.pdf',
            'state': 'pending',
          },
        ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: PermissionPage(repository: repo, user: student),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('CSF101 · Dasar Sistem Informasi'));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Ajukan ke PA'),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, find.text('Batalkan lampiran'));
      await tap(tester, find.widgetWithText(FilledButton, 'Batalkan lampiran'));
      expect(repo.calls.single, {
        'action': 'cancel',
        'request_id': 'request-1',
        'id': 'file-1',
        'version': 2,
      });
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Ajukan ke PA'),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('6.3 BAP hanya baca; download gagal tidak menampilkan isi', (
    tester,
  ) async {
    final repo = PermissionFixture('monitor')
      ..attachmentsSupported = true
      ..attachments = [
        {
          'id': 'file-1',
          'request_id': 'request-1',
          'file_name': 'bukti.pdf',
          'state': 'ready',
        },
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.data,
        home: PermissionPage(repository: repo, user: monitor),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('CSF101 · Dasar Sistem Informasi'));
    expect(find.text('Tambah lampiran'), findsNothing);
    expect(find.text('Batalkan lampiran'), findsNothing);
    await tap(tester, find.text('bukti.pdf · Siap'));
    expect(find.textContaining('Lampiran tidak tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final width in [320.0, 820.0, 1280.0]) {
    testWidgets('6.2 inbox, notifikasi detail dan layout $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = PermissionFixture('student');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: PermissionPage(repository: repo, user: student),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.textContaining('Belum dibaca · Buka detail'));
      expect(repo.calls.single['action'], 'read_notification');
      expect(find.text('Alasan: Alasan fixture'), findsOneWidget);
      expect(find.textContaining('Dibaca · Buka detail'), findsOneWidget);
      expect(find.text('Setujui'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('6.2 PA menyimpan alasan dan versi; BAP tidak memutuskan', (
    tester,
  ) async {
    final repo = PermissionFixture('advisor');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.data,
        home: PermissionPage(repository: repo, user: advisor),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('CSF101 · Dasar Sistem Informasi'));
    await tap(tester, find.text('Setujui'));
    await tap(tester, find.text('Simpan keputusan'));
    expect(find.text('Isi alasan minimal 3 karakter.'), findsOneWidget);
    expect(repo.calls, isEmpty);
    await tester.enterText(
      find.byKey(const ValueKey('permission-decision-reason')),
      'Bukti telah diperiksa',
    );
    await tap(tester, find.text('Simpan keputusan'));
    expect(repo.calls.single, {
      'action': 'decide_pa',
      'id': 'request-1',
      'version': 2,
      'decision': 'approve',
      'reason': 'Bukti telah diperiksa',
    });
    expect(find.text('Setujui'), findsNothing);
    repo.userId = 'monitor';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.data,
        home: PermissionPage(repository: repo, user: monitor),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('CSF101 · Dasar Sistem Informasi'));
    expect(find.text('Setujui'), findsNothing);
    expect(find.text('Tolak'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('6.2 pengampu menunggu PA; error tidak fallback ke simulasi', (
    tester,
  ) async {
    final repo = PermissionFixture('instructor');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.data,
        home: PermissionPage(repository: repo, user: instructor),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('CSF101 · Dasar Sistem Informasi'));
    expect(
      find.text('Keputusan pengampu tersedia setelah PA menyetujui.'),
      findsOneWidget,
    );
    expect(find.text('Setujui'), findsNothing);
    repo.status = 'pending_instructor';
    await tap(tester, find.text('Muat ulang'));
    expect(find.text('Setujui'), findsOneWidget);
    repo.failLoad = true;
    await tap(tester, find.text('Muat ulang'));
    expect(find.textContaining('Koneksi tidak tersedia'), findsOneWidget);
    expect(find.text('CSF101 · Dasar Sistem Informasi'), findsNothing);
  });

  testWidgets('6.2 pergantian sesi menolak respons yang terlambat', (
    tester,
  ) async {
    final repo = PermissionFixture('student')
      ..pendingLoad = Completer<PermissionJson>();
    await tester.pumpWidget(
      MaterialApp(
        home: PermissionPage(repository: repo, user: student),
      ),
    );
    await tester.pump();
    repo.userId = 'other';
    repo.pendingLoad!.complete(repo.snapshot);
    await tester.pumpAndSettle();
    expect(find.textContaining('Sesi berubah'), findsOneWidget);
    expect(find.text('CSF101 · Dasar Sistem Informasi'), findsNothing);
  });

  testWidgets('6.2 retry draf mempertahankan payload dan request key', (
    tester,
  ) async {
    final repo = PermissionFixture('student')..failCreate = true;
    await tester.pumpWidget(
      MaterialApp(
        home: PermissionForm(
          repository: repo,
          owner: 'student',
          choices: [repo.choice],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('permission-course')));
    await tap(
      tester,
      find.textContaining('CSF101 · Dasar Sistem Informasi').last,
    );
    await tap(tester, find.byType(DropdownButtonFormField<String>).last);
    await tap(tester, find.textContaining('Pertemuan 9').last);
    await tester.enterText(
      find.byKey(const ValueKey('permission-reason')),
      'Sakit, perlu istirahat',
    );
    await tap(tester, find.text('Simpan draf'));
    await tap(tester, find.text('Ulangi penyimpanan'));
    expect(repo.calls.length, 2);
    expect(repo.calls[0], repo.calls[1]);
    expect(repo.calls.first['event_id'], 'event-1');
    expect(
      repo.calls.first['request_key'],
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-8[0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
