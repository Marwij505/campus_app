// Uji tampilan dashboard keuangan pada layar HP dan desktop.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/data/student_profile.dart';
import 'package:campus_app/features/finance/finance_dashboard_page.dart';
import 'package:campus_app/features/finance/finance_repository.dart';

const staff = StudentProfile(nim: 'KEU001', role: UserRole.finance);

void main() {
  setUpAll(() async {
    await (FontLoader(
      'SpaceMono',
    )..addFont(rootBundle.load('assets/fonts/SpaceMono-Regular.ttf'))).load();
  });

  Future<FinanceRepository> pumpPage(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FinanceRepository(session: () => staff);
    addTearDown(repo.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.data,
        home: FinanceDashboardPage(repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('Desktop: keadaan kosong, muat data, lalu verifikasi pembayaran', (
    tester,
  ) async {
    final repo = await pumpPage(tester, const Size(1280, 900));
    expect(find.text('Belum ada tagihan UKT'), findsOneWidget);

    await tester.tap(find.text('Muat data simulasi'));
    await tester.pumpAndSettle();
    expect(find.text('TOTAL TAGIHAN'), findsOneWidget);
    expect(repo.bills.length, 6);

    await tester.tap(find.text('Verifikasi Pembayaran'));
    await tester.pumpAndSettle();
    expect(find.text('MENUNGGU VERIFIKASI'), findsOneWidget);

    await tester.tap(find.text('Verifikasi').first);
    await tester.pumpAndSettle();
    expect(repo.summary.pendingPayments, 0);
    expect(find.text('Antrean kosong'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HP: semua menu dapat dibuka dari drawer tanpa overflow', (
    tester,
  ) async {
    final repo = await pumpPage(tester, const Size(390, 800));
    repo.loadDemoData();
    await tester.pumpAndSettle();

    for (final label in [
      'Tagihan UKT',
      'Verifikasi Pembayaran',
      'Cicilan & Penundaan',
      'Rekap & Laporan',
      'Ringkasan',
    ]) {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('Detail tagihan menampilkan sisa dan membuka form pembayaran', (
    tester,
  ) async {
    final repo = await pumpPage(tester, const Size(1280, 900));
    repo.loadDemoData();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tagihan UKT').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mahasiswa Uji 4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mahasiswa Uji 4'));
    await tester.pumpAndSettle();
    expect(find.text('DETAIL UKT-0004'), findsOneWidget);

    await tester.ensureVisible(find.text('Catat pembayaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat pembayaran'));
    await tester.pumpAndSettle();
    expect(find.text('CATAT PEMBAYARAN'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
