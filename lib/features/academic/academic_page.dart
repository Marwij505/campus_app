import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import 'academic_calendar.dart';
import 'academic_equivalence_compare.dart';
import 'academic_notification.dart';
import 'academic_reference_catalog.dart';
import 'academic_repository.dart';
import 'academic_schedule.dart';
import 'academic_staff_page.dart';
import '../attendance/attendance_page.dart';
import '../attendance/attendance_repository.dart';
import 'krs_unload_guard.dart'
    if (dart.library.js_interop) 'krs_unload_guard_web.dart';

const academicDestinations = [
  'Registrasi',
  'Pembayaran',
  'KRS',
  'Jadwal Kuliah',
  'Kurikulum',
  'Ekivalensi',
  'Notifikasi',
  'Presensi',
];

String academicTitle(String destination) => switch (destination) {
  'Registrasi' => 'Registrasi Semester',
  'KRS' => 'Kartu Rencana Studi (KRS)',
  _ => destination,
};

const academicIcons = [
  Icons.how_to_reg_outlined,
  Icons.account_balance_outlined,
  Icons.edit_note,
  Icons.calendar_month_outlined,
  Icons.menu_book_outlined,
  Icons.compare_arrows,
  Icons.notifications_outlined,
  Icons.fact_check_outlined,
];

String academicStatus(dynamic status) =>
    const {
      'inactive': 'Belum aktif',
      'active': 'Aktif',
      'leave_pending': 'Cuti menunggu keputusan',
      'leave_approved': 'Cuti disetujui',
      'auto_leave': 'Cuti Otomatis',
      'draft': 'Draf',
      'submitted': 'Diajukan',
      'revision': 'Perlu revisi',
      'approved': 'Disetujui',
      'pending': 'Menunggu pembayaran',
      'review': 'Menunggu verifikasi',
      'expired': 'Kedaluwarsa',
      'failed': 'Gagal',
      'cancelled': 'Dibatalkan',
      'paid': 'Terverifikasi',
      'reconcile': 'Perlu rekonsiliasi',
      'rejected': 'Ditolak',
      'regular': 'Reguler',
      'employee': 'Karyawan',
    }[status] ??
    (status?.toString() ?? 'Belum tersedia');

class AcademicPage extends StatefulWidget {
  const AcademicPage({
    super.key,
    required this.repository,
    this.initialTab = 'Registrasi',
    this.initialPeriod,
    this.onLogout,
    this.onOpenPermissions,
    this.onOpenChat,
  });
  final AcademicRepository repository;
  final String initialTab;
  final String? initialPeriod;
  final VoidCallback? onLogout;
  final VoidCallback? onOpenPermissions;
  final VoidCallback? onOpenChat;
  @override
  State<AcademicPage> createState() => _AcademicPageState();
}

