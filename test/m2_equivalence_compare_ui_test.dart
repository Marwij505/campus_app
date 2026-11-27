import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_equivalence_compare.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final requested = <int>[];

  Future<Json> load(int year, {bool verified = false}) async {
    requested.add(year);
    return {
      'reference_only': true,
      'curricula': [
        {'id': 'v-2012', 'year': 2012, 'coverage': 'partial', 'notes': 'PDF 2012'},
        {'id': 'v-2022', 'year': 2022, 'coverage': 'source_complete', 'notes': 'PDF 2022'},
        {'id': 'v-2026', 'year': 2026, 'coverage': 'partial', 'notes': 'Runtime 2026'},
      ],
      'courses': [
        {
          'id': 'c-$year',
          'code': year == 2026 ? 'CSF101' : 'CIE110',
          'name': year == 2026 ? 'Dasar Sistem Informasi' : 'Dasar Komputer',
          'credits': 3,
          'semester': 1,
          'required': true,
        },
      ],
      'equivalence_rules': verified && year == 2026 ? [
        {
          'id': 'r-1',
          'status': 'verified',
          'source_curriculum_id': 'v-2012',
          'target_curriculum_id': 'v-2026',
          'reference': 'SK-001',
          'source_id': 'pdf-1',
          'source_page': 2,
        },
      ] : <Json>[],
      'equivalence_members': verified && year == 2026 ? [
        {'rule_id': 'r-1', 'side': 'source', 'course_id': 'c-2012'},
        {'rule_id': 'r-1', 'side': 'target', 'course_id': 'c-2026'},
      ] : <Json>[],
      'sources': [ {'id': 'pdf-1', 'title': 'Keputusan akademik.pdf'} ],
    };
  }

  Future<void> mount(WidgetTester tester, {bool verified = false,
      List<Json> personal = const []}) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.data,
      home: Scaffold(body: SingleChildScrollView(
        child: AcademicEquivalenceCompare(
          activeYear: 2026,
          personalEquivalences: personal,
          load: (year) => load(year, verified: verified),
        ),
      )),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() => requested.clear());

  testWidgets('5C.2: dua katalog dibaca tanpa membuat ekivalensi', (tester) async {
    await mount(tester);
    expect(requested, containsAll([2012, 2026]));
    expect(find.text('Kurikulum 2012'), findsOneWidget);
    expect(find.text('Kurikulum 2026'), findsOneWidget);
    expect(find.textContaining('Belum ada pasangan mata kuliah'), findsOneWidget);
    expect(find.textContaining('Belum ada keputusan ekivalensi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5C.2: ganti tahun asal hanya membaca katalog baru', (tester) async {
    await mount(tester);
    await tester.tap(find.byKey(const ValueKey('eq-source-year-2012')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2022').last);
    await tester.pumpAndSettle();
    expect(requested, containsAll([2012, 2026, 2022]));
    expect(find.text('Kurikulum 2022'), findsOneWidget);
    expect(find.text('Kurikulum 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5C.2: hanya aturan verified ditampilkan sebagai resmi', (tester) async {
    await mount(tester, verified: true);
    expect(find.textContaining('SK-001'), findsOneWidget);
    expect(find.textContaining('disahkan sebagai'), findsOneWidget);
    expect(find.textContaining('Belum ada pasangan mata kuliah'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5C.2: keputusan mahasiswa tetap terpisah', (tester) async {
    await mount(tester, personal: [
      {'source_course': 'CIE110', 'target_course': 'CSF101', 'decision': 'approved'},
    ]);
    expect(find.textContaining('CIE110 → CSF101'), findsOneWidget);
    expect(find.textContaining('Belum ada pasangan mata kuliah'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
