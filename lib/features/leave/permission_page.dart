import 'package:material_ui/material_ui.dart';

import '../../data/student_profile.dart';
import '../../shared/pixel_widgets.dart';
import '../academic/academic_repository.dart' show academicTime;
import '../chatbot/chat_controller.dart';
import 'leave_widgets.dart';
import 'permission_form.dart';
import 'permission_evidence.dart';
import 'permission_repository.dart';

String permissionStatus(dynamic status) =>
    const {
      'draft': 'Draf',
      'pending_pa': 'Menunggu PA',
      'pending_instructor': 'Menunggu dosen pengampu',
      'approved': 'Disetujui',
      'rejected_pa': 'Ditolak PA',
      'rejected_instructor': 'Ditolak dosen pengampu',
    }[status] ??
    'Status tidak tersedia';

class PermissionPage extends StatefulWidget {
  const PermissionPage({
    super.key,
    required this.repository,
    required this.user,
    this.chat,
    this.onLogout,
  });
  final PermissionRepository repository;
  final StudentProfile user;
  final ChatController? chat;
  final VoidCallback? onLogout;

  @override
  State<PermissionPage> createState() => _PermissionPageState();
}

class _PermissionPageState extends State<PermissionPage>
    with WidgetsBindingObserver {
  PermissionJson? _data;
  String? _error, _expanded;
  bool _loading = true, _working = false;
  int _generation = 0;
  final _cards = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_working && !_loading) _load();
  }

  @override
  void didUpdateWidget(covariant PermissionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id ||
        oldWidget.repository != widget.repository) {
      _data = null;
      _cards.clear();
      _expanded = null;
      _load();
    }
  }

  void _checkActor() {
    if (widget.user.id == null || widget.repository.userId != widget.user.id) {
      throw StateError('Sesi berubah. Silakan masuk ulang.');
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      _checkActor();
      final data = await widget.repository.load();
      _checkActor();
      if (mounted && generation == _generation) setState(() => _data = data);
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _data = null;
          _error = error.toString();
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _mutate(
    String action,
    PermissionJson payload, {
    bool file = false,
  }) async {
    if (_working || _loading) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      _checkActor();
      if (file) {
        await widget.repository.fileCommand(action, payload);
      } else {
        await widget.repository.command(action, payload);
      }
      _checkActor();
      if (mounted) await _load();
    } catch (error) {
      // Always refresh after an uncertain write; do not invent a successful status.
      if (mounted) await _load();
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _create() async {
    if (_working || _loading) return;
    final owner = widget.user.id;
    if (owner == null) return;
    setState(() => _working = true);
    final id = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PermissionForm(
        repository: widget.repository,
        owner: owner,
        choices: permissionRows(_data?['choices']),
      ),
    );
    if (!mounted) return;
    setState(() {
      _working = false;
      _expanded = id;
    });
    await _load();
    if (id != null) _reveal(id);
  }

  void _reveal(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _cards[id]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  Future<void> _upload(PermissionJson row) async {
    if (_working || _loading) return;
    setState(() => _working = true);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PermissionUploadDialog(
        repository: widget.repository,
        request: row,
        owner: widget.user.id!,
      ),
    );
    if (!mounted) return;
    setState(() => _working = false);
    await _load();
  }

  Future<void> _viewFile(PermissionJson file) async {
    if (_working || _loading) return;
    setState(() => _working = true);
    try {
      _checkActor();
      final bytes = await widget.repository.download(file['id'] as String);
      _checkActor();
      if (mounted) await showPermissionEvidence(context, file, bytes);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Lampiran tidak tersedia atau akses telah berubah. Muat ulang.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _cancelFile(PermissionJson row, PermissionJson file) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan lampiran?'),
        content: Text(
          '${file['file_name']} tidak akan disertakan dalam pengajuan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan lampiran'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await _mutate('cancel', {
        'request_id': row['id'],
        'id': file['id'],
        'version': row['version'],
      }, file: true);
    }
  }

  Future<void> _openNotification(PermissionJson notification) async {
    final id = notification['request_id'] as String;
    setState(() => _expanded = id);
    if (notification['read_at'] == null) {
      await _mutate('read_notification', {'id': notification['id']});
    }
    if (mounted) _reveal(id);
  }

  Future<void> _submit(PermissionJson row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajukan izin ke PA?'),
        content: const Text(
          'PA, BAP, dan dosen pengampu yang ditugaskan akan dapat membaca pengajuan. Isian tidak dapat diubah setelah dikirim.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ajukan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _mutate('submit', {'id': row['id'], 'version': row['version']});
    }
  }

  Future<void> _decide(
    PermissionJson row,
    String action,
    String decision,
  ) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => PermissionDecisionDialog(approve: decision == 'approve'),
    );
    if (note != null && mounted) {
      await _mutate(action, {
        'id': row['id'],
        'version': row['version'],
        'decision': decision,
        'reason': note,
      });
    }
  }

  Widget _request(PermissionJson row) {
    final id = row['id'] as String;
    final contextData = Map<String, dynamic>.from(
      row['academic_context'] as Map,
    );
    final audit = permissionRows(_data?['audit'])
        .where((a) => a['request_id'] == id);
    final isStudent =
        widget.user.role == UserRole.student &&
        row['student_id'] == widget.user.id;
    String? action;
    if (widget.user.role == UserRole.lecturer) {
      if (row['status'] == 'pending_pa' &&
          row['advisor_id'] == widget.user.id) {
        action = 'decide_pa';
      }
      if (row['status'] == 'pending_instructor' &&
          row['instructor_id'] == widget.user.id) {
        action = 'decide_instructor';
      }
    }
    final busy = _working || _loading;
    final files = permissionRows(_data?['attachments'])
        .where((f) => f['request_id'] == id)
        .toList();
    final pendingFile = files.any((f) => f['state'] == 'pending');
    final decisionAction = action;
    return Padding(
      key: _cards.putIfAbsent(id, () => GlobalKey()),
      padding: const EdgeInsets.only(bottom: 12),
      child: PixelPanel(
        child: ExpansionTile(
          key: ValueKey('permission-$id-${_expanded == id}'),
          initiallyExpanded: _expanded == id,
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: Text(
            '${contextData['course_code']} · ${contextData['course_name']}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            '${permissionStatus(row['status'])}\nPertemuan ${contextData['meeting']} · ${academicTime(contextData['starts_at'])}',
            style: const TextStyle(fontSize: 12),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${contextData['student_name']} · ${contextData['student_nim']}',
                  ),
                  Text(
                    'Kelas ${contextData['class_code']} · ${contextData['period_id']}',
                  ),
                  Text(
                    'Waktu: ${academicTime(contextData['starts_at'])} – ${academicTime(contextData['ends_at'])}',
                  ),
                  const SizedBox(height: 12),
                  Text('Alasan: ${row['reason']}'),
                  const SizedBox(height: 8),
                  Text(
                    'Dikirim: ${academicTime(row['submitted_at'])} · Versi ${row['version']}',
                  ),
                  if (widget.user.role == UserRole.bap)
                    const Text(
                      'Pemantauan administratif; BAP tidak mengambil keputusan.',
                    ),
                  if (row['status'] == 'pending_pa' &&
                      row['instructor_id'] == widget.user.id)
                    const Text(
                      'Keputusan pengampu tersedia setelah PA menyetujui.',
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Lampiran privat',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (_data?['attachments_supported'] != true)
                    const Text(
                      'Layanan lampiran belum aktif. Pengajuan tanpa lampiran tetap tersedia.',
                    )
                  else ...[
                    if (files.isEmpty) const Text('Tidak ada lampiran.'),
                    for (final file in files)
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: busy || file['state'] != 'ready'
                                ? null
                                : () => _viewFile(file),
                            icon: const Icon(Icons.description_outlined),
                            label: Text(
                              '${file['file_name']} · ${file['state'] == 'ready' ? 'Siap' : 'Tertunda'}',
                            ),
                          ),
                          if (isStudent && row['status'] == 'draft')
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => _cancelFile(row, file),
                              child: const Text('Batalkan lampiran'),
                            ),
                        ],
                      ),
                    if (isStudent && row['status'] == 'draft')
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: busy || files.length >= 3
                              ? null
                              : () => _upload(row),
                          icon: const Icon(Icons.attach_file),
                          label: const Text('Tambah lampiran'),
                        ),
                      ),
                    if (pendingFile)
                      const Text(
                        'Selesaikan unggahan atau batalkan lampiran tertunda sebelum mengajukan.',
                      ),
                  ],
                  const SizedBox(height: 12),
                  if (isStudent && row['status'] == 'draft')
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: busy || pendingFile
                            ? null
                            : () => _submit(row),
                        child: const Text('Ajukan ke PA'),
                      ),
                    ),
                  if (decisionAction != null)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => _decide(row, decisionAction, 'approve'),
                          child: const Text('Setujui'),
                        ),
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => _decide(row, decisionAction, 'reject'),
                          child: const Text('Tolak'),
                        ),
                      ],
                    ),
                  const Divider(),
                  const Text(
                    'Riwayat pengajuan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  for (final entry in audit)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${academicTime(entry['occurred_at'])} · ${entry['actor_name']}\n'
                        '${permissionStatus(entry['resulting_status'])} · ${entry['reason']}',
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Persetujuan izin tidak otomatis mengubah presensi atau realisasi pertemuan.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requests = permissionRows(_data?['requests']);
    final notices = permissionRows(_data?['notifications']);
    return LeaveShell(
      title: 'Izin Online',
      chat: widget.chat,
      onLogout: widget.onLogout,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.user.name ?? widget.user.nim} · ${widget.user.nim}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mahasiswa → PA → Dosen pengampu. BAP memantau proses.',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _working || _loading ? null : _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Muat ulang'),
                    ),
                    if (widget.user.role == UserRole.student)
                      FilledButton.icon(
                        onPressed:
                            _working ||
                                _loading ||
                                permissionRows(_data?['choices']).isEmpty
                            ? null
                            : _create,
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Buat pengajuan'),
                      ),
                  ],
                ),
                if (_loading || _working)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_data != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Pembaruan server: ${academicTime(_data!['server_now'])}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (notices.isNotEmpty)
            PixelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Notifikasi izin',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  for (final notice in notices)
                    TextButton.icon(
                      onPressed: _working || _loading
                          ? null
                          : () => _openNotification(notice),
                      icon: Icon(
                        notice['read_at'] == null
                            ? Icons.mark_email_unread_outlined
                            : Icons.drafts_outlined,
                      ),
                      label: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${permissionStatus(notice['status'])} · ${academicTime(notice['created_at'])}\n'
                          '${notice['read_at'] == null ? 'Belum dibaca' : 'Dibaca'} · Buka detail',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (_data != null && requests.isEmpty)
            const PixelPanel(
              child: Text('Belum ada pengajuan yang dapat diakses.'),
            ),
          for (final row in requests) _request(row),
        ],
      ),
    );
  }
}
