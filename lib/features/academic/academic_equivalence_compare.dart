import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import 'academic_reference_catalog.dart';
import 'academic_repository.dart';

/// Perbandingan katalog saja. Keputusan pengakuan SKS tetap milik petugas.
class AcademicEquivalenceCompare extends StatefulWidget {
  const AcademicEquivalenceCompare({
    super.key,
    required this.load,
    required this.activeYear,
    required this.personalEquivalences,
  });

  final ReferenceCatalogLoader load;
  final int activeYear;
  final List<Json> personalEquivalences;

  @override
  State<AcademicEquivalenceCompare> createState() =>
      _AcademicEquivalenceCompareState();
}

class _AcademicEquivalenceCompareState extends State<AcademicEquivalenceCompare> {
  late int _fromYear, _toYear;
  final _cache = <int, Json>{};
  int _request = 0, _semester = 0;
  bool _loading = true, _showFromAll = false, _showToAll = false;
  String _search = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _toYear = widget.activeYear;
    _fromYear = widget.activeYear == 2012 ? 2022 : 2012;
    _fetch();
  }

  @override
  void didUpdateWidget(covariant AcademicEquivalenceCompare oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeYear != oldWidget.activeYear) {
      _toYear = widget.activeYear;
      if (_fromYear == _toYear) _fromYear = _toYear == 2012 ? 2022 : 2012;
      _fetch();
    }
  }

  Future<Json> _read(int year) async {
    if (_cache.containsKey(year)) return _cache[year]!;
    final data = await widget.load(year);
    if (data['reference_only'] != true) {
      throw const FormatException('Respons bukan katalog referensi.');
    }
    _cache[year] = data;
    return data;
  }

  Future<void> _fetch({bool refresh = false}) async {
    final ticket = ++_request;
    if (refresh) _cache.clear();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Future.wait([_read(_fromYear), _read(_toYear)]);
    } catch (_) {
      if (mounted && ticket == _request) {
        setState(() => _error =
            'Perbandingan belum dapat dimuat. Periksa koneksi dan sesi akun.');
      }
    } finally {
      if (mounted && ticket == _request) {
        setState(() => _loading = false);
      }
    }
  }

  void _selectYear(int year, {required bool source}) {
    if (year == (source ? _toYear : _fromYear)) return;
    setState(() {
      if (source) {
        _fromYear = year;
      } else {
        _toYear = year;
      }
      _semester = 0;
      _showFromAll = false;
      _showToAll = false;
    });
    _fetch();
  }

  List<int> _years() {
    final catalog = _cache[_toYear] ?? _cache[_fromYear];
    final years = rows(catalog?['curricula'])
        .map((v) => (v['year'] as num?)?.toInt())
        .whereType<int>()
        .toSet();
    years.addAll({_fromYear, _toYear});
    return years.toList()..sort();
  }

  Json? _version(Json? data, int year) {
    for (final row in rows(data?['curricula'])) {
      if (row['year'] == year) return row;
    }
    return null;
  }

  List<Json> _filtered(Json? data) => rows(data?['courses']).where((course) {
    final semester = (course['semester'] as num?)?.toInt();
    final matchesSemester = _semester == 0 ||
        (_semester == -1 ? semester == null : semester == _semester);
    final needle = _search.trim().toLowerCase();
    return matchesSemester &&
        (needle.isEmpty ||
            '${course['code']} ${course['name']}'.toLowerCase().contains(needle));
  }).toList();

  @override
  Widget build(BuildContext context) {
    final fromData = _cache[_fromYear];
    final toData = _cache[_toYear];
    final fromCourses = rows(fromData?['courses']);
    final toCourses = rows(toData?['courses']);
    final fromVersion = _version(fromData, _fromYear);
    final toVersion = _version(toData, _toYear);
    final commonCodes = fromCourses.map((c) => c['code']).toSet()
        .intersection(toCourses.map((c) => c['code']).toSet()).length;
    final rules = rows(toData?['equivalence_rules']).where((rule) =>
        rule['status'] == 'verified' &&
        rule['source_curriculum_id'] == fromVersion?['id'] &&
        rule['target_curriculum_id'] == toVersion?['id']).toList();
    final years = _years();
    final availableSemesters = <int>{};
    var hasUnspecifiedSemester = false;
    for (final course in [...fromCourses, ...toCourses]) {
      final semester = (course['semester'] as num?)?.toInt();
      if (semester == null) {
        hasUnspecifiedSemester = true;
      } else {
        availableSemesters.add(semester);
      }
    }
    final semesterOptions = availableSemesters.toList()..sort();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ekivalensi dan perbandingan kurikulum',
              style: AppTheme.sectionTitle),
          const SizedBox(height: 8),
          const Text('Bandingkan katalog lintas tahun untuk referensi. '
              'Kesamaan nama atau kode tidak otomatis menjadi keputusan ekivalensi '
              'maupun pengakuan SKS mahasiswa.'),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, box) {
            final selectors = [
              _yearField('Kurikulum asal', _fromYear, years, _toYear,
                  ValueKey('eq-source-year-$_fromYear'), (v) => _selectYear(v, source: true)),
              _yearField('Kurikulum tujuan', _toYear, years, _fromYear,
                  ValueKey('eq-target-year-$_toYear'), (v) => _selectYear(v, source: false)),
            ];
            if (box.maxWidth >= 520) {
              return Row(children: [Expanded(child: selectors[0]),
                const SizedBox(width: 12), Expanded(child: selectors[1])]);
            }
            return Column(children: [selectors[0], const SizedBox(height: 12), selectors[1]]);
          }),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _loading ? null : () => _fetch(refresh: true),
            icon: const Icon(Icons.refresh), label: const Text('Muat ulang referensi'),
          ),
          if (_loading)
            const LinearProgressIndicator(
              semanticsLabel: 'Memuat perbandingan kurikulum',
            ),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: AppTheme.red)),
            OutlinedButton(onPressed: _fetch, child: const Text('Coba lagi')),
          ],
          if (!_loading && _error == null) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: [
              Chip(label: Text('${fromCourses.length} MK asal')),
              Chip(label: Text('${toCourses.length} MK tujuan')),
              Chip(label: Text('$commonCodes kode sama (bukan ekivalensi)')),
            ]),
          ],
        ],
      )),
      if (!_loading && _error == null) ...[
        const SizedBox(height: 12),
        PixelPanel(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Aturan ekivalensi terverifikasi', style: AppTheme.sectionTitle),
            const SizedBox(height: 8),
            if (rules.isEmpty)
              const Text('Belum ada pasangan mata kuliah yang disahkan '
                  'untuk kedua kurikulum ini. Dokumen sumber bukan bukti '
                  'persetujuan ekivalensi pribadi.'),
            for (final rule in rules) _ruleCard(rule, fromData!, toData!),
          ],
        )),
        const SizedBox(height: 12),
        PixelPanel(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pencarian katalog', style: AppTheme.sectionTitle),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('eq-search'),
              decoration: const InputDecoration(
                labelText: 'Cari kode atau nama mata kuliah',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              key: ValueKey('eq-semester-$_semester'),
              initialValue: _semester,
              decoration: const InputDecoration(labelText: 'Filter semester'),
              items: [
                const DropdownMenuItem(value: 0, child: Text('Semua semester')),
                for (final semester in semesterOptions)
                  DropdownMenuItem(
                    value: semester,
                    child: Text('Semester $semester'),
                  ),
                if (hasUnspecifiedSemester)
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Semester belum ditetapkan'),
                  ),
              ],
              onChanged: (value) => setState(() => _semester = value ?? 0),
            ),
          ],
        )),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, box) {
          final sides = [
            _coursePanel(_fromYear, fromVersion, _filtered(fromData),
                _showFromAll, () => setState(() => _showFromAll = !_showFromAll)),
            _coursePanel(_toYear, toVersion, _filtered(toData),
                _showToAll, () => setState(() => _showToAll = !_showToAll)),
          ];
          return box.maxWidth >= 720
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: sides[0]), const SizedBox(width: 12),
                  Expanded(child: sides[1]),
                ])
              : Column(children: [sides[0], const SizedBox(height: 12), sides[1]]);
        }),
      ],
      const SizedBox(height: 12),
      PixelPanel(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Hasil ekivalensi pribadi', style: AppTheme.sectionTitle),
          const SizedBox(height: 8),
          if (widget.personalEquivalences.isEmpty)
            const Text('Belum ada keputusan ekivalensi tercatat untuk mahasiswa ini.'),
          for (final item in widget.personalEquivalences)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('${item['source_course'] ?? '—'} → '
                  '${item['target_course'] ?? '—'} · '
                  '${item['decision'] ?? 'Belum ditetapkan'}'),
            ),
          const Text('Halaman ini baca-saja. Validasi dan perubahan '
              'pengakuan SKS memerlukan kewenangan petugas akademik.',
              style: TextStyle(color: AppTheme.muted, fontSize: 11)),
        ],
      )),
    ]);
  }

  Widget _yearField(String label, int selected, List<int> years, int other,
      Key key, ValueChanged<int> choose) {
    return DropdownButtonFormField<int>(
      key: key,
      initialValue: selected,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: [for (final year in years)
        DropdownMenuItem(value: year, enabled: year != other, child: Text('$year'))],
      onChanged: _loading ? null : (year) { if (year != null) choose(year); },
    );
  }

  Widget _coursePanel(int year, Json? version, List<Json> courses,
      bool showAll, VoidCallback toggle) {
    final visible = showAll ? courses : courses.take(12).toList();
    return PixelPanel(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kurikulum $year', style: AppTheme.sectionTitle),
        const SizedBox(height: 5),
        Text(version?['coverage'] == 'source_complete'
            ? 'Cakupan dokumen terpetakan'
            : 'Katalog parsial; belum tentu seluruh mata kuliah',
            style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        if (version?['notes'] != null) ...[
          const SizedBox(height: 5),
          Text('${version!['notes']}',
              style: const TextStyle(fontSize: 11)),
        ],
        const SizedBox(height: 10),
        Text('${courses.length} mata kuliah sesuai filter'),
        const SizedBox(height: 8),
        if (courses.isEmpty)
          const Text('Tidak ada mata kuliah pada filter ini. '
              'Ubah kata kunci atau pilihan semester.'),
        for (final course in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Semantics(
              container: true,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.paper,
                  border: Border.all(color: AppTheme.ink, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${course['code']} · ${course['name']}',
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('${course['credits']} SKS · '
                        '${course['semester'] == null ? 'Semester belum ditetapkan' : 'Semester ${course['semester']}'} · '
                        '${course['required'] == true ? 'Wajib' : 'Pilihan'}',
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 11, color: AppTheme.muted)),
                  ],
                ),
              ),
            ),
          ),
        if (courses.length > 12)
          TextButton(
            onPressed: toggle,
            child: Text(showAll ? 'Tampilkan lebih sedikit' :
                'Tampilkan semua (${courses.length})'),
          ),
      ],
    ));
  }

  Widget _ruleCard(Json rule, Json fromData, Json toData) {
    final members = rows(toData['equivalence_members'])
        .where((m) => m['rule_id'] == rule['id']).toList();
    String label(String side, Json data) {
      final courses = {for (final c in rows(data['courses'])) c['id']: c};
      final matching = members.where((m) => m['side'] == side)
          .map((m) => courses[m['course_id']])
          .whereType<Json>().toList();
      if (matching.isEmpty) return 'Data mata kuliah belum tersedia';
      return matching.map((c) => '${c['code']} · ${c['name']}').join(' + ');
    }
    final source = rows(toData['sources']).where(
        (s) => s['id'] == rule['source_id']).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label('source', fromData), style: const TextStyle(fontWeight: FontWeight.bold)),
        const Text('↓ disahkan sebagai'),
        Text(label('target', toData), style: const TextStyle(fontWeight: FontWeight.bold)),
        Text('Referensi: ${rule['reference']} · '
            '${source?['title'] ?? 'Dokumen terverifikasi'} '
            '(halaman ${rule['source_page']})',
            style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
        const Divider(),
      ]),
    );
  }
}
