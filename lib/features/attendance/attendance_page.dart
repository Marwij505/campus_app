import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'attendance_repository.dart';
import 'attendance_request_key.dart';
import 'attendance_stage1_rules.dart';
import 'attendance_retry_policy.dart';
import '../academic/academic_repository.dart' show academicTime;

// Mengubah respons List dari Supabase menjadi daftar JSON.
List<AttendanceJson> _items(dynamic value) => value is List
    ? [
        for (final v in value)
          if (v is Map) Map<String, dynamic>.from(v),
      ]
    : <AttendanceJson>[];

// Mengubah kode presensi menjadi tulisan untuk pengguna.
String _status(dynamic status) => switch (status) {
  'H' => 'Hadir',
  'I' => 'Izin',
  'S' => 'Sakit',
  'A' => 'Alpa',
  null => 'Belum Dicatat',
  _ => 'Tidak dikenal',
};

// ============================================================
// HALAMAN PRESENSI UTAMA
// ============================================================

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key, required this.client, required this.period});

  final SupabaseClient client;
  final String period;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late final AttendanceRepository repository = AttendanceRepository(
    widget.client,
  );

  AttendanceJson? _capabilities, _summary;

  List<AttendanceJson> _history = const [];
  List<AttendanceJson> _worklist = const [];
  List<AttendanceJson> _scoped = const [];
  List<AttendanceJson> _targets = const [];
  String _worklistSelection = 'all';
  String? _selectedScope;
  String? _studentOffering;

  String? _error;
  bool _busy = false;
  int _generation = 0;

  // FIX 1: Nilai periode tidak berubah setelah inisialisasi.
  late final String _period = widget.period;

  final _studentId = TextEditingController();
  final _offering = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    ++_generation;
    _studentId.dispose();
    _offering.dispose();
    super.dispose();
  }

  // Memuat hak akses dan data sesuai peran pengguna.
  Future<void> _load() async {
    if (_busy) {
      return;
    }

    final gen = ++_generation;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final caps = await repository.capabilities(_period);
      final role = caps['role'];
      final scoped = <AttendanceJson>[..._items(caps['items'])];
      AttendanceJson? capCursor = caps['next_cursor'] is Map
          ? Map<String, dynamic>.from(caps['next_cursor'] as Map)
          : null;
      for (var i = 0; i < 40 && capCursor != null; i++) {
        final nextPage = await repository.capabilities(
          _period,
          cursor: capCursor,
        );
        scoped.addAll(_items(nextPage['items']));
        capCursor = nextPage['next_cursor'] is Map
            ? Map<String, dynamic>.from(nextPage['next_cursor'] as Map)
            : null;
      }
      if (capCursor != null) {
        throw const AttendanceException(
          'Daftar pilihan terlalu panjang. Persempit target.',
        );
      }

      AttendanceJson? summary;
      List<AttendanceJson> history = const [];
      List<AttendanceJson> worklist = const [];

      if (role == 'student') {
        summary = await repository.read('own_summary', _period);
        history = await _loadPages('own_history');
      } else if (role == 'lecturer') {
        worklist = await _loadPages(
          'instructor_worklist',
          filters: _worklistFilters(),
        );
      }

      // Abaikan respons lama jika halaman sudah tidak aktif.
      if (!mounted || gen != _generation) {
        return;
      }

      setState(() {
        _capabilities = caps;
        _summary = summary;
        _history = history;
        _worklist = worklist;
        _scoped = scoped;
        _targets = const [];
      });
    } catch (error) {
      if (mounted && gen == _generation) {
        setState(() {
          _error = error is AttendanceException
              ? error.message
              : 'Presensi gagal dimuat. Coba lagi.';
        });
      }
    } finally {
      if (mounted && gen == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  // Mengambil data secara bertahap untuk mencegah
  // daftar presensi yang terlalu besar.
  Future<List<AttendanceJson>> _loadPages(
    String mode, {
    AttendanceJson filters = const {},
  }) async {
    final all = <AttendanceJson>[];
    AttendanceJson? cursor;

    for (var page = 0; page < 20; page++) {
      final result = await repository.read(
        mode,
        _period,
        filters: filters,
        cursor: cursor,
      );

      all.addAll(_items(result['data']));

      final next = result['next_cursor'];

      if (next is! Map) {
        return all;
      }

      cursor = Map<String, dynamic>.from(next);
    }

    throw const AttendanceException(
      'Daftar terlalu panjang. Persempit periode/filter.',
    );
  }

  AttendanceJson _worklistFilters() => switch (_worklistSelection) {
    'new' => {'status': 'new'},
    'draft' => {'status': 'draft'},
    'final' => {'status': 'final'},
    'review' => {'review': true},
    _ => <String, dynamic>{},
  };

  Future<void> _changeWorklistFilter(String value) async {
    if (_busy) {
      return;
    }
    final gen = ++_generation;
    setState(() {
      _worklistSelection = value;
      _busy = true;
      _error = null;
    });
    try {
      final items = await _loadPages(
        'instructor_worklist',
        filters: _worklistFilters(),
      );
      if (mounted && gen == _generation) {
        setState(() => _worklist = items);
      }
    } catch (e) {
      if (mounted && gen == _generation) {
        setState(
          () => _error = e is AttendanceException
              ? e.message
              : 'Filter worklist gagal dimuat.',
        );
      }
    } finally {
      if (mounted && gen == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  // Menggunakan daftar target server-scoped; tidak meminta UUID acak dari pengguna.
  Future<void> _loadMonitor(String mode) async {
    final student = _studentId.text.trim();
    final offering = _offering.text.trim();
    if (student.isEmpty || (mode == 'monitor_summary' && offering.isEmpty)) {
      setState(() => _error = 'Pilih mahasiswa/kelas dari daftar penugasan.');
      return;
    }
    final gen = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _summary = null;
    });
    try {
      final filters = <String, dynamic>{
        'student_id': student,
        if (offering.isNotEmpty) 'offering_id': offering,
      };
      final result = await repository.read(mode, _period, filters: filters);
      // R03: tidak memakai session_targets yang terpotong pada summary.
      // Semua halaman memakai cursor yang diikat oleh server ke actor,
      // app session, periode, filter, dan snapshot.
      final targets = await _loadPages(
        mode == 'advisor_summary' ? 'advisor_targets' : 'monitor_targets',
        filters: filters,
      );
      if (!mounted || gen != _generation) {
        return;
      }
      setState(() {
        _summary = result;
        _targets = targets;
      });
    } catch (e) {
      if (mounted && gen == _generation) {
        setState(
          () => _error = e is AttendanceException
              ? e.message
              : 'Monitoring gagal dimuat.',
        );
      }
    } finally {
      if (mounted && gen == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _scopedSelector(String kind) {
    final options = _scoped.where((e) => e['kind'] == kind).toList();
    if (options.isEmpty) {
      return const Text('Belum ada target dalam cakupan penugasan.');
    }
    return DropdownButtonFormField<String>(
      key: ValueKey('scope-$kind-$_period'),
      isExpanded: true,
      initialValue: options.any((e) => e['key'] == _selectedScope)
          ? _selectedScope
          : null,
      decoration: const InputDecoration(
        labelText: 'Pilih target dari penugasan sah',
      ),
      items: [
        for (final e in options)
          DropdownMenuItem(
            value: e['key']?.toString(),
            child: Text(
              '${e['nim'] ?? e['student_id'] ?? '-'} '
              '${e['name'] ?? ''} ${e['course_code'] ?? ''} ${e['class_code'] ?? ''}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: _busy
          ? null
          : (key) {
              final option = options.where((e) => e['key'] == key).firstOrNull;
              if (option == null) {
                return;
              }
              _studentId.text = option['student_id']?.toString() ?? '';
              _offering.text = option['offering_id']?.toString() ?? '';
              setState(() {
                _selectedScope = key;
                _summary = null;
              });
            },
    );
  }

  Future<void> _openDetail(
    String mode,
    String sessionId, {
    String? studentId,
    String? offeringId,
  }) async {
    final filters = <String, dynamic>{
      'session_id': sessionId,
      if (studentId != null && studentId.isNotEmpty) 'student_id': studentId,
      if (offeringId != null && offeringId.isNotEmpty)
        'offering_id': offeringId,
    };
    final gen = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await repository.read(mode, _period, filters: filters);
      if (!mounted || gen != _generation) {
        return;
      }
      final details = _items(result['data']);
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Detail presensi simulasi'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: details.isEmpty
                    ? [
                        const Text(
                          'Belum ada catatan final yang dapat ditampilkan.',
                        ),
                      ]
                    : [
                        for (final d in details)
                          Text(
                            '${d['course_code'] ?? '-'} ${d['class_code'] ?? ''} '
                            'pertemuan ${d['meeting'] ?? '-'}\n'
                            'Status: ${_status(d['status'])}\n'
                            'Validitas: ${d['effective'] == true
                                ? 'Efektif'
                                : d['needs_review'] == true
                                ? 'Perlu tinjauan'
                                : 'Tidak efektif'}\n'
                            'Alasan status: ${d['validity_reason'] ?? '-'}\n'
                            'Waktu snapshot: ${academicTime(d['starts_at'])}\n'
                            'Perbarui: ${academicTime(d['updated_at'])}',
                          ),
                      ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted && gen == _generation) {
        setState(
          () => _error = e is AttendanceException
              ? e.message
              : 'Detail gagal dimuat.',
        );
      }
    } finally {
      if (mounted && gen == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _sessionTargets(String mode) {
    final sessions = _targets;
    if (sessions.isEmpty) {
      return const Text('Belum ada catatan final dalam target ini.');
    }
    return Column(
      children: [
        for (final item in sessions)
          ListTile(
            title: Text(
              '${item['course_code'] ?? '-'} ${item['class_code'] ?? ''} '
              'pertemuan ${item['meeting'] ?? '-'}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _busy
                ? null
                : () => _openDetail(
                    mode,
                    item['session_id'].toString(),
                    studentId: _studentId.text.trim(),
                    offeringId: item['offering_id']?.toString(),
                  ),
          ),
      ],
    );
  }

  Future<void> _filterOwnHistory(String? offering) async {
    final gen = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _studentOffering = offering;
    });
    try {
      final history = await _loadPages(
        'own_history',
        filters: {'offering_id': ?offering},
      );
      if (mounted && gen == _generation) {
        setState(() => _history = history);
      }
    } catch (e) {
      if (mounted && gen == _generation) {
        setState(
          () => _error = e is AttendanceException
              ? e.message
              : 'Riwayat gagal dimuat.',
        );
      }
    } finally {
      if (mounted && gen == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  // Membuka editor presensi untuk satu pertemuan.
  Future<void> _openEvent(AttendanceJson event) async {
    final id = event['event_id']?.toString();
    if (id == null) {
      return;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AttendanceEditorPage(
          repository: repository,
          period: _period,
          event: event,
        ),
      ),
    );

    if (mounted && result == true) {
      await _load();
    }
  }

  // Kartu statistik presensi.
  Widget _summaryCard(AttendanceJson envelope) {
    final data = envelope['data'];

    if (data is! Map) {
      return const Text('Ringkasan belum tersedia.');
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'PRESENSI SIMULASI — bukan catatan resmi universitas',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'Hadir: ${data['H'] ?? '-'} · '
              'Izin: ${data['I'] ?? '-'} · '
              'Sakit: ${data['S'] ?? '-'} · '
              'Alpa: ${data['A'] ?? '-'}',
            ),
            Text(
              'Persentase hadir: '
              '${data['attendance_percent'] == null ? 'Belum dapat dihitung' : '${data['attendance_percent']}%'}',
            ),
            Text(
              'Cakupan final: '
              '${data['coverage_percent'] == null ? 'Belum dapat dihitung' : '${data['coverage_percent']}%'}',
            ),
            Text('Sesi belum final: ${data['not_final_count'] ?? '-'}'),
            Text(
              'Perlu tinjauan: ${data['needs_review_count'] ?? '-'} · '
              'Tidak efektif: ${data['cancelled_ineligible_count'] ?? '-'}',
            ),
            Text('Dibaca: ${academicTime(envelope['server_now'])}'),
            const Text(
              'Status kosong bukan Alpa. '
              'Persentase hanya dari sesi final efektif.',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = _capabilities?['role'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Presensi Perkuliahan — Simulasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Periode $_period · Semua data disimpan di Supabase, '
            'bukan data resmi kampus.',
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),

          // TAMPILAN MAHASISWA
          if (role == 'student') ...[
            if (_summary != null) _summaryCard(_summary!),
            const Text(
              'Riwayat Presensi',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey('student-filter-$_period'),
              initialValue: _studentOffering ?? '',
              decoration: const InputDecoration(labelText: 'Filter kelas'),
              items: [
                const DropdownMenuItem(value: '', child: Text('Semua kelas')),
                for (final item in _scoped.where(
                  (e) => e['kind'] == 'offering',
                ))
                  DropdownMenuItem(
                    value: item['offering_id']?.toString(),
                    child: Text('${item['course_code']} ${item['class_code']}'),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => _filterOwnHistory(
                      value == null || value.isEmpty ? null : value,
                    ),
            ),
            if (_history.isEmpty)
              const Text('Belum ada presensi final yang tersedia.'),
            for (final item in _history)
              ListTile(
                title: Text(
                  '${item['course_code'] ?? '-'} · '
                  '${item['class_code'] ?? '-'}',
                ),
                subtitle: Text(
                  'Pertemuan ${item['meeting'] ?? '-'} · '
                  '${_status(item['status'])}'
                  '${item['needs_review'] == true ? ' · Perlu tinjauan' : ''}'
                  '${item['invalid'] == true ? ' · Tidak efektif' : ''}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _busy
                    ? null
                    : () => _openDetail(
                        'own_detail',
                        item['session_id'].toString(),
                      ),
              ),
          ]
          // TAMPILAN DOSEN PENGAMPU
          else if (role == 'lecturer') ...[
            const Text(
              'Kelas saya (dosen pengampu)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey('instructor-filter-$_period'),
              initialValue: _worklistSelection,
              decoration: const InputDecoration(labelText: 'Filter pertemuan'),
              items: const [
                DropdownMenuItem(
                  value: 'all',
                  child: Text('Semua yang terbit'),
                ),
                DropdownMenuItem(value: 'new', child: Text('Belum ada draf')),
                DropdownMenuItem(
                  value: 'draft',
                  child: Text('Draf / belum final'),
                ),
                DropdownMenuItem(value: 'final', child: Text('Sudah final')),
                DropdownMenuItem(value: 'review', child: Text('Perlu review')),
              ],
              onChanged: _busy
                  ? null
                  : (v) {
                      if (v != null) {
                        _changeWorklistFilter(v);
                      }
                    },
            ),
            if (_worklist.isEmpty)
              const Text(
                'Belum ada pertemuan terbit untuk kelas yang ditugaskan.',
              ),
            for (final item in _worklist)
              Card(
                child: ListTile(
                  title: Text(
                    '${item['course_code']} · ${item['class_code']} · '
                    'Pertemuan ${item['meeting']}',
                  ),
                  subtitle: Text(
                    '${item['state'] ?? 'Belum dicatat'} · ${academicTime(item['starts_at'])} · '
                    '${item['recorded_count'] ?? 0}/${item['roster_count'] ?? '-'} terisi',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _busy ? null : () => _openEvent(item),
                ),
              ),
            const SizedBox(height: 24),
            const Text(
              'Monitoring PA: hanya mahasiswa bimbingan sesuai penugasan.',
            ),
            _scopedSelector('advisee'),
            OutlinedButton(
              onPressed: _busy || _studentId.text.trim().isEmpty
                  ? null
                  : () => _loadMonitor('advisor_summary'),
              child: const Text('Lihat ringkasan PA'),
            ),
            if (_summary != null) ...[
              _summaryCard(_summary!),
              _sessionTargets('advisor_detail'),
            ],
          ]
          // TAMPILAN PETUGAS BAP
          else if (role == 'bap') ...[
            const Text('Monitoring BAP: scope program dan kampus dari server.'),
            _scopedSelector('monitor_target'),
            OutlinedButton(
              onPressed:
                  _busy ||
                      _studentId.text.trim().isEmpty ||
                      _offering.text.trim().isEmpty
                  ? null
                  : () => _loadMonitor('monitor_summary'),
              child: const Text('Lihat rekap administratif'),
            ),
            if (_summary != null) ...[
              _summaryCard(_summary!),
              _sessionTargets('monitor_detail'),
            ],
          ] else if (!_busy)
            const Text('Akun tidak mempunyai hak akses presensi.'),
        ],
      ),
    );
  }
}

// ============================================================
// EDITOR PRESENSI DOSEN
// ============================================================

class AttendanceEditorPage extends StatefulWidget {
  const AttendanceEditorPage({
    super.key,
    required this.repository,
    required this.period,
    required this.event,
  });

  final AttendanceRepository repository;
  final String period;
  final AttendanceJson event;

  @override
  State<AttendanceEditorPage> createState() => _AttendanceEditorPageState();
}

class _AttendanceEditorPageState extends State<AttendanceEditorPage> {
  AttendanceJson? _session;
  List<AttendanceJson> _records = [];

  final _reason = TextEditingController();
  final _statuses = <String, String?>{};

  bool _busy = false;
  String? _error;
  bool _allowExit = false;
  AttendancePendingOperation? _pending;
  String? _correctionStudent;

  bool get _draftChanged => _statuses.entries.any((entry) {
    final original = _records
        .where((r) => r['student_id'].toString() == entry.key)
        .firstOrNull;
    return original != null && original['status'] != entry.value;
  });

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  // Kunci permintaan unik untuk mencegah duplikasi transaksi.
  String _key() {
    return newAttendanceRequestKey();
  }

  // Paging roster server. Salinan lokal tidak dibuang tanpa konfirmasi.
  Future<void> _reload({
    bool confirmDiscard = true,
    bool preserveDraft = false,
  }) async {
    if (_pending != null && confirmDiscard) {
      setState(
        () => _error = 'Ada operasi belum pasti. Periksa hasil dan retry identik terlebih dahulu.',
      );
      return;
    }
    if (confirmDiscard && (_draftChanged || _reason.text.trim().isNotEmpty)) {
      final allow = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Buang perubahan lokal?'),
          content: const Text('Perubahan yang belum disimpan akan hilang.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Muat ulang'),
            ),
          ],
        ),
      );
      if (allow != true || !mounted) {
        return;
      }
    }
    final sessionId = widget.event['session_id']?.toString();
    if (sessionId == null) {
      return;
    }
    final preserved = preserveDraft
        ? Map<String, String?>.from(_statuses)
        : <String, String?>{};
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      AttendanceJson? cursor;
      AttendanceJson? session;
      final all = <AttendanceJson>[];
      for (var page = 0; page < 40; page++) {
        final response = await widget.repository.read(
          'instructor_roster',
          widget.period,
          filters: {'session_id': sessionId},
          cursor: cursor,
        );
        if (response['data'] is! Map) {
          throw const AttendanceException('Roster tidak valid.');
        }
        final data = Map<String, dynamic>.from(response['data'] as Map);
        session ??= data;
        all.addAll(_items(data['records']));
        final next = response['next_cursor'];
        cursor = next is Map ? Map<String, dynamic>.from(next) : null;
        if (cursor == null) {
          break;
        }
        if (page == 39) {
          throw const AttendanceException(
            'Roster terlalu panjang; filter dan hubungi pengembang.',
          );
        }
      }
      if (!mounted) {
        return;
      }
      if (session != null &&
          session['state'] != 'final' &&
          (session['event_revision'] == null ||
              session['current_event_revision'] == null ||
              session['snapshot_roster_digest'] == null ||
              session['current_roster_digest'] == null)) {
        throw const AttendanceException(
          'Kontrak snapshot draf tidak lengkap. Periksa versi backend.',
        );
      }
      setState(() {
        _session = session;
        _records = all;
        _statuses.clear();
        _correctionStudent = null;
        for (final r in _records) {
          final id = r['student_id'].toString();
          _statuses[id] = preserved.containsKey(id)
              ? preserved[id]
              : r['status']?.toString();
        }
        if (!preserveDraft) {
          _reason.clear();
        }
      });
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is AttendanceException
              ? error.message
              : 'Gagal mengambil roster terbaru.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // R03: muat preview masuk/keluar menggunakan dua cursor terpisah.
  // Tidak mengungkap roster global dan tidak memodifikasi status lokal.
  Future<List<Widget>?> _loadReconcilePreview() async {
    final sid = _session?['session_id']?.toString();
    if (sid == null) {
      return null;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      Future<List<AttendanceJson>> page(String mode) async {
        final all = <AttendanceJson>[];
        AttendanceJson? cursor;
        for (var i = 0; i < 40; i++) {
          final result = await widget.repository.read(
            mode,
            widget.period,
            filters: {'session_id': sid},
            cursor: cursor,
          );
          all.addAll(_items(result['data']));
          final next = result['next_cursor'];
          if (next is! Map) {
            return all;
          }
          cursor = Map<String, dynamic>.from(next);
        }
        throw const AttendanceException(
          'Preview sangat panjang; perubahan tidak diterapkan.',
        );
      }

      final added = await page('instructor_added');
      final removed = await page('instructor_removed');
      if (!mounted) {
        return null;
      }
      return [
        Text(
          'Peserta masuk (${added.length}):',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (added.isEmpty) const Text('Tidak ada'),
        for (final r in added)
          Text('+ ${r['nim'] ?? '-'} · ${r['name'] ?? '-'}'),
        const SizedBox(height: 10),
        Text(
          'Peserta keluar (${removed.length}):',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (removed.isEmpty) const Text('Tidak ada'),
        for (final r in removed)
          Text('- ${r['nim'] ?? '-'} · ${r['name'] ?? '-'}'),
      ];
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is AttendanceException
              ? e.message
              : 'Preview tidak dapat dibaca.',
        );
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _sendPending(AttendancePendingOperation operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final receipt = await widget.repository.command(
        operation.action,
        operation.payload,
      );
      if (receipt['request_key'] != operation.requestKey) {
        throw const AttendanceException(
          'Receipt key tidak cocok. Periksa hasil server.',
          uncertain: true,
        );
      }
      _pending = null;
      if (!mounted) {
        return;
      }
      if (operation.action == 'create_draft') {
        Navigator.pop(context, true);
      } else {
        setState(() => _busy = false);
        await _reload(
          confirmDiscard: false,
          preserveDraft: operation.action == 'save_batch',
        );
      }
    } on AttendanceException catch (e) {
      if (!e.uncertain) _pending = null;
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      // Error tak terklasifikasi tidak boleh dianggap rollback.
      if (mounted) {
        setState(
          () => _error = 'Hasil belum dapat dipastikan. Periksa sebelum retry.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _execute(String action, AttendanceJson extra) async {
    if (_busy) {
      return;
    }
    if (_pending != null) {
      setState(
        () => _error =
            'Ada operasi tertunda. Gunakan tombol Periksa dan ulangi identik.',
      );
      return;
    }
    final session = _session;
    final key = _key();
    final payload = <String, dynamic>{
      'capacity': 'instructor',
      'request_key': key,
      'expected_version': session?['version'] ?? 0,
      'expected_event_revision':
          session?['current_event_revision'] ?? widget.event['event_revision'],
      if (session == null)
        'event_id': widget.event['event_id']
      else
        'session_id': session['session_id'],
      ...extra,
    };
    final operation = AttendancePendingOperation(action, payload);
    _pending = operation;
    await _sendPending(operation);
  }

  // Fresh read sebelum kirim ulang key+payload yang sama, tanpa mengganti version.
  Future<void> _retryPending() async {
    final operation = _pending;
    if (operation == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (operation.sessionId != null) {
        await widget.repository.read(
          'instructor_roster',
          widget.period,
          filters: {'session_id': operation.sessionId!},
        );
      } else {
        await widget.repository.read(
          'instructor_worklist',
          widget.period,
          filters: {'offering_id': widget.event['offering_id']},
        );
      }
      if (!mounted) {
        return;
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = 'Pemeriksaan hasil gagal. Tidak mengulang mutasi: $e',
        );
      }
      return;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
    await _sendPending(operation);
  }

  @override
  Widget build(BuildContext context) {
    final finalState = _session?['state'] == 'final';
    final canExit =
        _allowExit ||
        (_pending == null && !_draftChanged && _reason.text.trim().isEmpty);

    return PopScope(
      canPop: canExit,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _allowExit) {
          return;
        }
        if (_pending != null) {
          setState(
            () => _error = 'Ada operasi yang belum pasti. Periksa hasil server sebelum keluar.',
          );
          return;
        }
        // Capture Navigator before the async gap; the State mounted guard
        // below protects setState and the result handling after the dialog.
        final navigator = Navigator.of(context);
        final discard = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Keluar dari editor presensi?'),
            content: const Text(
              'Perubahan lokal yang belum disimpan akan dibuang.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Kembali mengedit'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Buang perubahan'),
              ),
            ],
          ),
        );
        if (!mounted || discard != true) {
          return;
        }
        setState(() => _allowExit = true);
        navigator.pop(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Pertemuan ${widget.event['meeting'] ?? '-'}'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'SIMULASI · Setiap status merupakan pilihan eksplisit dosen.',
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_pending != null)
              OutlinedButton.icon(
                onPressed: _busy ? null : _retryPending,
                icon: const Icon(Icons.sync),
                label: const Text(
                  'Periksa hasil server dan ulangi operasi IDENTIK',
                ),
              ),

            // BELUM ADA DRAF
            if (_session == null) ...[
              if (!_busy)
                FilledButton(
                  onPressed: () => _execute('create_draft', {}),
                  child: const Text('Buat draf presensi'),
                ),
            ] else ...[
              Text(
                'Status: ${_session!['state']} · '
                'Versi: ${_session!['version']}',
              ),

              // Menangani perubahan roster atau jadwal.
              if (!finalState && attendanceDraftNeedsReconcile(_session)) ...[
                const Text(
                  'Perubahan roster/jadwal terdeteksi. Tinjau preview peserta sebelum menyelaraskan.',
                ),
                Text(
                  'Peserta masuk: ${_session!['added_count'] ?? '-'} · '
                  'keluar: ${_session!['removed_count'] ?? '-'}',
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          final preview = await _loadReconcilePreview();
                          if (!context.mounted || preview == null) {
                            return;
                          }
                          final approved = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Konfirmasi perubahan roster'),
                              content: SizedBox(
                                width: 480,
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'Peserta masuk/keluar dari draf '
                                        'sesuai snapshot KRS server. Revisi jadwal '
                                        'tanpa perubahan peserta juga memerlukan sinkronisasi.',
                                      ),
                                      const SizedBox(height: 12),
                                      ...preview,
                                    ],
                                  ),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Sinkronkan draf'),
                                ),
                              ],
                            ),
                          );

                          if (approved == true && context.mounted) {
                            _execute('refresh_draft', {
                              'confirm_reconcile': true,
                              'expected_roster_digest':
                                  _session!['current_roster_digest'],
                            });
                          }
                        },
                  child: const Text('Tinjau & sinkronkan roster draf'),
                ),
              ],

              // FIX 4 DAN 5:
              // RadioGroup menggantikan groupValue dan onChanged
              // yang sebelumnya berada pada setiap Radio.
              RadioGroup<String>(
                groupValue: _correctionStudent,
                onChanged: (value) {
                  if (_busy) {
                    return;
                  }

                  setState(() {
                    _correctionStudent = value;
                  });
                },
                child: Column(
                  children: [
                    for (final record in _records)
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              title: Text(
                                '${record['name']} · ${record['nim']}',
                              ),
                              subtitle: Text(
                                'Izin approved: '
                                '${record['approved_permission_id'] ?? 'tidak ada'}',
                              ),
                              trailing: finalState
                                  ? Radio<String>(
                                      value: record['student_id'].toString(),
                                    )
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,

                                // FIX 6:
                                // Memberi identitas pada formulir
                                // berdasarkan mahasiswa dan versi sesi.
                                key: ValueKey(
                                  '${_session?['version']}-${record['student_id']}',
                                ),

                                // FIX 7:
                                // initialValue menggantikan value.
                                initialValue:
                                    _statuses[record['student_id']
                                        .toString()] ??
                                    '_',

                                items: [
                                  if (!finalState)
                                    const DropdownMenuItem(
                                      value: '_',
                                      child: Text('Belum Dicatat'),
                                    )
                                  else if (record['status'] == null)
                                    const DropdownMenuItem(
                                      value: '_',
                                      enabled: false,
                                      child: Text('Status final tidak sah'),
                                    ),
                                  const DropdownMenuItem(
                                    value: 'H',
                                    child: Text('Hadir'),
                                  ),
                                  const DropdownMenuItem(
                                    value: 'I',
                                    child: Text('Izin (approved)'),
                                  ),
                                  const DropdownMenuItem(
                                    value: 'S',
                                    child: Text('Sakit'),
                                  ),
                                  const DropdownMenuItem(
                                    value: 'A',
                                    child: Text('Alpa'),
                                  ),
                                ],
                                onChanged: _busy
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _statuses[record['student_id']
                                              .toString()] = value == '_'
                                              ? null
                                              : value;
                                        });
                                      },
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              if (_records.any(
                (r) =>
                    _statuses[r['student_id'].toString()] == 'A' &&
                    r['approved_permission_id'] != null,
              ))
                const Text(
                  'Izin approved tidak otomatis mengganti Alpa. '
                  'Pengampu wajib mencatat alasan saat tetap memilih Alpa.',
                ),

              // Catatan sakit atau alasan koreksi presensi.
              TextField(
                controller: _reason,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: finalState
                      ? 'Alasan koreksi'
                      : 'Catatan sakit/koreksi bila diperlukan',
                ),
              ),

              // MENYIMPAN DRAF DAN FINALISASI
              if (!finalState) ...[
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          final entries = <AttendanceJson>[];

                          for (final record in _records) {
                            final status =
                                _statuses[record['student_id'].toString()];

                            if (status == 'I' &&
                                record['approved_permission_id'] == null) {
                              setState(() {
                                _error =
                                    'Status Izin memerlukan approval '
                                    'untuk ${record['name']}.';
                              });
                              return;
                            }

                            if (status == 'S' &&
                                _reason.text.trim().length < 3) {
                              setState(() {
                                _error = 'Catatan Sakit minimal 3 karakter.';
                              });
                              return;
                            }

                            final approvedId = record['approved_permission_id'];
                            final approvedVersion =
                                record['approved_permission_version'];
                            final needsApprovalReview =
                                needsAttendancePermissionReview(record, status);
                            if (status == 'A' &&
                                approvedId != null &&
                                approvedVersion is! int) {
                              setState(
                                () => _error = 'Version izin approved belum tersedia. Muat ulang.',
                              );
                              return;
                            }
                            if (needsApprovalReview &&
                                _reason.text.trim().length < 3) {
                              setState(() {
                                _error =
                                    'Alpa dengan izin approved harus ditinjau. '
                                    'Isi alasan minimal 3 karakter.';
                              });
                              return;
                            }

                            if (status != record['status'] ||
                                needsApprovalReview) {
                              entries.add({
                                'student_id': record['student_id'],
                                'status': status,
                                if (status == 'I')
                                  'permission_request_id': approvedId,
                                if (status == 'S')
                                  'sickness_note': _reason.text.trim(),
                                if (status == 'A' && approvedId != null)
                                  ...attendanceAcknowledgementFields(
                                    record,
                                    status,
                                    _reason.text,
                                  ),
                              });
                            }
                          }

                          if (entries.isEmpty) {
                            setState(() {
                              _error = 'Belum ada status yang berubah.';
                            });
                            return;
                          }

                          if (entries.length > 50) {
                            // Tidak menghapus perubahan lainnya; setelah receipt berhasil,
                            // reload mempertahankan pilihan lokal yang tersisa.
                            setState(
                              () => _error =
                                  'Menyimpan 50 dari ${entries.length} perubahan. '
                                  'Lanjutkan batch berikutnya setelah hasil berhasil.',
                            );
                          }
                          _execute('save_batch', {
                            'entries': entries.take(50).toList(),
                          });
                        },
                  child: const Text('Simpan draf'),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _execute('finalize', {'confirm_held': true}),
                  child: const Text(
                    'Finalisasi presensi (setelah kelas selesai)',
                  ),
                ),
              ]
              // KOREKSI PRESENSI FINAL
              else ...[
                const Text(
                  'Presensi final. Pilih mahasiswa dan isi alasan untuk '
                  'koreksi status atau tinjauan izin tanpa mengubah Alpa.',
                ),
                if (attendanceEventNeedsReview(_session)) ...[
                  const Text(
                    'Revisi jadwal kelas terdeteksi. Tinjau ulang '
                    'presensi final; alasan minimal 3 karakter.',
                  ),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (_reason.text.trim().length < 3) {
                              setState(
                                () => _error = 'Isi alasan review jadwal minimal 3 karakter.',
                              );
                              return;
                            }
                            final accepted = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Tinjau revisi jadwal'),
                                content: const Text(
                                  'Status peserta tidak diubah. '
                                  'Konfirmasi ini meninjau revision event terbaru '
                                  'dan mengirim notifikasi seluruh peserta final.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Batal'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text('Konfirmasi'),
                                  ),
                                ],
                              ),
                            );
                            if (accepted == true && mounted) {
                              _execute('correct', {
                                'reason': _reason.text.trim(),
                                'entries': <AttendanceJson>[],
                                'confirm_event_review': true,
                              });
                            }
                          },
                    child: const Text('Review revisi jadwal tanpa ubah status'),
                  ),
                ],
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () {
                          final record = _records
                              .where(
                                (r) =>
                                    r['student_id'].toString() ==
                                    _correctionStudent,
                              )
                              .firstOrNull;

                          if (record == null ||
                              _reason.text.trim().length < 3) {
                            setState(() {
                              _error =
                                  'Pilih mahasiswa dan alasan koreksi '
                                  '3–500 karakter.';
                            });
                            return;
                          }

                          final status =
                              _statuses[record['student_id'].toString()];

                          // A01: Status null hanya boleh pada draf.
                          if (!isFinalAttendanceStatusAllowed(status)) {
                            setState(() {
                              _error =
                                  'Status presensi final tidak boleh kosong.';
                            });
                            return;
                          }
                          // A02: A ke A diperbolehkan untuk review izin baru,
                          // tetapi perlu ID/version izin approved dan alasan.
                          final approvedId = record['approved_permission_id'];
                          final approvedVersion =
                              record['approved_permission_version'];
                          final reviewNeeded = needsAttendancePermissionReview(
                            record,
                            status,
                          );
                          if (status == record['status'] && !reviewNeeded) {
                            setState(() {
                              _error = 'Tidak ada perubahan status atau review izin baru.';
                            });
                            return;
                          }

                          if (status == 'I' &&
                              record['approved_permission_id'] == null) {
                            setState(() {
                              _error =
                                  'Status Izin memerlukan persetujuan '
                                  'izin pada event yang sama.';
                            });
                            return;
                          }

                          if (status == 'A' &&
                              approvedId != null &&
                              approvedVersion is! int) {
                            setState(
                              () => _error = 'Version izin approved belum tersedia. Muat ulang.',
                            );
                            return;
                          }
                          if (status == 'S' && _reason.text.trim().length < 3) {
                            setState(
                              () =>
                                  _error = 'Catatan sakit minimal 3 karakter.',
                            );
                            return;
                          }

                          _execute('correct', {
                            'reason': _reason.text.trim(),
                            'entries': [
                              {
                                'student_id': record['student_id'],
                                'status': status,
                                if (status == 'I')
                                  'permission_request_id':
                                      record['approved_permission_id'],
                                if (status == 'S')
                                  'sickness_note': _reason.text.trim(),
                                if (status == 'A' && approvedId != null)
                                  ...attendanceAcknowledgementFields(
                                    record,
                                    status,
                                    _reason.text,
                                  ),
                              },
                            ],
                            if (attendanceEventNeedsReview(_session))
                              'confirm_event_review': true,
                          });
                        },
                  child: const Text('Simpan koreksi mahasiswa terpilih'),
                ),
              ],

              OutlinedButton(
                onPressed: _busy ? null : _reload,
                child: const Text('Muat roster terbaru'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
