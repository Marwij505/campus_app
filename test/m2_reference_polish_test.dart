import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_equivalence_compare.dart';
import 'package:campus_app/features/academic/academic_reference_catalog.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<Json> fixture(int year) async => {
        'reference_only': true,
        'curricula': [
          {'id': 'v-2012', 'year': 2012, 'coverage': 'partial'},
          {'id': 'v-2026', 'year': 2026, 'coverage': 'partial'},
        ],
        'courses': year == 2012
            ? [
                {
                  'id': 'old-9',
                  'code': 'OLD901',
                  'name': 'Mata Kuliah Semester Sembilan',
                  'semester': 9,
                  'credits': 3,
                  'required': true,
                },
                {
                  'id': 'old-null',
                  'code': 'OLD999',
                  'name': 'Mata Kuliah Belum Dikelompokkan',
                  'semester': null,
                  'credits': 2,
                  'required': false,
                },
              ]
            : [
                {
                  'id': 'new-1',
                  'code': 'NEW101',
                  'name': 'Mata Kuliah Baru',
                  'semester': 1,
                  'credits': 3,
                  'required': true,
                },
              ],
        'equivalence_rules': <Json>[],
        'equivalence_members': <Json>[],
        'evidence': <Json>[],
        'sources': <Json>[],
      };

  testWidgets('5C.3: filter semester berasal dari data, termasuk belum ditetapkan',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.data,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AcademicEquivalenceCompare(
            load: fixture,
            activeYear: 2026,
            personalEquivalences: const [],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // DropdownButtonFormField tidak menyediakan getter items.
    // Ambil DropdownButton yang berada di dalamnya.
    final semesterField = find.byKey(
      const ValueKey('eq-semester-0'),
    );

    final dropdown = tester.widget<DropdownButton<int>>(
      find.descendant(
        of: semesterField,
        matching: find.byType(DropdownButton<int>),
      ),
    );

    final values = dropdown.items!
        .map((item) => item.value)
        .toList();
        
    expect(values, containsAll(<int>[0, 1, 9, -1]));
    expect(find.textContaining('Belum ada pasangan mata kuliah'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5C.3: katalog menampilkan semester 9 dan belum ditetapkan',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.data,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AcademicReferenceCatalog(activeYear: 2012, load: fixture),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Semester 9'), findsOneWidget);
    expect(find.text('Semester belum ditetapkan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5C.3: respons non-referensi ditolak dengan pesan aman',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.data,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AcademicReferenceCatalog(
            activeYear: 2026,
            load: (year) async => {'reference_only': false},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Katalog referensi belum dapat dimuat'),
        findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
