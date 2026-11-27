import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show fixture;

class PaymentUiRepository extends AcademicRepository {
  final Json data = jsonDecode(jsonEncode(fixture())) as Json;
  final commands = <Json>[];
  PaymentUiRepository() {
    data['server_now'] = '2026-09-03T09:00:00+07:00';
    data['registration'].addAll({
      'status': 'inactive',
      'initial_paid_at': null,
    });
    data['payment_instructions'] = {
      'recipient': 'Penerima SIMULASI',
      'account': 'DEMO-BCA-0000000000',
    };
    data['invoices'] = [
      {
        'id': 'invoice-demo',
        'plan': 3,
        'principal': 17500000,
        'paid': 0,
        'cancelled': false,
        'installments': [
          for (var n = 1; n <= 3; n++)
            {
              'id': 'bill-$n',
              'ordinal': n,
              'amount': n == 1 ? 5833334 : 5833333,
              'paid': false,
              'due_at':
                  '2026-${(n + 8).toString().padLeft(2, '0')}-20T09:00:00+07:00',
            },
        ],
      },
    ];
    data['payments'] = [
      for (final status in [
        'pending',
        'review',
        'paid',
        'rejected',
        'expired',
        'cancelled',
      ])
        {
          'id': 'transaction-$status-long-reference-00000000',
          'channel': status == 'pending' ? 'qris' : 'bca',
          'status': status,
          'amount': 5833334,
          'expires_at': '2026-09-03T09:30:00+07:00',
          if (status == 'pending') 'qr_payload': 'SIMULASI-TIDAK-DAPAT-DIBAYAR',
          if (status == 'rejected')
            'verification_reason': 'Referensi bukti belum sesuai',
        },
    ];
  }
  @override
  Future<AcademicSnapshot> snapshot([String? period]) async =>
      AcademicSnapshot(jsonDecode(jsonEncode(data)) as Json);
  @override
  Future<Json> command(String action, String period, Json params) async {
    commands.add({'action': action, ...params});
    if (action == 'preview_plan') {
      return {
        'principal': 17500000,
        'fee': 0,
        'installments': [
          for (var n = 1; n <= params['count']; n++)
            {
              'ordinal': n,
              'amount':
                  17500000 ~/ (params['count'] as int) +
                  (n <= 17500000 % (params['count'] as int) ? 1 : 0),
              'due_at': '2026-09-20T09:00:00+07:00',
            },
        ],
      };
    }
    return {'ok': true};
  }

