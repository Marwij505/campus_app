import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import 'academic_repository.dart';

typedef ReferenceCatalogLoader = Future<Json> Function(int year);

/// Planning 5C.1: reference-only curriculum catalogue, separate from KRS.
class AcademicReferenceCatalog extends StatefulWidget {
  const AcademicReferenceCatalog({
    super.key,
    required this.load,
    required this.activeYear,
  });

  final ReferenceCatalogLoader load;
  final int activeYear;

  @override
  State<AcademicReferenceCatalog> createState() =>
      _AcademicReferenceCatalogState();
}

class _AcademicReferenceCatalogState extends State<AcademicReferenceCatalog> {
  late int _year;
  Json? _result;
  String? _error;
  bool _loading = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _year = widget.activeYear;
    _fetch();
  }

  @override
  void didUpdateWidget(covariant AcademicReferenceCatalog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeYear != widget.activeYear) {
      _year = widget.activeYear;
      _fetch();
    }
  }

  Future<void> _fetch() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.load(_year);
      if (result['reference_only'] != true) {
        throw const FormatException('Data bukan katalog referensi.');
      }
      if (!mounted || request != _request) return;
      setState(() => _result = result);
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _error =
          'Katalog referensi belum dapat dimuat. Periksa koneksi atau sesi akun.');
    } finally {
      if (mounted && request == _request) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final versions = rows(result?['curricula']);
    final years = versions
        .map((item) => (item['year'] as num?)?.toInt())
        .whereType<int>()
        .toSet()
        .toList()..sort();
    final courses = rows(result?['courses']);
    final evidences = rows(result?['evidence']);
    final sources = {
      for (final source in rows(result?['sources']))
        source['id'].toString(): source['title'].toString(),
    };
    final byCourse = <String, List<Json>>{};
    for (final evidence in evidences) {
      (byCourse[evidence['course_id'].toString()] ??= []).add(evidence);
    }
    final version = versions.where((v) => v['year'] == _year).firstOrNull;
    final semesters = courses
        .map((c) => (c['semester'] as num?)?.toInt())
        .toSet()
        .toList()
      ..sort((a, b) {
        if (a == null) return 1;
        if (b == null) return -1;
        return a.compareTo(b);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Katalog kurikulum lintas tahun',
                  style: AppTheme.sectionTitle),
              const SizedBox(height: 8),
              const Text(
                'Referensi akademik dari Supabase Cloud. Katalog ini tidak '
                'mengubah kurikulum aktif, KRS, pembayaran, atau nilai mahasiswa.',
              ),
              const SizedBox(height: 14),
              if (years.isNotEmpty)
                DropdownButtonFormField<int>(
                  key: ValueKey('catalog-year-$_year'),
                  initialValue: years.contains(_year) ? _year : null,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Tahun kurikulum'),
                  items: [
                    for (final year in years)
                      DropdownMenuItem(value: year, child: Text('$year')),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null && value != _year) {
                            _year = value;
                            _fetch();
                          }
                        },
                ),
              if (_loading) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(
                  semanticsLabel: 'Memuat katalog kurikulum',
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppTheme.red)),
                TextButton.icon(
                  onPressed: _fetch,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
              if (!_loading && _error == null && version != null) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(label: Text('${courses.length} mata kuliah')),
                  Chip(label: Text('${semesters.where((s) => s != null).length} semester')),
                  Chip(
                    label: Text(version['coverage'] == 'source_complete'
                        ? 'Cakupan sumber terpetakan'
                        : 'Katalog parsial'),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(version['notes']?.toString() ?? ''),
                const SizedBox(height: 8),
                const Text(
                  'Mata kuliah pilihan dan alternatif agama tidak dijumlahkan '
                  'sebagai beban studi mahasiswa. Data yang belum terverifikasi '
                  'ditampilkan dengan penanda sumbernya.',
                  style: TextStyle(color: AppTheme.muted, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        if (!_loading && _error == null && version == null) ...[
          const SizedBox(height: 16),
          PixelPanel(
            child: Text('Kurikulum $_year belum tersedia dalam referensi.'),
          ),
        ],
        if (!_loading && _error == null && version != null && courses.isEmpty) ...[
          const SizedBox(height: 16),
          const PixelPanel(
            child: Text('Belum ada mata kuliah referensi untuk tahun ini.'),
          ),
        ],
        if (!_loading && _error == null && version != null)
          for (final semester in semesters) ...[
            const SizedBox(height: 14),
            PixelPanel(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                key: ValueKey('catalog-semester-$_year-$semester'),
                initiallyExpanded:
                    semester == 1 && _year == widget.activeYear,
                title: Text(
                  semester == null ? 'Semester belum ditetapkan' : 'Semester $semester',
                  style: AppTheme.sectionTitle,
                ),
                subtitle: Text(
                  '${courses.where((c) => c['semester'] == semester).length} mata kuliah',
                ),
                children: [
                  for (final course in courses.where(
                      (c) => c['semester'] == semester))
                    _courseRow(course, byCourse, sources),
                ],
              ),
            ),
          ],
      ],
    );
  }

  Widget _courseRow(Json course, Map<String, List<Json>> byCourse,
      Map<String, String> sources) {
    final evidence = byCourse[course['id'].toString()] ?? const <Json>[];
    final evidenceStatus = switch (course['evidence_status']) {
      'document_observed' => 'Tercatat di dokumen',
      'runtime_unreconciled' => 'Data operasional belum direkonsiliasi',
      'screenshot_partial' => 'Bukti screenshot parsial',
      _ => 'Bukti belum diklasifikasikan',
    };
    final option = course['catalog_role'] == 'selection_alternative'
        ? 'Alternatif pilihan agama'
        : course['catalog_role'] == 'selection_parent'
            ? 'Kelompok pilihan agama'
            : course['required'] == true
                ? 'Wajib'
                : 'Pilihan';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      // Material paints the interactive tile's ink effects above its background.
      child: Material(
        color: AppTheme.paper,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppTheme.ink, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          title: Text('${course['code']} · ${course['name']}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          subtitle: Text('${course['credits']} SKS · $option',
              style: const TextStyle(fontSize: 11)),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status referensi: $evidenceStatus'),
            if (course['notes']?.toString().isNotEmpty == true)
              Text('Catatan: ${course['notes']}'),
            const SizedBox(height: 6),
            for (final row in evidence)
              Text('Sumber: ${sources[row['source_id']] ?? row['source_id']} '
                  '(halaman ${row['page']})'),
          ],
        ),
      ),
    );
  }
}
