import 'dart:async';
import 'dart:convert';

import 'package:campus_app/data/student_profile.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:campus_app/features/dashboard/dashboard_page.dart';
import 'package:campus_app/features/dashboard/payment_countdown.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show fixture, FixtureAcademicRepository;

Json countdownFixture() {
  final data = jsonDecode(jsonEncode(fixture())) as Json;
  data['server_now'] = '2026-11-23T02:00:00Z';
  data['registration']['clock_mode'] = 'server';
  data['invoices'] = [
    {
      'id': 'bill',
      'principal': 300,
      'paid': 100,
      'cancelled': false,
      'installments': [
        {'ordinal': 1, 'paid': true, 'due_at': '2026-11-01T00:00:00Z'},
        {'ordinal': 3, 'paid': false, 'due_at': '2026-12-23T02:00:00Z'},
        {'ordinal': 2, 'paid': false, 'due_at': '2026-11-24T03:02:03Z'},
      ],
    },
    {
      'id': 'cancelled',
      'principal': 100,
      'paid': 0,
      'cancelled': true,
      'installments': [
        {'ordinal': 1, 'paid': false, 'due_at': '2026-10-01T00:00:00Z'},
      ],
    },
  ];
  return data;
}

PaymentCountdownData resolve(Json data, [Duration elapsed = Duration.zero]) =>
    PaymentCountdownData.fromSnapshot(AcademicSnapshot(data), elapsed);

class TestStopwatch extends Stopwatch {
  Duration value = Duration.zero;
  @override
  Duration get elapsed => value;
  @override
  void reset() => value = Duration.zero;
}

class DelayedCountdownRepository extends FixtureAcademicRepository {
  Completer<AcademicSnapshot>? pending;
  @override
  Future<AcademicSnapshot> snapshot([String? period]) {
    final delayed = pending;
    if (delayed == null) return super.snapshot(period);
    pending = null;
    reads++;
    return delayed.future;
  }
}