  @override
  Future<Json> review(String studentId, String period) async => {};
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    for (var i = 0; finder.evaluate().isEmpty && i < 120; i++) {
      await tester.drag(scrollable, const Offset(0, -350));
      await tester.pumpAndSettle();
    }
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Settled and cancelled invoices have no installment payment actions',
    (tester) async {
      for (final cancelled in [false, true]) {
        final repo = PaymentUiRepository();
        final invoice = repo.data['invoices'][0];
        invoice['cancelled'] = cancelled;
        if (!cancelled) {
          invoice['paid'] = invoice['principal'];
          for (final installment in invoice['installments']) {
            installment['paid'] = true;
          }
        }
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.data,
            home: AcademicPage(repository: repo, initialTab: 'Pembayaran'),
          ),
        );
        await tester.pumpAndSettle();
        await reveal(
          tester,
          find.text(cancelled ? 'Sisa nominal dibatalkan' : 'Lunas'),
        );
        expect(find.text('Pilih QRIS'), findsNothing);
        expect(find.text('Pilih BCA'), findsNothing);
        expect(repo.commands, isEmpty);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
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
  for (final config in [(320.0, 1.0), (390.0, 2.0), (1100.0, 1.0)]) {
    for (final tab in ['Pembayaran', 'KRS']) {
      testWidgets('$tab detail layout ${config.$1} scale ${config.$2}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(config.$1, 1100);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final repo = PaymentUiRepository();
        if (tab == 'KRS') {
          repo.data['registration'].addAll({
            'status': 'active',
            'initial_paid_at': '2026-09-01T09:00:00+07:00',
          });
          repo.data['invoices'] = [];
          repo.data['payments'] = [];
        }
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
        if (tab == 'Pembayaran') {
          await reveal(tester, find.text('Rp17.500.000'));
          expect(find.text('Rp17.500.000'), findsWidgets);
          await reveal(tester, find.text('Menunggu verifikasi'));
          expect(find.text('Menunggu verifikasi'), findsOneWidget);
          await reveal(tester, find.text('Ditolak'));
          expect(find.text('Ditolak'), findsOneWidget);
          await reveal(tester, find.widgetWithText(Chip, 'Kedaluwarsa'));
          expect(find.widgetWithText(Chip, 'Kedaluwarsa'), findsOneWidget);
          expect(
            find.textContaining('Rekening/VA demo: DEMO-BCA-0000000000'),
            findsWidgets,
          );
          final qr = find.byKey(
            const ValueKey(
              'payment-qr-transaction-pending-long-reference-00000000',
            ),
          );
          await reveal(tester, qr);
          expect(tester.getSize(qr).width, lessThanOrEqualTo(config.$1));
        } else {
          await reveal(tester, find.text('3 SKS'));
          expect(find.text('3 SKS'), findsOneWidget);
          await reveal(tester, find.text('Tahapan KRS'));
          expect(find.text('Tahapan KRS'), findsOneWidget);
          await reveal(tester, find.byType(CheckboxListTile));
          expect(
            tester
                .widget<CheckboxListTile>(find.byType(CheckboxListTile))
                .onChanged,
            isNull,
          );
          await reveal(tester, find.text('Tahapan KRS'));
        }
        expect(tester.takeException(), isNull);
        expect(repo.commands, isEmpty);
        await tester.runAsync(() async {
          final picture =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await picture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File(
            'build/m2-ui-payments/$tab-${config.$1.toInt()}.png',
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
    'Payment preview preserves counts and requires explicit confirmation',
    (tester) async {
      final repo = PaymentUiRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: AcademicPage(repository: repo, initialTab: 'Pembayaran'),
        ),
      );
      await tester.pumpAndSettle();
      for (final count in [1, 3, 6]) {
        await press(
          tester,
          find.text(count == 1 ? 'Bayar penuh 1×' : 'Cicilan $count×'),
        );
        expect(find.text('Tinjau skema $count×'), findsOneWidget);
        expect(repo.commands.last, {'action': 'preview_plan', 'count': count});
        await press(
          tester,
          find.text(count == 6 ? 'Konfirmasi skema' : 'Batal'),
        );
      }
      expect(repo.commands.where((c) => c['action'] == 'plan').single, {
        'action': 'plan',
        'count': 6,
      });
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final channel in ['qris', 'bca']) {
    testWidgets(
      '$channel transaction confirmation keeps server amount and request key',
      (tester) async {
        final repo = PaymentUiRepository();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.data,
            home: AcademicPage(repository: repo, initialTab: 'Pembayaran'),
          ),
        );
        await tester.pumpAndSettle();
        await press(tester, find.text('Pilih ${channel.toUpperCase()}'));
        expect(find.textContaining('Pokok Rp5.833.334'), findsOneWidget);
        await press(tester, find.text('Batal'));
        expect(repo.commands, isEmpty);
        await press(tester, find.text('Pilih ${channel.toUpperCase()}'));
        await press(tester, find.text('Buat transaksi'));
        expect(repo.commands.single['action'], 'create_payment');
        expect(repo.commands.single['installment_id'], 'bill-1');
        expect(repo.commands.single['channel'], channel);
        expect(
          repo.commands.single['request_key'],
          matches(RegExp(r'^[0-9a-f-]{36}$')),
        );
        expect(repo.commands.single.containsKey('amount'), isFalse);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
