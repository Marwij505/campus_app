import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_notification.dart';
import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show FixtureAcademicRepository;
import 'm2_notification_test.dart' show notice, notificationFixture;
import 'm2_payment_krs_ui_test.dart' show reveal, press;

class InformationRepository extends FixtureAcademicRepository {
  final writes = <Json>[];
  InformationRepository() {
    value = notificationFixture();
    value['courses'].addAll([
      {
        'code': 'MKU101',
        'name': 'Pendidikan Agama Islam',
        'credits': 2,
        'semester': 1,
        'required': true,
        'alternative_group': 'agama',
      },
      {
        'code': 'MKU102',
        'name': 'Pendidikan Agama Kristen',
        'credits': 2,
        'semester': 1,
        'required': true,
        'alternative_group': 'agama',
      },
      {
        'code': 'MKU112',
        'name': 'English Composition 1',
        'credits': 3,
        'semester': 1,
        'required': false,
      },
    ]);
  }
  @override
  Future<Json> command(String action, String period, Json params) async {
    writes.add({'action': action, 'period': period, ...params});
    return {'ok': true};
  }
}

void main() {
  setUpAll(() async {
    for (final family in ['SpaceMono', 'PressStart2P']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  test(
    'Notification presentation follows obligation, independently of read state',
    () {
      final data = notificationFixture();
      AcademicNotificationDetail current() => notificationDetail(
        AcademicSnapshot(data),
        data['notifications'][0],
        academicStatus,
      );
      expect(current().presentation, NotificationPresentation.complete);
      data['invoices'][0]['paid'] = 0;
      data['invoices'][0]['installments'][0]['paid'] = false;
      expect(current().presentation, NotificationPresentation.active);
      data['notifications'][0]['read_at'] = '2026-11-15T06:00:00Z';
      expect(current().presentation, NotificationPresentation.active);
      data['invoices'][0]['cancelled'] = true;
      expect(current().presentation, NotificationPresentation.complete);
      data['notifications'] = [notice('informasi-lain', category: 'general')];
      expect(current().presentation, NotificationPresentation.information);
      data['notifications'][0]['period_id'] = 'other-period';
      expect(current().presentation, NotificationPresentation.information);
    },
  );

  for (final config in [(320.0, 1.0), (390.0, 2.0), (1100.0, 1.0)]) {
    for (final tab in ['Registrasi', 'Kurikulum', 'Notifikasi']) {
      testWidgets('$tab information layout ${config.$1} scale ${config.$2}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(config.$1, 1100);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final repo = InformationRepository();
        final before = jsonEncode(repo.value);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.data,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: boundary,
              child: AcademicPage(repository: repo, initialTab: tab),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (tab == 'Registrasi') {
          await reveal(tester, find.text('Tahapan registrasi'));
          expect(find.text('Pembayaran terverifikasi'), findsOneWidget);
          await reveal(tester, find.text('Pilih Reguler'));
          expect(
            tester
                .widget<OutlinedButton>(
                  find.widgetWithText(OutlinedButton, 'Pilih Reguler'),
                )
                .onPressed,
            isNull,
          );
          expect(
            tester
                .widget<OutlinedButton>(
                  find.widgetWithText(OutlinedButton, 'Ajukan Cuti'),
                )
                .onPressed,
            isNull,
          );
        } else if (tab == 'Kurikulum') {
          await reveal(tester, find.text('10 SKS'));
          expect(find.text('10 SKS'), findsOneWidget);
          expect(
            find.textContaining('bukan jumlah SKS yang diambil'),
            findsOneWidget,
          );
          await reveal(tester, find.text('MKU102 · Pendidikan Agama Kristen'));
          expect(find.text('Alternatif agama · pilih satu'), findsNWidgets(2));
          expect(find.text('Pilihan'), findsOneWidget);
          expect(find.text('Semester 2'), findsNothing);
        } else {
          await reveal(tester, find.text('Peristiwa uji'));
          expect(find.text('Selesai'), findsOneWidget);
          expect(
            find.textContaining('Status terkini: Tagihan lunas'),
            findsOneWidget,
          );
          expect(find.widgetWithText(Chip, 'Belum dibaca'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        expect(repo.writes, isEmpty);
        expect(jsonEncode(repo.value), before);
        await tester.runAsync(() async {
          final picture =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await picture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File(
            'build/m2-ui-information/$tab-${config.$1.toInt()}.png',
          );
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          picture.dispose();
        });
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets(
    'Registration keeps existing track payloads and leave eligibility gates',
    (tester) async {
      final repo = InformationRepository();
      repo.value['server_now'] = '2026-09-03T09:00:00+07:00';
      repo.value['registration'].addAll({
        'status': 'inactive',
        'initial_paid_at': null,
        'leave_eligible': true,
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: AcademicPage(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      for (final entry in [
        ('Pilih Reguler', 'regular'),
        ('Pilih Karyawan', 'employee'),
      ]) {
        await press(tester, find.text(entry.$1));
        expect(repo.writes.last, {
          'action': 'register',
          'period': '2026-1',
          'track': entry.$2,
        });
      }
      await reveal(tester, find.text('Ajukan Cuti'));
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Ajukan Cuti'),
            )
            .onPressed,
        isNotNull,
      );
      repo.value['registration']['status'] = 'leave_pending';
      await press(tester, find.byTooltip('Cek status / muat ulang'));
      await reveal(tester, find.text('Ajukan Cuti'));
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Ajukan Cuti'),
            )
            .onPressed,
        isNull,
      );
      expect(repo.writes.length, 2);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