void main() {
  testWidgets(
    'Slow refresh does not overlap; resume rejects pre-background response',
    (tester) async {
      final repo = DelayedCountdownRepository()..value = countdownFixture();
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardPage(
            student: const StudentProfile(nim: 'fixture'),
            onLogout: () {},
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final delayed = Completer<AcademicSnapshot>();
      repo.pending = delayed;
      await tester.pump(const Duration(minutes: 1));
      expect(repo.reads, 2);
      await tester.pump(const Duration(minutes: 1));
      expect(repo.reads, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      repo.value = countdownFixture();
      repo.value['invoices'][0]['paid'] = 300;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(repo.reads, 3);
      expect(find.text('Pembayaran lunas'), findsOneWidget);
      delayed.complete(AcademicSnapshot(countdownFixture()));
      await tester.pumpAndSettle();
      expect(find.text('Pembayaran lunas'), findsOneWidget);
      expect(repo.actions, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Countdown wraps at phone width with large text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: PaymentCountdown(
                snapshot: AcademicSnapshot(countdownFixture()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('24/11/2026 10:02 WIB'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('Nearest unpaid installment ignores paid and cancelled obligations', () {
    final data = resolve(countdownFixture());
    expect(data.due, DateTime.parse('2026-11-24T03:02:03Z'));
    expect(data.durationLabel, '1 hari 1 jam 2 menit 3 detik');
  });

  test('First-payment deadline works before an invoice is created', () {
    final data = countdownFixture()..['invoices'] = [];
    data['registration'].addAll({
      'status': 'inactive',
      'initial_paid_at': null,
      'first_due': '2026-11-23T09:01:00+07:00',
    });
    expect(resolve(data).remaining, const Duration(minutes: 1));
    data['registration']['status'] = 'leave_approved';
    expect(resolve(data).status, 'Tidak ada kewajiban pembayaran aktif');
  });

  test('Paid invoice does not show a stale first-payment warning', () {
    final data = countdownFixture();
    data['invoices'][0]['paid'] = 300;
    data['registration'].addAll({
      'status': 'inactive',
      'initial_paid_at': null,
      'first_due': '2026-11-01T00:00:00Z',
    });
    expect(resolve(data).status, 'Pembayaran lunas');
    expect(resolve(data).due, isNull);
  });

  test('Empty or cancelled invoices have no active obligation', () {
    final data = countdownFixture();
    data['invoices'].removeAt(0);
    expect(resolve(data).status, 'Tidak ada kewajiban pembayaran aktif');
    data['invoices'] = [];
    expect(resolve(data).due, isNull);
  });

  test('Missing backend deadline is not replaced by an invented date', () {
    final data = countdownFixture();
    data['invoices'][0]['installments'] = [];
    expect(resolve(data).status, 'Tenggat pembayaran belum tersedia');
    expect(resolve(data).remaining, isNull);
  });

  test('Deadline boundary clamps to zero and never displays early zero', () {
    final data = countdownFixture();
    data['server_now'] = '2026-11-24T03:02:02.500Z';
    expect(resolve(data).durationLabel, '0 hari 0 jam 0 menit 1 detik');
    for (final elapsed in [
      const Duration(milliseconds: 500),
      const Duration(days: 1),
    ]) {
      expect(resolve(data, elapsed).status, 'Tenggat telah lewat');
      expect(resolve(data, elapsed).remaining, Duration.zero);
    }
  });

  test('Server instant and WIB formatting ignore device calendar time', () {
    final data = countdownFixture();
    data['server_now'] = '2026-11-23T09:00:00+07:00';
    final result = resolve(data, const Duration(seconds: 3));
    expect(result.durationLabel, '1 hari 1 jam 2 menit 0 detik');
    expect(academicTime(result.due), '24/11/2026 10:02 WIB');
  });

  test('Isolated simulated clock stays frozen; live clock advances', () {
    final data = countdownFixture();
    data['registration'].addAll({
      'clock_mode': 'fixture',
      'demo_now': data['server_now'],
    });
    expect(
      resolve(data, const Duration(days: 3)).remaining,
      resolve(data).remaining,
    );
    data['registration']['clock_mode'] = 'server';
    expect(
      resolve(data, const Duration(days: 3)).status,
      'Tenggat telah lewat',
    );
  });

  test('Countdown does not mutate payment, registration or KRS data', () {
    final data = countdownFixture();
    final before = jsonEncode(data);
    resolve(data, const Duration(days: 500));
    expect(jsonEncode(data), before);
  });

  testWidgets('Local ticker refreshes text, waits on resume and reanchors', (
    tester,
  ) async {
    final clock = TestStopwatch();
    final data = countdownFixture();
    var snapshot = AcademicSnapshot(data);
    Widget app() => MaterialApp(
      home: Scaffold(
        body: PaymentCountdown(
          snapshot: snapshot,
          stopwatchFactory: () => clock,
        ),
      ),
    );
    await tester.pumpWidget(app());
    expect(find.text('1 hari 1 jam 2 menit 3 detik'), findsOneWidget);
    clock.value = const Duration(seconds: 3);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1 hari 1 jam 2 menit 0 detik'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Menyinkronkan waktu server…'), findsOneWidget);
    snapshot = AcademicSnapshot(
      countdownFixture()..['server_now'] = '2026-11-24T03:02:03Z',
    );
    await tester.pumpWidget(app());
    expect(find.text('Tenggat telah lewat'), findsOneWidget);
    expect(find.text('Menyinkronkan waktu server…'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Dashboard ticks without extra reads; refreshes on minute and resume',
    (tester) async {
      final repo = FixtureAcademicRepository()..value = countdownFixture();
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardPage(
            student: const StudentProfile(nim: 'fixture'),
            onLogout: () {},
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.reads, 1);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(repo.reads, 1);
      await tester.pump(const Duration(seconds: 55));
      await tester.pumpAndSettle();
      expect(repo.reads, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 2));
      expect(repo.reads, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(repo.reads, 3);
      expect(repo.actions, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