class _AcademicPageState extends State<AcademicPage>
    with WidgetsBindingObserver {
  AcademicSnapshot? _snapshot;
  String? _period, _error;
  late String _tab;
  String _scheduleTab = 'Harian';
  bool _busy = false, _loading = true;
  bool _exporting = false;
  int _request = 0;
  final _selected = <String>{};
  final _savedSelection = <String>{};
  String? _draftPeriod, _draftStatus;
  int _draftVersion = 0, _periodChoice = 0;
  bool _conflict = false, _confirming = false, _allowExit = false;
  bool get _dirty => !setEquals(_selected, _savedSelection);
  bool get _pendingDraft => _dirty || _conflict;
  final _requestKeys = <String, String>{};
  Timer? _timer;
  final _unloadGuard = KrsUnloadGuard();
  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _period = widget.initialPeriod;
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_busy && !_loading) _load(silent: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) _load();
  }

  @override
  void dispose() {
    _unloadGuard.dispose();
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _acceptDraft(AcademicSnapshot s) {
    _draftPeriod = s.periodId;
    _draftVersion = s.krs['version'] as int? ?? 0;
    _draftStatus = s.krs['status'] as String?;
    _savedSelection
      ..clear()
      ..addAll((s.data['krs_items'] as List? ?? []).cast<String>());
    _selected
      ..clear()
      ..addAll(_savedSelection);
    _conflict = false;
  }

  Future<bool> _confirmDiscard() async {
    if (!_pendingDraft) return true;
    if (_confirming) return false;
    _confirming = true;
    try {
      return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Perubahan KRS belum disimpan'),
              content: const Text(
                'Pilihan lokal atau konflik KRS belum diselesaikan. Buang perubahan dan lanjutkan?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Tetap di sini'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Buang perubahan'),
                ),
              ],
            ),
          ) ==
          true;
    } finally {
      _confirming = false;
    }
  }

  Future<bool> _changePeriod(String period) async {
    if (_busy || !await _confirmDiscard() || !mounted) {
      if (mounted) setState(() => _periodChoice++);
      return false;
    }
    await _load(targetPeriod: period, discardDraft: true);
    return mounted && _error == null && _snapshot?.periodId == period;
  }

  Future<void> _load({
    bool silent = false,
    bool discardDraft = false,
    bool preserveDraft = false,
    String? targetPeriod,
  }) async {
    final request = ++_request;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      // Pin a dirty draft to its original period, including across semester rollover.
      final s = await widget.repository.snapshot(
        targetPeriod ?? (_pendingDraft ? _draftPeriod : _period),
      );
      if (!mounted || request != _request) return;
      setState(() {
        _snapshot = s;
        _error = null;
        if (!discardDraft && (_pendingDraft || preserveDraft)) {
          final remoteItems = (s.data['krs_items'] as List? ?? [])
              .cast<String>()
              .toSet();
          _conflict =
              _conflict ||
              s.periodId != _draftPeriod ||
              (s.krs['version'] ?? 0) != _draftVersion ||
              s.krs['status'] != _draftStatus ||
              !setEquals(remoteItems, _savedSelection);
        } else {
          _acceptDraft(s);
        }
        if (targetPeriod != null) _period = targetPeriod;
      });
    } catch (e) {
      if (mounted && request == _request) {
        setState(
          () => _error = e is AcademicException
              ? e.message
              : 'Gagal memuat data. Coba lagi.',
        );
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _saveKrs({required bool submit}) async {
    final s = _snapshot;
    if (_busy || _loading || _conflict || s == null || !s.canEditKrs) return;
    final period = _draftPeriod!;
    final selected = Set<String>.of(_selected);
    var version = _draftVersion;
    setState(() => _busy = true);
    ++_request; // Ignore refreshes started before this write.
    try {
      if (_dirty || s.krs.isEmpty) {
        await widget.repository.command('save_krs', period, {
          'version': version,
          'offering_ids': selected.toList(),
        });
        if (!mounted) return;
        final saved = await widget.repository.snapshot(period);
        if (!mounted) return;
        // A different device may write between save and read; never borrow its version.
        if (saved.periodId != period ||
            saved.krs['version'] != version + 1 ||
            saved.krs['status'] != 'draft' ||
            !setEquals(
              selected,
              (saved.data['krs_items'] as List? ?? []).cast<String>().toSet(),
            )) {
          setState(() {
            _snapshot = saved;
            _conflict = true;
          });
          throw const AcademicException(
            'KRS berubah saat disimpan. Tinjau data server sebelum melanjutkan.',
          );
        }
        setState(() {
          _snapshot = saved;
          _acceptDraft(saved);
        });
        version = _draftVersion;
      }
      if (submit) {
        await widget.repository.command('submit_krs', period, {
          'version': version,
        });
        if (!mounted) return;
        // This submission is acknowledged; the next snapshot is the canonical state.
        await _load(silent: true, discardDraft: true, targetPeriod: period);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AcademicException ? e.message : 'Hasil KRS belum pasti. Muat ulang dan periksa sebelum mengulang.',
            ),
          ),
        );
        await _load(silent: true, preserveDraft: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(String action, Json data, {String? period}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.repository.command(
        action,
        period ?? _snapshot!.periodId!,
        data,
      );
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AcademicException
                  ? e.message
                  : 'Hasil belum pasti. Cek status sebelum mengulang.',
            ),
          ),
        );
        await _load(silent: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _text(String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLength: 1000,
          minLines: 2,
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().length >= 3) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    // Dialog route may still be animating; defer disposal until its fields unmount.
    Future<void>.delayed(const Duration(seconds: 1), controller.dispose);
    return result;
  }

  Widget _card(String title, List<Widget> content) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTheme.sectionTitle),
          const SizedBox(height: 12),
          ...content,
        ],
      ),
    ),
  );
  Widget _button(String label, VoidCallback onTap, {bool enabled = true}) =>
      Padding(
        padding: const EdgeInsets.only(right: 8, bottom: 8),
        child: OutlinedButton(
          onPressed: !_busy && enabled ? onTap : null,
          child: Text(label),
        ),
      );
  Widget _deadline(String id, String title, dynamic due) {
    if (due == null) return const SizedBox.shrink();
    final time = DateTime.parse(due.toString());
    final remaining = time.difference(_snapshot!.now);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(
        '${academicTime(due)}\n${remaining.isNegative || remaining == Duration.zero ? 'Tenggat terlewat' : 'Sisa ${remaining.inDays} hari ${remaining.inHours % 24} jam'}',
      ),
      trailing: remaining > Duration.zero
          ? IconButton(
              tooltip: 'Tambah ke Kalender',
              icon: const Icon(Icons.event_available),
              onPressed: () => _export(
                AcademicCalendarEvent(
                  id: id,
                  title: title,
                  start: time,
                  end: time.add(const Duration(minutes: 15)),
                ),
              ),
            )
          : null,
    );
  }

  Future<void> _export(AcademicCalendarEvent event) async {
    if (_exporting) return;
    _exporting = true;
    Future<void> validate() async {
      // Revalidate ownership/session and latest relevance before any external export.
      final fresh = await widget.repository.snapshot(_snapshot!.periodId);
      final match = fresh.events.where((e) => e['id'] == event.id).firstOrNull;
      final deadline = [
        'bill-',
        'registration-',
        'first-',
        'krs-',
      ].any(event.id.startsWith);
      if (!deadline && match == null) {
        throw const AcademicException(
          'Acara tidak lagi tersedia untuk akun ini.',
        );
      }
      if (match != null &&
          (match['cancelled'] == true || match['revision'] != event.revision)) {
        throw const AcademicException(
          'Jadwal berubah. Muat ulang sebelum mengekspor.',
        );
      }
      if (match != null) {
        final current = AcademicCalendarEvent.meeting(match);
        if (current.start != event.start ||
            current.end != event.end ||
            current.title != event.title ||
            current.description != event.description) {
          throw const AcademicException(
            'Jadwal berubah. Muat ulang sebelum mengekspor.',
          );
        }
      }
      final installment = [
        for (final v in fresh.invoices.where((v) => v['cancelled'] != true))
          ...rows(v['installments']),
      ].where((i) => 'bill-${i['id']}' == event.id).firstOrNull;
      if (event.id.startsWith('bill-') &&
          (installment == null || installment['paid'] == true)) {
        throw const AcademicException(
          'Tagihan selesai atau dibatalkan. Hapus pengingat lama.',
        );
      }
      if ((event.id.startsWith('first-') &&
              fresh.registration['initial_paid_at'] != null) ||
          (event.id.startsWith('krs-') && fresh.krs['status'] == 'approved') ||
          (event.id.startsWith('registration-') &&
              fresh.registration['status'] == 'active') ||
          (deadline &&
              [
                'leave_approved',
                'auto_leave',
                'leave_pending',
              ].contains(fresh.registration['status']))) {
        throw const AcademicException(
          'Tenggat tidak lagi memerlukan tindakan. Hapus salinan kalender lama.',
        );
      }
      if (!event.start.isAfter(fresh.now)) {
        throw const AcademicException('Acara sudah lewat.');
      }
    }

    try {
      await validate();
      if (!mounted) return;
      await addAcademicCalendar(context, event, validate: validate);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AcademicException
                  ? e.message
                  : 'Kalender tidak dapat dibuka. Coba lagi.',
            ),
          ),
        );
      }
    } finally {
      _exporting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    _unloadGuard.enabled = _pendingDraft || _busy;
    return PopScope<Object?>(
      canPop: _allowExit || (!_pendingDraft && !_busy),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _busy || !await _confirmDiscard() || !mounted) return;
        setState(() => _allowExit = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop(result);
        });
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: MediaQuery.textScalerOf(context)
              .scale(40)
              .clamp(56, 96)
              .toDouble(),
          title: Text(
            _snapshot?.data['staff'] == true
                ? 'Panel akademik'
                : academicTitle(_tab),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            // Presensi dibuka melalui RPC dengan guard server; tidak mengubah KRS.
            if (widget.repository is SupabaseAcademicRepository)
              IconButton(
                tooltip: 'Presensi simulasi',
                icon: const Icon(Icons.fact_check_outlined),
                onPressed: _busy
                    ? null
                    : () async {
                        // Pastikan perubahan formulir telah dikonfirmasi.
                        final confirmed = await _confirmDiscard();

                        // BuildContext harus masih aktif setelah proses async.
                        if (!confirmed || !context.mounted) {
                          return;
                        }

                        final client =
                            (widget.repository as SupabaseAcademicRepository)
                                .client;

                        // Membuka halaman presensi tanpa mengubah KRS.
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => AttendancePage(
                              client: client,
                              period: _snapshot?.periodId ?? '2026-1',
                            ),
                          ),
                        );
                      },
              ),
            if (widget.onOpenChat != null)
              IconButton(
                tooltip: 'Smart Chatbot',
                icon: const Icon(Icons.chat_bubble_outline),
                onPressed: _busy
                    ? null
                    : () async {
                        if (await _confirmDiscard() && mounted) {
                          widget.onOpenChat!();
                        }
                      },
              ),
            if (widget.onOpenPermissions != null)
              IconButton(
                tooltip: 'Surat Izin Online',
                icon: const Icon(Icons.assignment_outlined),
                onPressed: _busy
                    ? null
                    : () async {
                        if (await _confirmDiscard() && mounted) {
                          widget.onOpenPermissions!();
                        }
                      },
              ),
            if (widget.onLogout != null)
              IconButton(
                tooltip: 'Keluar',
                onPressed: _busy
                    ? null
                    : () async {
                        if (await _confirmDiscard() && mounted) {
                          widget.onLogout!();
                        }
                      },
                icon: const Icon(Icons.logout),
              ),
            IconButton(
              tooltip: 'Cek status / muat ulang',
              onPressed: _busy ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: CampusPageBody(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.contentWidth,
              ),
              child: ListView(
                padding: AppTheme.pagePadding,
                children: [
                  if (_busy || _loading) const LinearProgressIndicator(),
                  if (_error != null)
                    _card('Data gagal dimuat', [
                      StatusMessage(message: _error!),
                      _button('Coba lagi', _load),
                    ]),
                  if (!_loading && _error == null && _snapshot != null)
                    ..._content(_snapshot!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AcademicSnapshot s) => [
    if (s.demo)
      _card('SIMULASI — Kurikulum 2026', [
        Text(
          '${s.clockLabel}: ${academicTime(s.data['server_now'])}. Pembayaran dan realisasi demo bukan data resmi.',
        ),
      ]),
    if (rows(s.data['periods']).isNotEmpty)
      DropdownButtonFormField<String>(
        isExpanded: true,
        key: ValueKey('period-${s.periodId}-$_periodChoice'),
        initialValue: s.periodId,
        decoration: const InputDecoration(
          labelText: 'Periode akademik / riwayat',
        ),
        items: [
          for (final p in rows(s.data['periods']))
            DropdownMenuItem(value: p['id'] as String, child: Text(p['label'])),
        ],
        onChanged: _busy
            ? null
            : (p) {
                if (p != null) _changePeriod(p);
              },
      ),
    const SizedBox(height: 16),
    Text(s.stage, style: AppTheme.sectionTitle),
    if (s.registration.isNotEmpty)
      Text(
        'Semester ${s.registration['semester']} · Angkatan ${s.registration['entry_year']} · ${s.registration['campus']}',
      ),
    const SizedBox(height: 16),
    if (s.registration.isNotEmpty)
      CampusSectionNavigation(
        selected: _tab,
        enabled: !_busy,
        onSelected: (tab) => setState(() => _tab = tab),
        items: [
          for (var i = 0; i < academicDestinations.length; i++)
            (
              academicDestinations[i],
              academicDestinations[i] == 'Notifikasi'
                  ? 'Notifikasi (${s.unread})'
                  : academicDestinations[i],
              academicIcons[i],
            ),
        ],
      ),
    const SizedBox(height: 20),
    for (final alert in s.alerts)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(alert, style: const TextStyle(color: AppTheme.red)),
      ),
    if (s.periodId != null && (s.data['permissions'] as List? ?? []).isNotEmpty)
      _button(
        'Panel petugas berwenang',
        () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => AcademicStaffPage(
              repository: widget.repository,
              period: s.periodId!,
            ),
          ),
        ),
      ),
    if (s.periodId != null && s.registration.isNotEmpty)
      ...switch (_tab) {
        'Registrasi' => _registration(s),
        'Pembayaran' => _payments(s),
        'KRS' => _krs(s),
        'Jadwal Kuliah' => _schedule(s),
        'Kurikulum' =>
          widget.repository is SupabaseAcademicRepository
              ? [
                  AcademicReferenceCatalog(
                    key: const ValueKey('reference-catalog'),
                    activeYear:
                        int.tryParse('${s.registration['curriculum'] ?? ''}') ??
                        2026,
                    load: (year) =>
                        (widget.repository as SupabaseAcademicRepository)
                            .referenceCatalog(year),
                  ),
                  const SizedBox(height: 16),
                  ExpansionTile(
                    title: const Text('Lihat kurikulum operasional mahasiswa'),
                    subtitle: const Text(
                      'Data semester aktif dan KRS tetap menggunakan sistem lama.',
                    ),
                    children: _curriculum(s),
                  ),
                ]
              : _curriculum(s),
        'Presensi' => [
          const Text(
            'Presensi SIMULASI: data sungguhan di Supabase, bukan presensi resmi universitas.',
          ),
          if (widget.repository is SupabaseAcademicRepository)
            _button(
              'Buka presensi',
              () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AttendancePage(
                    client: (widget.repository as SupabaseAcademicRepository)
                        .client,
                    period: s.periodId ?? '2026-1',
                  ),
                ),
              ),
            ),
        ],
        'Ekivalensi' =>
          widget.repository is SupabaseAcademicRepository
              ? [
                  AcademicEquivalenceCompare(
                    key: const ValueKey('equivalence-compare'),
                    activeYear:
                        int.tryParse('${s.registration['curriculum'] ?? ''}') ??
                        2026,
                    load: (year) =>
                        (widget.repository as SupabaseAcademicRepository)
                            .referenceCatalog(year),
                    personalEquivalences: rows(s.data['equivalences']),
                  ),
                ]
              : [
                  _card('Ekivalensi', [
                    Text(
                      rows(s.data['equivalences']).isEmpty
                          ? 'Belum ada ekivalensi'
                          : rows(s.data['equivalences'])
                                .map(
                                  (e) =>
                                      '${e['source_course']} → ${e['target_course']}: ${e['decision']}',
                                )
                                .join('\n'),
                    ),
                  ]),
                ],
        _ => _notifications(s),
      },
  ];

  List<Widget> _registration(AcademicSnapshot s) => [
    _card('Registrasi semester', [
      _statusBadge(
        academicStatus(s.registration['status']),
        success: s.registration['status'] == 'active',
        attention: [
          'auto_leave',
          'leave_pending',
        ].contains(s.registration['status']),
      ),
      _facts([
        ('Semester', '${s.registration['semester'] ?? '—'}'),
        (
          'Tahun akademik / periode',
          '${s.period['label'] ?? 'Belum tersedia'}',
        ),
        ('Jalur', academicStatus(s.registration['track'])),
      ]),
      const Text('Tahapan registrasi', style: AppTheme.sectionTitle),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final step in [
            ('Pilih jalur', s.registration['track'] != null),
            (
              'Pembayaran terverifikasi',
              s.registration['initial_paid_at'] != null,
            ),
            ('Semester aktif', s.registration['status'] == 'active'),
          ])
            Chip(
              avatar: Icon(
                step.$2
                    ? Icons.check_circle_outline
                    : Icons.radio_button_unchecked,
                size: 18,
                color: AppTheme.blue,
              ),
              label: Text(step.$1),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (s.registration['reason'] != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('Keterangan: ${s.registration['reason']}'),
        ),
      Text('Pembukaan: ${academicTime(s.period['registration_opens'])}'),
      _deadline(
        'registration-${s.periodId}',
        'Tenggat registrasi',
        s.period['registration_closes'],
      ),
      if (s.registration['initial_paid_at'] == null)
        _deadline(
          'first-${s.periodId}',
          'Tenggat pembayaran pertama',
          s.registration['first_due'],
        ),
      if (s.needsAcademicRegistrationReview)
        const Text(
          'Registrasi otomatis belum tersedia: jangka waktu pembayaran satu bulan tidak muat sebelum penutupan registrasi/KRS. Hubungi petugas akademik.',
        ),
      if (s.personalDeadlineAfterAcademicClose &&
          s.registration['initial_paid_at'] == null)
        const Text(
          'Tenggat pembayaran lama melewati batas akademik. Jadwal pembayaran tidak dipersingkat, tetapi KRS tidak otomatis diperpanjang. Hubungi petugas akademik.',
        ),
    ]),
    _card('Pilihan registrasi', [
      const Text(
        'Reguler/Karyawan menentukan tagihan dan penawaran kelas. Cuti memerlukan keputusan petugas; tidak menerbitkan tagihan kuliah baru.',
      ),
      const SizedBox(height: 12),
      Wrap(
        children: [
          _button(
            'Pilih Reguler',
            () => _act('register', {'track': 'regular'}),
            enabled: s.canRegister && s.registration['initial_paid_at'] == null,
          ),
          _button(
            'Pilih Karyawan',
            () => _act('register', {'track': 'employee'}),
            enabled: s.canRegister && s.registration['initial_paid_at'] == null,
          ),
          _button(
            'Ajukan Cuti',
            () async {
              final reason = await _text('Alasan cuti semester');
              if (reason != null) _act('request_leave', {'reason': reason});
            },
            enabled:
                s.canRequestLeave &&
                s.registration['leave_eligible'] == true &&
                s.registration['initial_paid_at'] == null,
          ),
          _button(
            'Lihat pembayaran',
            () => setState(() => _tab = 'Pembayaran'),
          ),
        ],
      ),
      if (!s.canRegister || s.registration['initial_paid_at'] != null)
        const Text(
          'Pilihan mengikuti status dan jendela registrasi server. Jika terkunci, hubungi petugas akademik.',
        ),
    ]),
    _card('Riwayat cuti semester', [
      if (rows(s.data['leave_requests']).isEmpty)
        const Text('Belum ada pengajuan cuti pada periode ini.'),
      for (final leave in rows(s.data['leave_requests']))
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(academicStatus(leave['status'])),
          subtitle: Text(
            '${leave['reason']}\n${leave['decision_reason'] ?? 'Menunggu petugas akademik'}',
          ),
        ),
    ]),
  ];

  String _money(dynamic value) {
    if (value == null) return '—';
    final parts = value.toString().split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp$whole${parts.length > 1 && parts[1] != '0' ? ',${parts[1]}' : ''}';
  }

  Widget _statusBadge(
    String label, {
    bool success = false,
    bool attention = false,
  }) {
    final color = success
        ? const Color(0xFF08773C)
        : attention
        ? AppTheme.red
        : AppTheme.blue;
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Chip(
          avatar: Icon(
            success
                ? Icons.check_circle_outline
                : attention
                ? Icons.info_outline
                : Icons.schedule,
            size: 18,
            color: color,
          ),
          label: Text(label, style: TextStyle(color: color)),
          side: BorderSide(color: color),
          backgroundColor: color.withValues(alpha: .07),
        ),
      ),
    );
  }

  Widget _facts(List<(String, String)> facts) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final columns =
            (bounds.maxWidth /
                    (180 * MediaQuery.textScalerOf(context).scale(1)))
                .floor()
                .clamp(1, 3);
        final width = (bounds.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final fact in facts)
              SizedBox(
                width: width,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  color: AppTheme.paper,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fact.$1,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(fact.$2, style: AppTheme.sectionTitle),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  List<Widget> _payments(AcademicSnapshot s) => [
    _card('Pembayaran simulasi', [
      Text(
        '${s.period['label'] ?? ''} · Semester ${s.registration['semester'] ?? '—'}',
        style: AppTheme.sectionTitle,
      ),
      const SizedBox(height: 12),
      if (s.data['tuition'] != null)
        Text(
          'Semester ${s.registration['semester']}: ${_money(s.data['tuition']['semester_fee'])}. '
          'Semester 1–8: Rp17.500.000/semester (total Rp140.000.000). '
          'Semester 9+: Rp10.000.000/semester. Pembagian rata sesuai konfigurasi pengguna; rincian resmi kampus belum tersedia.',
        ),
      const Text(
        'Tidak ada transfer nyata. Biaya kanal Rp0. Bukti BCA menunggu verifikasi petugas. QR demo tidak memindahkan uang.',
      ),
    ]),
    _card('Skema pembayaran', [
      const Text(
        'Pembayaran penuh atau cicilan 1×, 3×, dan 6× mengikuti nominal serta tenggat dari server.',
      ),
      const SizedBox(height: 12),
      if (s.registration['initial_paid_at'] == null)
        Wrap(
          children: [
            for (final n in [1, 3, 6])
              _button(
                n == 1 ? 'Bayar penuh 1×' : 'Cicilan $n×',
                () => _previewPlan(n),
                enabled: s.canRegister && s.registration['track'] != null,
              ),
          ],
        ),
      const Text(
        'Pilih skema untuk meninjau nominal dan tenggat sebelum membuat transaksi.',
      ),
      if (s.registration['initial_paid_at'] != null)
        const Text(
          'Pembayaran pertama telah terverifikasi. Skema tidak dapat diubah dari halaman ini.',
        ),
    ]),
    if (s.invoices.isEmpty)
      _card('Belum ada tagihan', [
        const Text(
          'Pilih jalur registrasi dan skema bayar saat jendela dibuka.',
        ),
      ]),
    for (final invoice in s.invoices)
      _card('Tagihan semester · ${invoice['plan']}×', [
        _statusBadge(
          invoice['cancelled'] == true
              ? 'Dibatalkan'
              : invoice['paid'] == invoice['principal']
              ? 'Lunas'
              : invoice['paid'] > 0
              ? 'Dicicil — masih ada sisa'
              : 'Belum dibayar',
          success:
              invoice['cancelled'] != true &&
              invoice['paid'] == invoice['principal'],
          attention: invoice['cancelled'] == true,
        ),
        _facts([
          ('Pokok tagihan', _money(invoice['principal'])),
          ('Terbayar', _money(invoice['paid'])),
          (
            invoice['cancelled'] == true
                ? 'Sisa nominal dibatalkan'
                : 'Sisa kewajiban',
            _money(invoice['principal'] - invoice['paid']),
          ),
        ]),
        const Text('Rincian cicilan', style: AppTheme.sectionTitle),
        const SizedBox(height: 12),
        for (final installment in rows(invoice['installments'])) ...[
          Text(
            'Pembayaran ${installment['ordinal']}: ${_money(installment['amount'])}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          _statusBadge(
            installment['paid'] == true
                ? 'Terverifikasi'
                : invoice['cancelled'] == true
                ? 'Dibatalkan'
                : DateTime.parse(installment['due_at']).isAfter(s.now)
                ? 'Belum dibayar'
                : 'Tertunggak',
            success: installment['paid'] == true,
            attention:
                installment['paid'] != true &&
                (invoice['cancelled'] == true ||
                    !DateTime.parse(installment['due_at']).isAfter(s.now)),
          ),
          if (installment['paid'] == true || invoice['cancelled'] == true)
            Text('Tenggat: ${academicTime(installment['due_at'])}'),
          if (installment['paid'] != true && invoice['cancelled'] != true) ...[
            _deadline(
              'bill-${installment['id']}',
              'Tenggat pembayaran',
              installment['due_at'],
            ),
            Wrap(
              children: [
                for (final channel in ['qris', 'bca'])
                  _button(
                    'Pilih ${channel.toUpperCase()}',
                    () => _createPayment(s, installment, channel),
                    enabled:
                        ![
                          'auto_leave',
                          'leave_pending',
                          'leave_approved',
                        ].contains(s.registration['status']) &&
                        (channel != 'qris' ||
                            installment['amount'] <= 10000000),
                  ),
              ],
            ),
          ],
          const Divider(),
        ],
      ]),
    const Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Text('Riwayat transaksi', style: AppTheme.sectionTitle),
    ),
    if (rows(s.data['payments']).isEmpty)
      _card('Belum ada transaksi', [
        const Text(
          'Transaksi akan muncul setelah kamu memilih tagihan dan mengonfirmasi kanal simulasi.',
        ),
      ]),
    for (final p in rows(s.data['payments']))
      _card('Transaksi ${(p['channel'] as String).toUpperCase()} · simulasi', [
        _statusBadge(
          academicStatus(p['status']),
          success: p['status'] == 'paid',
          attention: [
            'failed',
            'rejected',
            'expired',
            'cancelled',
            'reconcile',
          ].contains(p['status']),
        ),
        _facts([
          ('Nominal transaksi', _money(p['amount'])),
          ('Kedaluwarsa', academicTime(p['expires_at'])),
        ]),
        SelectableText('Referensi transaksi: ${p['id']}'),
        const SizedBox(height: 12),
        if (p['verification_reason'] != null)
          Text('Hasil verifikasi: ${p['verification_reason']}'),
        if (p['channel'] == 'bca')
          SelectableText(
            'Penerima demo: ${s.data['payment_instructions']?['recipient'] ?? 'Belum tersedia'}\nRekening/VA demo: ${s.data['payment_instructions']?['account'] ?? 'Belum tersedia'}',
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            p['channel'] == 'bca'
                ? 'Jangan transfer uang nyata. Untuk simulasi, kirim referensi bukti melalui tombol di bawah; status mengikuti verifikasi petugas.'
                : 'QR khusus simulasi. Jangan gunakan aplikasi bank untuk membayar. Gunakan Cek status untuk membaca hasil dari server.',
          ),
        ),
        if (p['qr_payload'] != null && p['status'] == 'pending')
          Center(
            child: Semantics(
              key: ValueKey('payment-qr-${p['id']}'),
              label: 'QR simulasi tidak dapat membayar',
              child: LayoutBuilder(
                builder: (context, bounds) => Center(
                  child: SizedBox.square(
                    dimension: min(220, bounds.maxWidth),
                    child: CustomPaint(painter: _DemoQr(p['qr_payload'])),
                  ),
                ),
              ),
            ),
          ),
        Wrap(
          children: [
            if (p['qr_payload'] != null && p['status'] == 'pending')
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'QR DEMO · TANPA PEMBAYARAN NYATA',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            _button('Cek status', _load),
            if (p['channel'] == 'bca' &&
                ['pending', 'review'].contains(p['status']))
              _button('Kirim referensi bukti', () async {
                final reference = await _text('Referensi transfer simulasi');
                if (reference != null) {
                  _act('submit_evidence', {
                    'id': p['id'],
                    'reference': reference,
                  });
                }
              }),
            if (p['status'] == 'pending')
              _button(
                'Batalkan transaksi',
                () => _act('cancel_payment', {'id': p['id']}),
              ),
            if (p['status'] == 'pending' && p['channel'] == 'qris' && s.demo)
              _button(
                'Simulasikan gagal',
                () => _act('fail_payment', {'id': p['id']}),
              ),
          ],
        ),
      ]),
  ];

  Future<void> _previewPlan(int count) async {
    if (_busy) return;
    setState(() => _busy = true);
    Json? preview;
    try {
      preview = await widget.repository.command(
        'preview_plan',
        _snapshot!.periodId!,
        {'count': count},
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AcademicException
                  ? e.message
                  : 'Pratinjau gagal. Coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (preview == null || !mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tinjau skema $count×'),
        content: SingleChildScrollView(
          child: Text(
            'Pokok ${_money(preview!['principal'])} · Biaya kanal ${_money(preview['fee'])}\n\n'
            '${rows(preview['installments']).map((i) => '${i['ordinal']}. ${_money(i['amount'])}\nTenggat: ${academicTime(i['due_at'])}').join('\n\n')}\n\n'
            'Pembayaran pertama termasuk dalam jumlah cicilan. Tagihan diterbitkan setelah konfirmasi.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Konfirmasi skema'),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) await _act('plan', {'count': count});
  }

  Future<void> _createPayment(
    AcademicSnapshot s,
    Json installment,
    String channel,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi transaksi simulasi'),
        content: SingleChildScrollView(
          child: Text(
            '${s.period['label']}\nPembayaran ${installment['ordinal']} · ${channel.toUpperCase()}\nPokok ${_money(installment['amount'])} · Biaya kanal Rp0\nTenggat ${academicTime(installment['due_at'])}\nTidak memindahkan uang.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buat transaksi'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final key = '${installment['id']}:$channel';
    // Keep idempotency key after network uncertainty; reset only after authoritative final status.
    final current = rows(_snapshot!.data['payments'])
        .where((p) => p['request_key'] == _requestKeys[key])
        .firstOrNull;
    if (current != null && !['pending', 'review'].contains(current['status'])) {
      _requestKeys.remove(key);
    }
    final request = _requestKeys.putIfAbsent(key, () {
      final random = Random.secure();
      final bytes = List.generate(16, (_) => random.nextInt(256));
      bytes[6] = (bytes[6] & 15) | 64;
      bytes[8] = (bytes[8] & 63) | 128;
      final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
    });
    await _act('create_payment', {
      'installment_id': installment['id'],
      'channel': channel,
      'request_key': request,
    });
  }

  List<Widget> _krs(AcademicSnapshot s) {
    final courses = {for (final c in rows(s.data['courses'])) c['code']: c};
    final offerings = rows(s.data['offerings']);
    final credits = offerings
        .where((o) => _selected.contains(o['id']))
        .fold<int>(
          0,
          (n, o) => n + (courses[o['course_code']]!['credits'] as int),
        );
    return [
      _card('Kartu Rencana Studi', [
        if (_pendingDraft) ...[
          StatusMessage(
            message: _conflict
                ? 'Konflik KRS: data server berubah. Pilihan lokal dipertahankan; muat versi server sebelum menyimpan atau mengajukan.'
                : 'Perubahan KRS belum disimpan. Refresh tetap mempertahankan pilihan. Ajukan KRS akan menyimpan pilihan ini terlebih dahulu.',
          ),
          _button('Buang perubahan dan muat server', () async {
            if (await _confirmDiscard() && mounted) {
              await _load(discardDraft: true, targetPeriod: _draftPeriod);
            }
          }),
        ],
        _statusBadge(
          academicStatus(s.krs['status']),
          success: s.krs['status'] == 'approved',
          attention: _conflict || s.krs['status'] == 'revision',
        ),
        Text(
          '${s.period['label'] ?? ''} · Semester ${s.registration['semester'] ?? '—'}',
        ),
        const SizedBox(height: 12),
        _facts([
          ('SKS dipilih', '$credits SKS'),
          ('Jumlah mata kuliah', '${_selected.length} mata kuliah'),
          ('Batas SKS', '${s.period['max_credits']} SKS'),
        ]),
        const Text('Tahapan KRS', style: AppTheme.sectionTitle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final step in [
              (
                'Aktivasi',
                s.registration['status'] == 'active' &&
                    s.registration['initial_paid_at'] != null,
              ),
              ('Pemilihan', _selected.isNotEmpty),
              (
                'Pengajuan',
                ['submitted', 'approved'].contains(s.krs['status']),
              ),
              ('Pengesahan', s.krs['status'] == 'approved'),
            ])
              Chip(
                avatar: Icon(
                  step.$2
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: AppTheme.blue,
                ),
                label: Text(step.$1),
              ),
          ],
        ),
        if (s.krs['reason'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('Catatan validator: ${s.krs['reason']}'),
          ),
        _deadline('krs-${s.periodId}', 'Tenggat KRS', s.period['krs_closes']),
        if (!s.canEditKrs)
          const Text(
            'Perubahan hanya saat semester aktif, pembayaran pertama terverifikasi, dan jendela KRS terbuka. KRS sah tetap dapat dibaca.',
          ),
        if (s.krs['status'] == 'submitted' || s.krs['status'] == 'approved')
          const Text(
            'Revisi atau pembatalan KRS yang sudah diajukan memerlukan prosedur petugas akademik.',
          ),
      ]),
      _card('Mata kuliah dan kelas', [
        if (offerings.isEmpty)
          const Text('Penawaran tersedia setelah pilihan jalur registrasi.'),
        for (final o in offerings)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _selected.contains(o['id']),
            onChanged: s.canEditKrs && !_busy
                ? (value) => setState(() {
                    if (value == true) {
                      _selected.add(o['id']);
                    } else {
                      _selected.remove(o['id']);
                    }
                  })
                : null,
            title: Text(
              '${o['course_code']} · ${courses[o['course_code']]?['name']} · ${courses[o['course_code']]?['credits']} SKS',
              style: const TextStyle(color: AppTheme.ink, fontSize: 12),
            ),
            subtitle: Text(
              'Kelas: ${o['class_code']}\nDosen: ${o['lecturer']}\nRuang: ${o['room']}\n${rows(o['slots']).map((slot) => '${_day(slot['weekday'])} ${slot['starts']}–${slot['ends']} (${slot['kind']})').join('\n')}',
              style: const TextStyle(color: AppTheme.muted, fontSize: 11),
            ),
          ),
        const Divider(height: 24),
        Wrap(
          children: [
            _button(
              'Simpan draf',
              () => _saveKrs(submit: false),
              enabled: s.canEditKrs && !_conflict,
            ),
            _button(
              'Ajukan KRS',
              () => _saveKrs(submit: true),
              enabled: s.canEditKrs && !_conflict && _selected.isNotEmpty,
            ),
          ],
        ),
        const Text(
          'Satu mata kuliah agama per kelompok. Jadwal pribadi terbentuk setelah pengesahan validator.',
        ),
      ]),
    ];
  }

  String _day(int day) =>
      ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'][day - 1];

  List<Widget> _schedule(AcademicSnapshot s) {
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in ['Mingguan', 'Harian', 'UTS/UAS', 'Kalender'])
            ChoiceChip(
              label: Text(t),
              selected: _scheduleTab == t,
              onSelected: (_) => setState(() => _scheduleTab = t),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (!s.liveSchedule)
        Text(
          '${s.stage}. Jadwal periode terpilih ditampilkan sebagai rencana/riwayat.',
        ),
      AcademicScheduleView(
        key: ValueKey(s.periodId),
        snapshot: s,
        view: _scheduleTab,
        onExport: (event) => _export(AcademicCalendarEvent.meeting(event)),
      ),
      const Text(
        'Realisasi pertemuan berbeda dari presensi pribadi. Salinan kalender eksternal tidak diperbarui otomatis.',
      ),
    ];
  }

  List<Widget> _curriculum(AcademicSnapshot s) {
    final courses = rows(s.data['courses']);
    final semesters = courses.map((c) => c['semester'] as int).toSet().toList()
      ..sort();
    num credits(Iterable<Json> values) =>
        values.fold<num>(0, (sum, c) => sum + (c['credits'] as num));
    return [
      _card('Kurikulum ${s.registration['curriculum'] ?? '—'}', [
        _facts([
          ('Mata kuliah tersedia', '${courses.length} mata kuliah'),
          ('Semester tersedia', '${semesters.length} semester'),
          ('SKS katalog', '${credits(courses)} SKS'),
        ]),
        const Text(
          'Total katalog mencakup pilihan dan alternatif agama, bukan jumlah SKS yang diambil. Pilih satu mata kuliah agama sesuai ketentuan; mata kuliah pilihan tidak ditambahkan otomatis.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Acuan struktur: Ekivalensi 2026.pdf. Daftar ini bukan riwayat ekivalensi mahasiswa.',
          style: TextStyle(fontSize: 11, color: AppTheme.muted),
        ),
        if (courses.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Data kurikulum belum tersedia.'),
          ),
      ]),
      for (final semester in semesters)
        _card('Semester $semester', [
          Text(
            '${credits(courses.where((c) => c['semester'] == semester))} SKS tercantum · termasuk pilihan/alternatif',
            style: const TextStyle(color: AppTheme.muted, fontSize: 11),
          ),
          const SizedBox(height: 12),
          for (final c in courses.where((c) => c['semester'] == semester))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                color: AppTheme.paper,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${c['code']} · ${c['name']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text('${c['credits']} SKS')),
                        Chip(
                          label: Text(
                            c['required'] == true ? 'Wajib' : 'Pilihan',
                          ),
                        ),
                      ],
                    ),
                    if (c['alternative_group'] != null)
                      Text(
                        c['alternative_group'] == 'agama'
                            ? 'Alternatif agama · pilih satu'
                            : 'Kelompok alternatif: ${c['alternative_group']}',
                      ),
                  ],
                ),
              ),
            ),
        ]),
    ];
  }

  Future<void> _readNotification(Json notice, {bool open = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    ++_request;
    try {
      // Recheck recipient, period and current data. Do not navigate using a stale
      // title/body or assume that a failed mark-read request succeeded.
      final fresh = await widget.repository.snapshot(
        notice['period_id'] as String,
      );
      if (!mounted) return;
      if (fresh.periodId != notice['period_id']) {
        throw const AcademicException('Periode notifikasi tidak tersedia.');
      }
      final current = fresh.notifications
          .where(
            (n) => n['id'] == notice['id'] && n['period_id'] == fresh.periodId,
          )
          .firstOrNull;
      if (current == null) {
        throw const AcademicException(
          'Notifikasi tidak lagi tersedia untuk akun ini.',
        );
      }
      // A07: detail presensi harus berasal dari resolver terotorisasi yang segar.
      // F-02 dan kategori lama tetap memakai resolver akademik existing.
      AcademicNotificationDetail? attendanceDetail;
      if (open && current['category'] == 'attendance' &&
          current['event_key'].toString().startsWith('d26-attendance:') &&
          widget.repository is SupabaseAcademicRepository) {
        final client = (widget.repository as SupabaseAcademicRepository).client;
        final resolved = await AttendanceRepository(client)
            .notification(current['id'].toString());
        final records = (resolved['data'] as List? ?? const [])
            .whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList();
        final record = records.firstOrNull;
        attendanceDetail = record == null
          ? const AcademicNotificationDetail('Detail presensi simulasi',
              'Catatan final tidak tersedia atau hak akses telah berubah.', [])
          : AcademicNotificationDetail('Detail presensi simulasi',
              record['effective'] == true ? 'Presensi final efektif.' :
              record['needs_review'] == true ? 'Presensi memerlukan tinjauan.' :
              'Presensi tidak efektif saat ini.', [
                '${record['course_code'] ?? '-'} ${record['class_code'] ?? ''} '
                    'pertemuan ${record['meeting'] ?? '-'}',
                'Status akhir: ${record['status'] ?? 'Belum Dicatat'}',
                'Alasan validitas: ${record['validity_reason'] ?? '-'}',
                'Waktu snapshot: ${academicTime(record['starts_at'])}',
                'Diperbarui: ${academicTime(record['updated_at'])}',
                'Dibaca dari server: ${academicTime(resolved['server_now'])}',
                'Data simulasi, bukan presensi resmi universitas.',
              ]);
      }
      await widget.repository.command('read_notification', fresh.periodId!, {
        'id': current['id'],
      });
      if (!mounted) return;
      await _load(silent: true);
      if (!mounted) return;
      if (_error != null) throw AcademicException(_error!);
      if (!open) return;
      final latest = _snapshot!.periodId == fresh.periodId
          ? _snapshot!
          : await widget.repository.snapshot(fresh.periodId);
      if (!mounted) return;
      final detail = attendanceDetail ?? notificationDetail(latest, current, academicStatus);
      setState(() => _busy = false); // Network work finished; do not animate a loading bar behind the dialog.
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(detail.title),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kategori: ${notificationCategory(current['category'])}',
                  ),
                  Text('Periode: ${latest.period['label']}'),
                  Text(
                    'Status saat dimuat: ${academicTime(latest.data['server_now'])}',
                  ),
                  const SizedBox(height: 12),
                  _notificationStateBadge(detail.presentation),
                  Text(
                    detail.status,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  for (final line in detail.lines)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(line),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AcademicException
                  ? e.message
                  : 'Notifikasi gagal dimuat. Coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _notificationStateBadge(NotificationPresentation presentation) {
    if (presentation == NotificationPresentation.complete) {
      return _statusBadge('Selesai', success: true);
    }
    if (presentation == NotificationPresentation.active) {
      return _statusBadge('Aktif');
    }
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Chip(
          avatar: Icon(Icons.info_outline, size: 18, color: AppTheme.muted),
          label: Text('Informasi', style: TextStyle(color: AppTheme.muted)),
        ),
      ),
    );
  }

  Widget _notificationCard(AcademicSnapshot s, Json n) {
    final detail = n['period_id'] == s.periodId
        ? notificationDetail(s, n, academicStatus)
        : null;
    return _card(n['title'] as String, [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Chip(label: Text(notificationCategory(n['category']))),
          Chip(
            avatar: Icon(
              n['read_at'] == null
                  ? Icons.mark_email_unread_outlined
                  : Icons.mark_email_read_outlined,
              size: 18,
            ),
            label: Text(n['read_at'] == null ? 'Belum dibaca' : 'Dibaca'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        academicTime(n['created_at']),
        style: const TextStyle(fontSize: 11, color: AppTheme.muted),
      ),
      const SizedBox(height: 12),
      _notificationStateBadge(
        detail?.presentation ?? NotificationPresentation.information,
      ),
      Text(
        detail != null
            ? 'Status terkini: ${detail.status}'
            : 'Buka detail untuk melihat status terbaru pada periode terkait.',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const Divider(height: 24),
      const Text(
        'Riwayat peristiwa',
        style: TextStyle(fontSize: 11, color: AppTheme.muted),
      ),
      const SizedBox(height: 4),
      Text(n['body'] as String),
      const SizedBox(height: 12),
      Wrap(
        children: [
          _button('Buka detail', () => _readNotification(n, open: true)),
          if (n['read_at'] == null)
            _button('Tandai dibaca', () => _readNotification(n)),
        ],
      ),
    ]);
  }

  List<Widget> _notifications(AcademicSnapshot s) => [
    _card('Pusat notifikasi', [
      _facts([
        ('Jumlah notifikasi', '${s.notifications.length}'),
        ('Belum dibaca', '${s.unread}'),
      ]),
      const Text(
        'Status dibaca berbeda dari penyelesaian informasi terkait. Buka detail untuk memeriksa kondisi terbaru.',
      ),
    ]),
    if (s.notifications.isEmpty)
      _card('Belum ada notifikasi', [
        const Text(
          'Informasi akademik dan pembayaran akan tampil di sini saat tersedia.',
        ),
      ]),
    for (final n in s.notifications) _notificationCard(s, n),
  ];
}

class _DemoQr extends CustomPainter {
  _DemoQr(String payload)
    : code = QrImage(
        QrCode.fromData(
          data: payload,
          errorCorrectLevel: QrErrorCorrectLevel.M,
        ),
      );
  final QrImage code;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final unit = size.shortestSide / (code.moduleCount + 8);
    final paint = Paint()..color = Colors.black;
    for (var y = 0; y < code.moduleCount; y++) {
      for (var x = 0; x < code.moduleCount; x++) {
        if (code.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH((x + 4) * unit, (y + 4) * unit, unit, unit),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DemoQr oldDelegate) => oldDelegate.code != code;
}
