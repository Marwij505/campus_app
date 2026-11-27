import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_calendar.dart';
import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:campus_app/features/academic/academic_schedule.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

import 'm2_academic_test.dart' show FixtureAcademicRepository;
import 'm2_payment_krs_ui_test.dart' show press;
import 'm2_schedule_ui_test.dart' show scheduleFixture;

class PendingExportRepository extends FixtureAcademicRepository {
  Completer<AcademicSnapshot>? pending;
  @override
  Future<AcademicSnapshot> snapshot([String? period]) {
    if (pending == null) return super.snapshot(period);
    reads++;
    return pending!.future;
  }
}

Future<void> chooseDate(WidgetTester tester, DateTime date) => press(
  tester,
  find.byKey(ValueKey('calendar-day-${date.toIso8601String()}')),
);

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
    'Monthly entries preserve source events and use backend academic dates',
    () {
      final data = scheduleFixture();
      final before = jsonEncode(data);
      final entries = academicCalendarItems(AcademicSnapshot(data));
      expect(entries.where((e) => e['kind'] == 'class').length, 15);
      expect(entries.where((e) => e['kind'] == 'academic').length, 6);
      expect(
        entries.singleWhere((e) => e['title'] == 'KRS ditutup')['starts_at'],
        data['period']['krs_closes'],
      );
      final night = {
        ...entries.first,
        'starts_at': '2026-11-22T16:00:00Z',
        'ends_at': '2026-11-22T18:00:00Z',
      };
      expect(calendarItemOnDate(night, DateTime.utc(2026, 11, 22)), isTrue);
      expect(calendarItemOnDate(night, DateTime.utc(2026, 11, 23)), isTrue);
      night['ends_at'] = '2026-11-22T17:00:00Z';
      expect(calendarItemOnDate(night, DateTime.utc(2026, 11, 23)), isFalse);
      expect(jsonEncode(data), before);
      data['period'] = <String, dynamic>{};
      expect(
        academicCalendarItems(AcademicSnapshot(data))
            .where((e) => e['kind'] == 'academic'),
        isEmpty,
      );
    },
  );

  test('ICS description is allowlisted, folded, WIB-correct and contains no automatic alarm', () {
    final row = rows(scheduleFixture()['events']).first;
    row.addAll({
      'plan': 'https://private.example/secret',
      'room': 'private-room-token',
      'amount': 17500000,
      'account': 'secret-bank',
      'lecturer': 'private-person',
    });
    final event = AcademicCalendarEvent.meeting(row);
    final ics = event.ics(DateTime.utc(2026, 11, 23));
    final unfolded = ics.replaceAll('\r\n ', '');
    expect(
      unfolded,
      contains(r'DESCRIPTION:Pertemuan 1.\n28/09/2026 08:00 WIB'),
    );
    expect(unfolded, contains('DTSTART:20260928T010000Z'));
    expect(unfolded, contains('DTEND:20260928T030000Z'));
    expect(unfolded, contains('Asia/Jakarta'));
    for (final secret in [
      'private.example',
      'private-room-token',
      '17500000',
      'secret-bank',
      'private-person',
      'VALARM',
    ]) {
      expect(unfolded, isNot(contains(secret)));
    }
    for (final line in ics.split('\r\n')) {
      expect(utf8.encode(line).length, lessThanOrEqualTo(75));
    }
    final allDay = AcademicCalendarEvent(
      id: 'day',
      title: 'Tanggal akademik',
      start: DateTime.utc(2028, 2, 29),
      end: DateTime.utc(2028, 3),
      allDay: true,
    );
    expect(
      allDay.timing,
      contains('Sepanjang hari: 29/2/2028 sampai sebelum 1/3/2028'),
    );
    expect(
      allDay.ics(DateTime.utc(2028)),
      contains('DTEND;VALUE=DATE:20280301'),
    );
  });

  for (final config in [(320.0, 1.0), (390.0, 2.0), (1100.0, 1.0)]) {
    testWidgets(
      'Monthly grid ${config.$1} text ${config.$2}, selection and export',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(config.$1, 1200);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final data = scheduleFixture();
        final before = jsonEncode(data);
        final exported = <Json>[];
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
                    snapshot: AcademicSnapshot(data),
                    view: 'Kalender',
                    onExport: exported.add,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('monthly-grid')), findsOneWidget);
        expect(find.byKey(const ValueKey('weekly-grid')), findsNothing);
        expect(find.byType(ExpansionTile), findsNothing);
        expect(find.text('November 2026 · WIB'), findsOneWidget);
        expect(find.text('Kegiatan 23/11/2026'), findsOneWidget);
        expect(find.text('Perubahan jadwal'), findsOneWidget);
        await chooseDate(tester, DateTime.utc(2026, 11, 18));
        expect(
          find.text('UTS · CSF101 · Dasar Sistem Informasi'),
          findsOneWidget,
        );
        await chooseDate(tester, DateTime.utc(2026, 11, 30));
        await press(tester, find.text('Tambah ke Kalender'));
        expect(exported.single['id'], 'class-10');
        await chooseDate(tester, DateTime.utc(2026, 11, 24));
        expect(
          find.text('Tidak ada kegiatan pada tanggal ini.'),
          findsOneWidget,
        );
        await press(tester, find.text('Hari ini'));
        expect(find.text('Kegiatan 23/11/2026'), findsOneWidget);
        expect(jsonEncode(data), before);
        final active = find.byKey(
          ValueKey(
            'calendar-day-${DateTime.utc(2026, 11, 23).toIso8601String()}',
          ),
        );
        expect(
          tester.getCenter(active).dx,
          inInclusiveRange(16, config.$1 - 16),
        );
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/m2-ui-month/month-${config.$1.toInt()}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'Month navigation handles leap years, academic markers and cancelled events',
    (tester) async {
      final data = scheduleFixture()..['server_now'] = '2028-02-28T17:30:00Z';
      data['period']['starts_at'] = '2028-03-01T00:00:00+07:00';
      data['events'] = [
        {
          ...rows(data['events']).first,
          'cancelled': true,
          'starts_at': '2028-02-29T01:00:00Z',
          'ends_at': '2028-02-29T03:00:00Z',
        },
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AcademicScheduleView(
                snapshot: AcademicSnapshot(data),
                view: 'Kalender',
                onExport: (_) => fail('Cancelled export'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Februari 2028 · WIB'), findsOneWidget);
      expect(find.text('Kegiatan 29/2/2028'), findsOneWidget);
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('Tambah ke Kalender'), findsNothing);
      await press(tester, find.text('Bulan berikutnya'));
      expect(find.text('Maret 2028 · WIB'), findsOneWidget);
      expect(find.text('Awal semester'), findsOneWidget);
      await press(tester, find.text('Bulan sebelumnya'));
      expect(find.text('Kegiatan 1/2/2028'), findsOneWidget);
      await press(tester, find.text('Hari ini'));
      expect(find.text('Kegiatan 29/2/2028'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final failure in ['no-handler', 'permission', 'missing-plugin']) {
    testWidgets('Android $failure falls back to sharing a valid ICS', (
      tester,
    ) async {
      const calendar = MethodChannel('campus_app/calendar');
      final shared = <ShareParams>[];
      var validations = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(calendar, (
        _,
      ) async {
        if (failure == 'permission') throw PlatformException(code: 'DENIED');
        if (failure == 'missing-plugin') throw MissingPluginException();
        return false;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          calendar,
          null,
        ),
      );
      final event = AcademicCalendarEvent.meeting(
        rows(scheduleFixture()['events'])[9],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => addAcademicCalendar(
                context,
                event,
                validate: () async {
                  validations++;
                },
                // Test the fallback payload independently of the host OS share plugin.
                shareFile: (params) async {
                  shared.add(params);
                  return const ShareResult('', ShareResultStatus.dismissed);
                },
              ),
              child: const Text('Exporter'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Exporter'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('File .ics tidak memasang alarm otomatis'),
        findsOneWidget,
      );
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(validations, 1);
      expect(shared.single.fileNameOverrides, ['jadwal-siakad.ics']);
      final file = shared.single.files!.single;
      final contents = await tester.runAsync(file.readAsString);
      expect(contents, contains('BEGIN:VCALENDAR'));
      expect(contents, contains('UID:class-10@campus-app.demo'));
      expect(contents, isNot(contains('VALARM')));
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'Rapid repeated export opens one dialog and cancel releases guard',
    (tester) async {
      final repo = PendingExportRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: AcademicPage(repository: repo, initialTab: 'Jadwal Kuliah'),
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, find.widgetWithText(ChoiceChip, 'Kalender'));
      await chooseDate(tester, DateTime.utc(2026, 11, 16));
      repo.pending = Completer<AcademicSnapshot>();
      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Tambah ke Kalender'),
      );
      button.onPressed!();
      button.onPressed!();
      expect(repo.reads, 2);
      repo.pending!.complete(AcademicSnapshot(repo.value));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      button.onPressed!();
      await tester.pumpAndSettle();
      expect(repo.reads, 3);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(repo.actions, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final change in ['time', 'cancelled', 'access']) {
    testWidgets(
      'Export rechecks $change after confirmation before device access',
      (tester) async {
        final repo = FixtureAcademicRepository();
        var calls = 0;
        const channel = MethodChannel('campus_app/calendar');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (_) async {
            calls++;
            return true;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.data,
            home: AcademicPage(repository: repo, initialTab: 'Jadwal Kuliah'),
          ),
        );
        await tester.pumpAndSettle();
        await press(tester, find.widgetWithText(ChoiceChip, 'Kalender'));
        await chooseDate(tester, DateTime.utc(2026, 11, 16));
        await press(tester, find.text('Tambah ke Kalender'));
        expect(find.byType(AlertDialog), findsOneWidget);
        if (change == 'access') {
          repo.fail = true;
        } else if (change == 'cancelled') {
          repo.value['events'][0]['cancelled'] = true;
        } else {
          repo.value['events'][0]['starts_at'] = '2026-11-16T09:00:00+07:00';
        }
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(calls, 0);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(repo.actions, isEmpty);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
