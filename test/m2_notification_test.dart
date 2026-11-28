import 'dart:convert';

import 'package:campus_app/features/academic/academic_notification.dart';
import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show fixture;

Json notice(
  String key, {
  String id = 'notice-1',
  String period = '2026-1',
  String category = 'payment',
}) => {
  'id': id,
  'period_id': period,
  'event_key': key,
  'category': category,
  'title': 'Peristiwa uji',
  'body': 'Kondisi saat peristiwa terjadi',
  'created_at': '2026-11-15T05:00:00Z',
  'read_at': null,
  'target': 'Pembayaran',
};

Json notificationFixture() {
  final s = jsonDecode(jsonEncode(fixture())) as Json;
  s['invoices'] = [
    {
      'id': 'invoice-1',
      'principal': 100,
      'paid': 100,
      'cancelled': false,
      'plan': 1,
      'installments': [
        {
          'id': 'bill-1',
          'ordinal': 1,
          'amount': 100,
          'paid': true,
          'due_at': '2026-11-14T00:00:00+07:00',
        },
      ],
    },
    {
      'id': 'invoice-2',
      'principal': 200,
      'paid': 0,
      'cancelled': true,
      'plan': 1,
      'installments': [
        {
          'id': 'bill-2',
          'ordinal': 1,
          'amount': 200,
          'paid': false,
          'due_at': '2026-11-14T00:00:00+07:00',
        },
      ],
    },
  ];
  s['payments'] = [
    {
      'id': 'payment-1',
      'installment_id': 'bill-1',
      'channel': 'bca',
      'status': 'paid',
      'amount': 100,
    },
  ];
  s['notifications'] = [notice('overdue:bill-1')];
  return s;
}

AcademicNotificationDetail resolve(Json s, Json n) {
  s['notifications'] = [n];
  return notificationDetail(AcademicSnapshot(s), n, academicStatus);
}

class NotificationRepository extends AcademicRepository {
  NotificationRepository(this.store);
  final Json store;
  final writes = <Json>[];
  bool denyRead = false, denySnapshot = false;
  final requestedPeriods = <String?>[];
  @override
  Future<AcademicSnapshot> snapshot([String? period]) async {
    requestedPeriods.add(period);
    if (denySnapshot) {
      throw const AcademicException(
        'Sesi berakhir atau akses tidak diizinkan.',
      );
    }
    final s = jsonDecode(jsonEncode(store)) as Json;
    if (period == '2025-2') {
      s['period'] = {...s['period'], 'id': '2025-2', 'label': 'Periode lampau'};
    }
    return AcademicSnapshot(s);
  }

  @override
  Future<Json> command(String action, String period, Json data) async {
    if (denyRead) throw const AcademicException('Status baca gagal disimpan');
    writes.add({'action': action, 'period': period, ...data});
    final n = (store['notifications'] as List).cast<Json>().singleWhere(
      (n) => n['id'] == data['id'] && n['period_id'] == period,
    );
    n['read_at'] ??= '2026-11-15T05:01:00Z';
    return {'ok': true};
  }

  @override
  Future<Json> review(String studentId, String period) async => {};
}

