import 'dart:async';
import 'dart:convert';

import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show fixture;

// Isolated RPC double: version checks match the deployed KRS contract.
// No cloud connection, Dante data, credentials, or production clock changes.
class KrsRepository extends AcademicRepository {
  KrsRepository() {
    value['server_now'] = '2026-09-03T09:00:00+07:00';
    value['krs'] = {'status': 'draft', 'version': 1};
    final course = Map<String, dynamic>.from(value['courses'][0] as Map);
    value['courses'].add({...course, 'code': 'CSF102', 'name': 'Algoritma'});
    final offering = Map<String, dynamic>.from(value['offerings'][0] as Map);
    value['offerings'].add({
      ...offering,
      'id': 'class-2',
      'course_code': 'CSF102',
    });
    value['periods'].add({
      ...value['period'],
      'id': '2026-2',
      'label': 'Genap',
    });
  }
  Json value = jsonDecode(jsonEncode(fixture())) as Json;
  final writes = <Json>[];
  final periodsRead = <String?>[];
  Completer<void>? writeGate;
  Completer<void>? readGate;
  bool loseSaveResponse = false, rejectSubmit = false, editAfterSave = false;

  @override
  Future<AcademicSnapshot> snapshot([String? period]) async {
    periodsRead.add(period);
    final result = jsonDecode(jsonEncode(value)) as Json;
    if (period == '2026-2') {
      result['period'] = result['periods'][1];
      result['krs_items'] = <String>[];
      result['krs'] = <String, dynamic>{};
    }
    await readGate?.future;
    return AcademicSnapshot(result);
  }

  @override
  Future<Json> command(String action, String period, Json data) async {
    writes.add({'action': action, 'period': period, ...data});
    await writeGate?.future;
    final krs = value['krs'] as Json;
    if (data['version'] != krs['version']) {
      throw const AcademicException('KRS berubah; muat ulang');
    }
    if (action == 'save_krs') {
      value['krs_items'] = List<String>.from(data['offering_ids'] as List);
      value['krs'] = {
        'status': 'draft',
        'version': (krs['version'] as int) + 1,
      };
      if (loseSaveResponse) throw TimeoutException('Response lost');
      if (editAfterSave) {
        value['krs'] = {
          'status': 'draft',
          'version': (krs['version'] as int) + 2,
        };
        value['krs_items'] = ['class-1'];
      }
    } else if (action == 'submit_krs') {
      if (rejectSubmit) throw const AcademicException('Jendela KRS tutup');
      value['krs'] = {
        'status': 'submitted',
        'version': (krs['version'] as int) + 1,
      };
    }
    return {'ok': true};
  }

  @override
  Future<Json> review(String studentId, String period) async => {};
}

