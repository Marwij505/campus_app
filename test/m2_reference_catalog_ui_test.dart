import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_reference_catalog.dart';
import 'package:campus_app/features/academic/academic_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('5C.1 katalog berganti tahun tanpa operasi tulis', (tester) async {
    final requested = <int>[];
    Future<Json> read(int year) async {
      requested.add(year);
      return {
        'reference_only': true,
        'curricula': [
          {'year': 2022, 'coverage': 'source_complete', 'notes': 'PDF 2022'},
          {'year': 2026, 'coverage': 'partial', 'notes': 'Sebagian data'},
        ],
        'courses': [
          {
            'id': 'c-$year',
            'code': year == 2026 ? 'CSF101' : 'CSF517',
            'name': year == 2026 ? 'Dasar Sistem Informasi' : 'Data Mining',
            'credits': 3,
            'semester': 1,
            'required': true,
            'evidence_status': year == 2026
                ? 'runtime_unreconciled'
                : 'document_observed',
            'catalog_role': 'course',
            'notes': '',
          },
        ],
        'evidence': [
          {'course_id': 'c-$year', 'source_id': 'P2', 'page': 1},
        ],
        'sources': [
          {'id': 'P2', 'title': 'Kurikulum 2022.pdf'},
        ],
      };
    }

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.data,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AcademicReferenceCatalog(activeYear: 2026, load: read),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Katalog parsial'), findsOneWidget);
    expect(find.textContaining('CSF101'), findsOneWidget);
    expect(requested, [2026]);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2022').last);
    await tester.pumpAndSettle();
    expect(requested, [2026, 2022]);
    await tester.tap(find.text('Semester 1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('CSF517'), findsOneWidget);
    expect(find.text('Cakupan sumber terpetakan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