Future<void> openNotifications(
  WidgetTester tester,
  NotificationRepository repo, {
  String initialTab = 'Notifikasi',
  Size surface = const Size(1100, 1600),
}) async {
  await tester.binding.setSurfaceSize(surface);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: AcademicPage(repository: repo, initialTab: initialTab),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Notification detail preserves unsaved KRS across periods', (
    tester,
  ) async {
    final store = notificationFixture();
    store['server_now'] = '2026-09-03T09:00:00+07:00';
    store['krs'] = {'status': 'draft', 'version': 1};
    store['courses'].add({
      ...store['courses'][0],
      'code': 'CSF102',
      'name': 'Algoritma',
    });
    store['offerings'].add({
      ...store['offerings'][0],
      'id': 'class-2',
      'course_code': 'CSF102',
    });
    store['notifications'] = [notice('paid:payment-1', period: '2025-2')];
    final repo = NotificationRepository(store);
    await openNotifications(tester, repo, initialTab: 'KRS');
    await tester.ensureVisible(find.byType(CheckboxListTile).at(1));
    await tester.tap(find.byType(CheckboxListTile).at(1));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Notifikasi (1)'));
    await tester.tap(find.text('Notifikasi (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka detail'));
    await tester.pumpAndSettle();
    expect(find.text('Periode: Periode lampau'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'KRS'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).at(1))
          .value,
      isTrue,
    );
    expect(
      find.textContaining('Perubahan KRS belum disimpan.'),
      findsOneWidget,
    );
    expect(repo.writes.single['action'], 'read_notification');
    expect(store['krs_items'], ['class-1']);
  });

  test('Invoice, installment and payment event keys resolve exact current obligation', () {
    final s = notificationFixture();
    for (final key in [
      'invoice:invoice-1',
      'settled:invoice-1',
      'due:bill-1:3',
      'overdue:bill-1',
      'paid:payment-1',
      'review:payment-1',
      'rejected:payment-1',
      'reconcile:payment-1',
      'expired:payment-1',
      'cancel_payment:payment-1',
      'fail_payment:payment-1',
    ]) {
      final d = resolve(s, notice(key));
      expect(d.title, 'Detail tagihan', reason: key);
      expect(d.status, contains('lunas'), reason: key);
      expect(d.lines.join(), contains('invoice-1'));
      expect(d.lines.join(), isNot(contains('invoice-2')));
    }
    expect(
      resolve(s, notice('invoice:invoice-2')).status,
      contains('dibatalkan'),
    );
    expect(AcademicSnapshot(s).activeBills, isEmpty);
    expect(
      AcademicSnapshot(s).alerts.where((a) => a.startsWith('Sisa tagihan')),
      isEmpty,
    );
    s['invoices'][0]['principal'] = 300;
    expect(
      resolve(s, notice('overdue:bill-1')).status,
      'Cicilan ini sudah terbayar; sisa tagihan Rp200.',
    );
  });

  test('Schedule notification resolves latest revision and cancellation, not notification body', () {
    final s = notificationFixture();
    s['events'][0]['revision'] = 4;
    s['events'][0]['room'] = 'Ruang terbaru';
    var d = resolve(s, notice('changed:meeting-8:2', category: 'schedule'));
    expect(d.status, contains('revisi 4'));
    expect(d.lines.join(), contains('Ruang terbaru'));
    s['events'][0]['cancelled'] = true;
    d = resolve(s, notice('event:meeting-8:1', category: 'schedule'));
    expect(d.status, contains('dibatalkan'));
    expect(
      resolve(
        s,
        notice('schedule-published', category: 'schedule'),
      ).lines.join(),
      contains('Dibatalkan'),
    );
  });

  test('KRS, registration, first payment and leave notification destinations are specific', () {
    final s = notificationFixture();
    for (final key in [
      'krs-submitted:1',
      'krs-decided:2',
      'krs-open',
      'krs-close:1',
      'activated',
    ]) {
      final d = resolve(s, notice(key, category: 'krs'));
      expect(d.title, 'Detail KRS');
      expect(d.status, contains('Disetujui'));
      expect(d.lines.join(), contains('CSF101'));
    }
    for (final key in ['reg-open', 'reg-close:3', 'auto-leave']) {
      expect(
        resolve(s, notice(key, category: 'registration')).title,
        'Detail registrasi',
      );
    }
    for (final key in ['first-open', 'first-due:1']) {
      expect(
        resolve(s, notice(key)).status,
        'Pembayaran pertama sudah terverifikasi.',
      );
    }
    s['leave_requests'] = [
      {
        'id': 'leave-1',
        'status': 'rejected',
        'reason': 'Alasan fixture',
        'decision_reason': 'Keputusan fixture',
        'created_at': '2026-11-15T05:00:00Z',
      },
    ];
    for (final key in ['leave-request:2', 'leave-decision:leave-1']) {
      expect(
        resolve(s, notice(key)).lines.join(),
        contains('Keputusan fixture'),
      );
    }
  });

  test('F-02 review notifications show authoritative deadlines and instructions', () {
    final s = notificationFixture();
    s['server_now'] = '2026-09-19T10:00:00+07:00';
    final registration = s['registration'] as Json;
    registration.addAll({
      'semester': 2,
      'status': 'inactive',
      'initial_paid_at': null,
      'first_due': null,
    });
    final window = resolve(
      s, notice('f02-window-review', category: 'registration'),
    );
    expect(window.title, 'Detail tinjauan jendela registrasi');
    expect(window.status, contains('memerlukan pemeriksaan'));
    expect(window.lines.join(' '), contains('Ganjil 2026/2027'));
    expect(window.lines.join(' '), contains('Jendela registrasi:'));
    expect(window.lines.join(' '), contains('Jendela KRS:'));
    expect(window.lines.join(' '), contains('Belum ditetapkan'));
    expect(window.lines.join(' '), contains('petugas akademik'));
    expect(window.lines.join(' '), isNot(contains('Tagihan: invoice-1')));

    registration['first_due'] = '2026-10-20T00:00:00+07:00';
    final legacy = resolve(
      s, notice('f02-legacy-review', category: 'registration'),
    );
    expect(legacy.title, 'Detail tinjauan tenggat pembayaran lama');
    expect(legacy.status, contains('melampaui batas'));
    expect(legacy.lines.join(' '), contains('20/10/2026 00:00 WIB'));
    expect(legacy.lines.join(' '), contains('tidak dipendekkan'));
    expect(legacy.lines.join(' '), contains('Tidak ada perpanjangan KRS otomatis'));
  });

  test('F-02 notification details recheck latest state, not historical body', () {
    final s = notificationFixture();
    final registration = s['registration'] as Json;
    registration.addAll({
      'semester': 2,
      'status': 'inactive',
      'initial_paid_at': null,
      'first_due': null,
    });
    final n = notice('f02-window-review', category: 'registration');
    expect(resolve(s, n).presentation, NotificationPresentation.active);

    registration['status'] = 'leave_pending';
    expect(resolve(s, n).status, contains('menunggu keputusan'));

    registration['status'] = 'active';
    registration['initial_paid_at'] = '2026-09-19T12:00:00+07:00';
    final completed = resolve(s, n);
    expect(completed.status, contains('sudah terverifikasi'));
    expect(completed.presentation, NotificationPresentation.complete);
    expect(completed.lines.join(' '), contains('Pembayaran pertama: Terverifikasi'));

    final oldReview = resolve(
      s, notice('f02-legacy-review', category: 'registration'),
    );
    expect(oldReview.presentation, NotificationPresentation.complete);
    expect(oldReview.status, contains('sudah terverifikasi'));
    expect(oldReview.lines.join(' '), contains('jendela registrasi atau KRS'));
  });

  test('F-02 detail never resolves an unowned, removed or wrong-period notice', () {
    final s = notificationFixture();
    final owned = notice('f02-window-review', category: 'registration');
    s['notifications'] = [owned];
    final snapshot = AcademicSnapshot(s);
    expect(
      notificationDetail(snapshot, owned, academicStatus).title,
      'Detail tinjauan jendela registrasi',
    );
    for (final other in [
      notice('f02-window-review', id: 'another', category: 'registration'),
      notice('f02-window-review', period: '2025-2', category: 'registration'),
      notice('f02-legacy-review', id: 'another', category: 'registration'),
    ]) {
      expect(
        notificationDetail(snapshot, other, academicStatus).title,
        'Detail tidak tersedia',
      );
    }
    s['notifications'] = [];
    expect(
      notificationDetail(AcademicSnapshot(s), owned, academicStatus).title,
      'Detail tidak tersedia',
    );
  });

  for (final caseData in [
    (key: 'f02-window-review', surface: const Size(390, 900)),
    (key: 'f02-legacy-review', surface: const Size(1200, 1000)),
  ]) {
    testWidgets('F-02 ${caseData.key} detail works on Flutter at ${caseData.surface.width}px', (tester) async {
      final store = notificationFixture();
      store['server_now'] = '2026-09-19T10:00:00+07:00';
      (store['registration'] as Json).addAll({
        'semester': 2,
        'status': 'inactive',
        'initial_paid_at': null,
        'first_due': caseData.key == 'f02-legacy-review'
            ? '2026-10-20T00:00:00+07:00'
            : null,
      });
      store['notifications'] = [
        notice(caseData.key, category: 'registration'),
      ];
      final repo = NotificationRepository(store);
      await openNotifications(tester, repo, surface: caseData.surface);
      // The page uses a lazy ListView. At phone widths the notification
      // card can be below the viewport and its Text widgets don't exist yet.
      // On desktop, ensureVisible(Text) may leave the actual button outside
      // the hit-test area. Find the button by scrolling the page, then center
      // the button itself in the viewport before tapping it.
      final pageScroll = find.descendant(
        of: find.byType(AcademicPage),
        matching: find.byType(Scrollable),
      ).first;
      final detailButton = find.widgetWithText(OutlinedButton, 'Buka detail');
      await tester.scrollUntilVisible(
        detailButton,
        240,
        scrollable: pageScroll,
      );
      await Scrollable.ensureVisible(
        tester.element(detailButton),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      expect(detailButton, findsOneWidget);
      expect(find.textContaining('Status terkini:'), findsOneWidget);
      expect(
        find.textContaining('Status terkini: Data terkait tidak tersedia'),
        findsNothing,
      );
      await tester.tap(detailButton);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Jendela registrasi:'), findsOneWidget);
      expect(find.textContaining('Jendela KRS:'), findsOneWidget);
      expect(find.textContaining('Tindakan: Hubungi petugas'), findsOneWidget);
      expect(find.text('Detail tidak tersedia'), findsNothing);
      expect(repo.writes.single['action'], 'read_notification');
      expect(repo.writes.single['period'], '2026-1');
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Tandai dibaca'), findsNothing);
    });
  }

  test('Unknown, missing and foreign notification references never fall back to another entity', () {
    final s = notificationFixture();
    for (final n in [
      notice('invoice:missing'),
      notice('event:foreign:1'),
      notice('https://example.com'),
      notice('invoice:invoice-1', period: 'other'),
    ]) {
      expect(resolve(s, n).title, 'Detail tidak tersedia');
    }
    s['notifications'] = [];
    expect(
      notificationDetail(
        AcademicSnapshot(s),
        notice('invoice:invoice-1'),
        academicStatus,
      ).title,
      'Detail tidak tersedia',
    );
  });

  testWidgets(
    'Notification opens exact invoice detail and keeps read state across refresh and new session instance',
    (tester) async {
      final store = notificationFixture();
      final repo = NotificationRepository(store);
      await openNotifications(tester, repo);
      expect(find.widgetWithText(Chip, 'Pembayaran'), findsOneWidget);
      expect(
        find.textContaining('Status terkini: Tagihan lunas'),
        findsOneWidget,
      );
      await tester.tap(find.text('Buka detail'));
      await tester.pumpAndSettle();
      expect(find.text('Detail tagihan'), findsOneWidget);
      expect(find.text('Tagihan: invoice-1'), findsOneWidget);
      expect(find.text('Tagihan: invoice-2'), findsNothing);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Tandai dibaca'), findsNothing);
      final readAt = store['notifications'][0]['read_at'];
      await tester.tap(find.byTooltip('Cek status / muat ulang'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      // New repository/page, same backend store: not an Auth logout/login test.
      await openNotifications(tester, NotificationRepository(store));
      expect(find.text('Tandai dibaca'), findsNothing);
      expect(store['notifications'][0]['read_at'], readAt);
    },
  );

  testWidgets(
    'Cross-period notification opens its own period without switching the current page',
    (tester) async {
      final store = notificationFixture();
      store['notifications'] = [notice('paid:payment-1', period: '2025-2')];
      final repo = NotificationRepository(store);
      await openNotifications(tester, repo);
      await tester.tap(find.text('Buka detail'));
      await tester.pumpAndSettle();
      expect(find.text('Periode: Periode lampau'), findsOneWidget);
      expect(repo.writes.single['period'], '2025-2');
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ganjil 2026/2027'), findsWidgets);
    },
  );

  testWidgets(
    'Failed read acknowledgement does not mark read locally or open detail',
    (tester) async {
      final store = notificationFixture();
      final repo = NotificationRepository(store)..denyRead = true;
      await openNotifications(tester, repo);
      await tester.tap(find.text('Buka detail'));
      await tester.pumpAndSettle();
      expect(find.text('Detail tagihan'), findsNothing);
      expect(find.text('Tandai dibaca'), findsOneWidget);
      expect(store['notifications'][0]['read_at'], isNull);
      expect(find.text('Status baca gagal disimpan'), findsOneWidget);
    },
  );

  testWidgets(
    'Expired access or removed notification cannot display cached private detail',
    (tester) async {
      final store = notificationFixture();
      final repo = NotificationRepository(store);
      await openNotifications(tester, repo);
      repo.denySnapshot = true;
      await tester.tap(find.text('Buka detail'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.writes, isEmpty);
      repo.denySnapshot = false;
      store['notifications'] = [];
      await tester.tap(find.text('Buka detail'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.writes, isEmpty);
    },
  );
}