Future<void> openKrs(
  WidgetTester tester,
  KrsRepository repo, {
  VoidCallback? logout,
}) async {
  await tester.binding.setSurfaceSize(const Size(1100, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AcademicPage(
                  repository: repo,
                  initialTab: 'KRS',
                  onLogout: logout,
                ),
              ),
            ),
            child: const Text('Buka KRS'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka KRS'));
  await tester.pumpAndSettle();
}

bool secondSelected(WidgetTester tester) =>
    tester.widget<CheckboxListTile>(find.byType(CheckboxListTile).at(1)).value!;
Future<void> selectSecond(WidgetTester tester) async {
  await tester.tap(find.byType(CheckboxListTile).at(1));
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'KRS race after save stops submission instead of adopting another writer version',
    (tester) async {
      final repo = KrsRepository()..editAfterSave = true;
      await openKrs(tester, repo);
      await selectSecond(tester);
      await press(tester, 'Ajukan KRS');
      expect(repo.writes.single['action'], 'save_krs');
      expect(repo.value['krs']['version'], 3);
      expect(secondSelected(tester), isTrue);
      expect(find.textContaining('Konflik KRS:'), findsOneWidget);
    },
  );

  testWidgets('KRS late refresh cannot replace a successfully saved draft', (
    tester,
  ) async {
    final repo = KrsRepository();
    await openKrs(tester, repo);
    final oldRead = Completer<void>();
    repo.readGate = oldRead;
    await tester.pump(const Duration(seconds: 31));
    repo.readGate = null;
    await selectSecond(tester);
    await press(tester, 'Simpan draf');
    oldRead.complete();
    await tester.pumpAndSettle();
    expect(secondSelected(tester), isTrue);
    expect(find.textContaining('Konflik KRS:'), findsNothing);
    await press(tester, 'Ajukan KRS');
    expect(repo.writes.map((w) => w['version']), [1, 2]);
    expect(repo.value['krs']['status'], 'submitted');
  });

  testWidgets(
    'KRS dirty selection survives timer, refresh and resume; submit saves newest selection',
    (tester) async {
      final repo = KrsRepository();
      await openKrs(tester, repo);
      await selectSecond(tester);
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(secondSelected(tester), isTrue);
      expect(repo.periodsRead.last, '2026-1');
      await tester.tap(find.byTooltip('Cek status / muat ulang'));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(secondSelected(tester), isTrue);
      await press(tester, 'Ajukan KRS');
      expect(repo.writes.map((w) => w['action']), ['save_krs', 'submit_krs']);
      expect(repo.writes[0]['offering_ids'], ['class-1', 'class-2']);
      expect(repo.writes.map((w) => w['version']), [1, 2]);
      expect(repo.value['krs']['status'], 'submitted');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'KRS clean refresh adopts remote draft; dirty refresh reports conflict without borrowing version',
    (tester) async {
      final repo = KrsRepository();
      await openKrs(tester, repo);
      repo.value['krs'] = {'status': 'draft', 'version': 2};
      repo.value['krs_items'] = ['class-1', 'class-2'];
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(secondSelected(tester), isTrue);
      await selectSecond(tester); // Local removal.
      repo.value['krs'] = {'status': 'draft', 'version': 3};
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(secondSelected(tester), isFalse);
      expect(find.textContaining('Konflik KRS:'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Simpan draf'),
            )
            .onPressed,
        isNull,
      );
      await press(tester, 'Buang perubahan dan muat server');
      await press(tester, 'Tetap di sini');
      expect(secondSelected(tester), isFalse);
      await press(tester, 'Buang perubahan dan muat server');
      await press(tester, 'Buang perubahan');
      expect(secondSelected(tester), isTrue);
      expect(repo.writes, isEmpty);
    },
  );

  testWidgets(
    'KRS write rejects remote version changed before polling and keeps local edits',
    (tester) async {
      final repo = KrsRepository();
      await openKrs(tester, repo);
      await selectSecond(tester);
      repo.value['krs'] = {'status': 'draft', 'version': 2};
      await press(tester, 'Simpan draf');
      expect(repo.writes.single['version'], 1);
      expect(repo.value['krs_items'], ['class-1']);
      expect(secondSelected(tester), isTrue);
      expect(find.textContaining('Konflik KRS:'), findsOneWidget);
    },
  );

  testWidgets(
    'KRS unknown save outcome never automatically submits or retries',
    (tester) async {
      final repo = KrsRepository()..loseSaveResponse = true;
      await openKrs(tester, repo);
      await selectSecond(tester);
      await press(tester, 'Ajukan KRS');
      expect(repo.writes.single['action'], 'save_krs');
      expect(secondSelected(tester), isTrue);
      expect(find.textContaining('Konflik KRS:'), findsOneWidget);
      expect(repo.value['krs']['status'], 'draft');
    },
  );

  testWidgets(
    'KRS successful save remains draft when server rejects submission deadline',
    (tester) async {
      final repo = KrsRepository()..rejectSubmit = true;
      await openKrs(tester, repo);
      await selectSecond(tester);
      await press(tester, 'Ajukan KRS');
      expect(repo.writes.length, 2);
      expect(repo.value['krs']['status'], 'draft');
      expect(repo.value['krs_items'], ['class-1', 'class-2']);
      expect(secondSelected(tester), isTrue);
      expect(find.text('Jendela KRS tutup'), findsOneWidget);
    },
  );

  testWidgets(
    'KRS guards period switch, logout and route exit before discarding edits',
    (tester) async {
      final repo = KrsRepository();
      var loggedOut = false;
      await openKrs(tester, repo, logout: () => loggedOut = true);
      await selectSecond(tester);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genap').last);
      await tester.pumpAndSettle();
      await press(tester, 'Tetap di sini');
      expect(secondSelected(tester), isTrue);
      expect(repo.periodsRead.last, isNot('2026-2'));
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      await press(tester, 'Tetap di sini');
      expect(loggedOut, isFalse);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await press(tester, 'Tetap di sini');
      expect(find.byType(AcademicPage), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await press(tester, 'Buang perubahan');
      expect(find.byType(AcademicPage), findsNothing);
      expect(repo.writes, isEmpty);
    },
  );

  testWidgets(
    'KRS in-flight save disables duplicate submission and checkbox changes',
    (tester) async {
      final repo = KrsRepository()..writeGate = Completer<void>();
      await openKrs(tester, repo);
      await selectSecond(tester);
      await tester.tap(find.text('Ajukan KRS'));
      await tester.pump();
      expect(
        tester
            .widget<CheckboxListTile>(find.byType(CheckboxListTile).at(1))
            .onChanged,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Ajukan KRS'),
            )
            .onPressed,
        isNull,
      );
      repo.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(repo.writes.map((w) => w['action']), ['save_krs', 'submit_krs']);
    },
  );

  testWidgets('KRS approved records stay read-only with no mutations', (
    tester,
  ) async {
    final repo = KrsRepository();
    repo.value['krs'] = {'status': 'approved', 'version': 1};
    await openKrs(tester, repo);
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).first)
          .onChanged,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Simpan draf'),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Ajukan KRS'),
          )
          .onPressed,
      isNull,
    );
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(repo.writes, isEmpty);
  });
}
