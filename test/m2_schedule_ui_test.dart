import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:campus_app/features/academic/academic_schedule.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show fixture, FixtureAcademicRepository;
import 'm2_payment_krs_ui_test.dart' show press;

Json scheduleFixture() {
  final value = fixture();
  final prototype = Map<String, dynamic>.from(value['events'][0]);
  value['server_now'] = '2026-11-23T01:30:00Z';
  value['events'] = [
    for (var n = 0; n < 14; n++)
      {
        ...prototype,
        'id': 'class-${n + 1}',
        'offering_id': 'class-1',
        'meeting': n + 1,
        'starts_at': DateTime.utc(
          2026,
          9,
          28,
          1,
        ).add(Duration(days: n * 7)).toIso8601String(),
        'ends_at': DateTime.utc(
          2026,
          9,
          28,
          3,
        ).add(Duration(days: n * 7)).toIso8601String(),
        if (n == 7) ...{
          'realization': 'Materi tercatat pada fixture',
          'realized_at': '2026-11-16T03:05:00Z',
        },
        if (n == 10) ...{
          'cancelled': true,
          'change_reason': 'Perubahan fixture',
        },
      },
    {
      ...prototype,
      'id': 'overlap',
      'course_code': 'CSF102',
      'title': 'Algoritma dan Pemrograman',
      'offering_id': 'class-2',
      'starts_at': '2026-11-23T02:00:00Z',
      'ends_at': '2026-11-23T03:00:00Z',
    },
    {
      ...prototype,
      'id': 'uts',
      'kind': 'uts',
      'meeting': null,
      'starts_at': '2026-11-18T01:00:00Z',
      'ends_at': '2026-11-18T03:00:00Z',
    },
    {
      ...prototype,
      'id': 'uas',
      'kind': 'uas',
      'meeting': null,
      'starts_at': '2027-01-09T01:00:00Z',
      'ends_at': '2027-01-09T03:00:00Z',
    },
  ];
  return value;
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
    'WIB week boundary and meeting status use server instant, not attendance',
    () {
      expect(
        scheduleWeek(DateTime.parse('2026-11-22T17:00:00Z')),
        DateTime.utc(2026, 11, 23),
      );
      expect(
        scheduleWeek(DateTime.parse('2026-11-22T16:59:59Z')),
        DateTime.utc(2026, 11, 16),
      );
      final event = rows(scheduleFixture()['events']).first;
      expect(
        scheduleStatus(
          event,
          DateTime.parse(event['starts_at'])
              .subtract(const Duration(seconds: 1)),
        ),
        'Terjadwal',
      );
      expect(
        scheduleStatus(event, DateTime.parse(event['starts_at'])),
        startsWith('Sedang berlangsung'),
      );
      final end = DateTime.parse(event['ends_at']);
      expect(scheduleStatus(event, end), 'Lewat · realisasi belum tercatat');
      event.addAll({
        'realization': 'Tercatat',
        'realized_at': end.add(const Duration(minutes: 1)).toIso8601String(),
      });
      expect(recordedRealization(event, end), isFalse);
      expect(
        scheduleStatus(event, end.add(const Duration(minutes: 1))),
        'Realisasi tercatat',
      );
      event['cancelled'] = true;
      expect(
        scheduleStatus(event, end.add(const Duration(days: 1))),
        'Dibatalkan',
      );
    },
  );

  test('Grid clips midnight, excludes exams, handles overlap without modifying events', () {
    final events = rows(scheduleFixture()['events']);
    events.add({
      ...events.first,
      'id': 'midnight',
      'starts_at': '2026-11-22T16:30:00Z',
      'ends_at': '2026-11-22T17:30:00Z',
    });
    final before = jsonEncode(events);
    final blocks = scheduleBlocks(events, DateTime.utc(2026, 11, 23));
    final midnight = blocks.singleWhere((b) => b.event['id'] == 'midnight');
    expect((midnight.day, midnight.start, midnight.end), (0, 0, 30));
    final previous = scheduleBlocks(
      events,
      DateTime.utc(2026, 11, 16),
    ).singleWhere((b) => b.event['id'] == 'midnight');
    expect((previous.day, previous.start, previous.end), (6, 1410, 1440));
    expect(
      blocks.singleWhere((b) => b.event['id'] == 'class-9').lane,
      isNot(blocks.singleWhere((b) => b.event['id'] == 'overlap').lane),
    );
    expect(blocks.any((b) => b.event['kind'] != 'class'), isFalse);
    expect(jsonEncode(events), before);
  });

  for (final config in [(320.0, 1.0), (390.0, 2.0), (1100.0, 1.0)]) {
    for (final view in ['Mingguan', 'Harian', 'UTS/UAS']) {
      testWidgets('$view layout ${config.$1} text ${config.$2}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(config.$1, 1100);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final value = scheduleFixture();
        final before = jsonEncode(value);
        final exports = <Json>[];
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
              child: Scaffold(
                appBar: AppBar(title: const Text('Jadwal Kuliah')),
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: AcademicScheduleView(
                    snapshot: AcademicSnapshot(value),
                    view: view,
                    onExport: exports.add,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (view == 'Mingguan') {
          expect(find.byKey(const ValueKey('weekly-grid')), findsOneWidget);
          expect(find.text('23/11/2026 – 29/11/2026 · WIB'), findsOneWidget);
          final a = tester.widget<Positioned>(
            find.byKey(const ValueKey('block-class-9-0')),
          );
          final b = tester.widget<Positioned>(
            find.byKey(const ValueKey('block-overlap-0')),
          );
          expect(b.left, greaterThan(a.left!));
          expect(b.top, greaterThan(a.top!));
          await tester.tap(find.byKey(const ValueKey('block-class-9-0')));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            find.textContaining('Sedang berlangsung').last,
            findsOneWidget,
          );
          await tester.tap(find.text('Tutup'));
          await tester.pumpAndSettle();
        } else if (view == 'Harian') {
          expect(find.byType(ExpansionTile), findsNWidgets(2));
          await tester.ensureVisible(find.byType(ExpansionTile).first);
          await tester.tap(find.text('CSF101 · Dasar Sistem Informasi').first);
          await tester.pumpAndSettle();
          expect(find.text('Pertemuan 1'), findsOneWidget);
          expect(find.text('Pertemuan 14'), findsOneWidget);
          expect(
            find.text(
              '14 sesi pada pilihan ini · 1 realisasi tercatat',
              findRichText: true,
            ),
            findsNothing,
          );
          expect(
            find.textContaining(
              '14 sesi pada pilihan ini · 1 realisasi tercatat',
            ),
            findsOneWidget,
          );
          expect(
            find.text('Realisasi: Materi tercatat pada fixture'),
            findsOneWidget,
          );
          expect(find.text('Lewat · realisasi belum tercatat'), findsWidgets);
        } else {
          expect(
            find.text('UTS · CSF101 · Dasar Sistem Informasi'),
            findsOneWidget,
          );
          await tester.tap(find.widgetWithText(ChoiceChip, 'UAS'));
          await tester.pumpAndSettle();
          expect(
            find.text('UAS · CSF101 · Dasar Sistem Informasi'),
            findsOneWidget,
          );
          expect(
            find.text('UTS · CSF101 · Dasar Sistem Informasi'),
            findsNothing,
          );
          expect(find.byType(ExpansionTile), findsNothing);
        }
        expect(tester.takeException(), isNull);
        expect(jsonEncode(value), before);
        expect(exports, isEmpty);
        await tester.runAsync(() async {
          final picture =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await picture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File(
            'build/m2-ui-schedule/${view.replaceAll('/', '-')}-${config.$1.toInt()}.png',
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
    'Daily date filters, week browsing and separate exams make no writes',
    (tester) async {
      final repo = FixtureAcademicRepository()..value = scheduleFixture();
      final before = jsonEncode(repo.value);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: AcademicPage(repository: repo, initialTab: 'Jadwal Kuliah'),
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, find.widgetWithText(ChoiceChip, 'Hari ini'));
      expect(find.textContaining('1 sesi pada pilihan ini'), findsNWidgets(2));
      await press(tester, find.text('Pilih tanggal'));
      expect(
        tester
            .widget<DatePickerDialog>(find.byType(DatePickerDialog))
            .initialDate,
        DateTime(2026, 11, 23),
      );
      await tester.tap(find.text('24'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Tanggal 24/11/2026 · WIB'), findsOneWidget);
      expect(
        find.text('Tidak ada pertemuan pada pilihan ini.'),
        findsOneWidget,
      );
      await press(tester, find.widgetWithText(ChoiceChip, 'Hari ini'));
      await press(tester, find.widgetWithText(ChoiceChip, 'Mingguan'));
      await press(tester, find.text('Pekan berikutnya'));
      expect(find.text('30/11/2026 – 6/12/2026 · WIB'), findsOneWidget);
      await press(tester, find.widgetWithText(ChoiceChip, 'Harian'));
      expect(find.text('Tanggal 23/11/2026 · WIB'), findsOneWidget);
      await press(tester, find.widgetWithText(ChoiceChip, 'Mingguan'));
      expect(find.text('30/11/2026 – 6/12/2026 · WIB'), findsOneWidget);
      await press(tester, find.text('Pekan ini'));
      expect(find.text('23/11/2026 – 29/11/2026 · WIB'), findsOneWidget);
      await press(tester, find.widgetWithText(ChoiceChip, 'UTS/UAS'));
      expect(find.text('Jadwal ujian'), findsOneWidget);
      expect(repo.actions, isEmpty);
      expect(repo.reads, 1);
      expect(jsonEncode(repo.value), before);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Empty schedules never synthesize meetings or exams', (
    tester,
  ) async {
    final snapshot = AcademicSnapshot(scheduleFixture()..['events'] = <Json>[]);
    for (final view in ['Mingguan', 'Harian', 'UTS/UAS']) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicScheduleView(
                snapshot: snapshot,
                view: view,
                onExport: (_) => fail('Unexpected export'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsNothing);
      expect(find.byKey(const ValueKey('weekly-grid')), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
}
