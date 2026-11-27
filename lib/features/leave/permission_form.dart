import 'package:material_ui/material_ui.dart';

import '../academic/academic_repository.dart' show academicTime;
import 'permission_repository.dart';

class PermissionDecisionDialog extends StatefulWidget {
  const PermissionDecisionDialog({super.key, required this.approve});
  final bool approve;
  @override
  State<PermissionDecisionDialog> createState() =>
      _PermissionDecisionDialogState();
}

class _PermissionDecisionDialogState extends State<PermissionDecisionDialog> {
  final _controller = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.approve ? 'Setujui pengajuan?' : 'Tolak pengajuan?'),
    scrollable: true,
    content: SizedBox(
      width: 480,
      child: Form(
        key: _form,
        child: TextFormField(
          key: const ValueKey('permission-decision-reason'),
          controller: _controller,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: const InputDecoration(labelText: 'Alasan keputusan'),
          validator: (value) => (value?.trim().length ?? 0) < 3
              ? 'Isi alasan minimal 3 karakter.'
              : null,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _controller.text.trim());
          }
        },
        child: const Text('Simpan keputusan'),
      ),
    ],
  );
}

// One stable request key per form; uncertain replies never create a new identity.
class PermissionForm extends StatefulWidget {
  const PermissionForm({
    super.key,
    required this.repository,
    required this.owner,
    required this.choices,
  });
  final PermissionRepository repository;
  final String owner;
  final List<PermissionJson> choices;

  @override
  State<PermissionForm> createState() => _PermissionFormState();
}

class _PermissionFormState extends State<PermissionForm> {
  final _reason = TextEditingController();
  final _key = PermissionRepository.newRequestKey();
  String? _offering, _event, _error;
  PermissionJson? _attempt;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_event == null || _reason.text.trim().length < 3) {
      setState(
        () => _error = 'Pilih pertemuan dan isi alasan minimal 3 karakter.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    _attempt ??= {
      'request_key': _key,
      'event_id': _event,
      'reason': _reason.text.trim(),
    };
    try {
      if (widget.repository.userId != widget.owner) {
        throw StateError('Sesi berubah. Masuk ulang.');
      }
      final row = await widget.repository.command('create', _attempt!);
      if (!mounted) return;
      if (widget.repository.userId != widget.owner) {
        throw StateError('Sesi berubah. Masuk ulang.');
      }
      Navigator.pop(context, row['id'] as String);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _close() async {
    if (_busy) return;
    final dirty = _event != null || _reason.text.isNotEmpty;
    if (dirty) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tutup formulir?'),
          content: Text(
            _attempt == null ? 'Isian yang belum disimpan akan hilang.' : 'Jika respons sebelumnya terputus, draf mungkin sudah tersimpan. Periksa daftar setelah menutup.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final offerings = <String, PermissionJson>{};
    for (final choice in widget.choices) {
      offerings[choice['offering_id'] as String] = choice;
    }
    final meetings = widget.choices
        .where((c) => c['offering_id'] == _offering)
        .toList();
    final locked = _busy || _attempt != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _close();
      },
      child: AlertDialog(
        title: const Text('Buat draf izin'),
        scrollable: true,
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pilih kelas dari KRS sah. Tanggal dan pertemuan mengikuti jadwal kampus.',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const ValueKey('permission-course'),
                initialValue: _offering,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Mata kuliah / kelas',
                ),
                items: offerings.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          '${e.value['code']} · ${e.value['name']} · ${e.value['class_code']}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: locked
                    ? null
                    : (value) => setState(() {
                        _offering = value;
                        _event = null;
                      }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('permission-meeting-$_offering'),
                initialValue: _event,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pertemuan / tanggal WIB',
                ),
                items: meetings
                    .map(
                      (e) => DropdownMenuItem(
                        value: e['event_id'] as String,
                        child: Text(
                          'Pertemuan ${e['meeting']} · ${academicTime(e['starts_at'])}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: locked
                    ? null
                    : (value) => setState(() => _event = value),
              ),
              if (_offering != null &&
                  offerings[_offering]?['instructor_mapped'] != true)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Akun pengampu kelas ini belum dipetakan. Draf dapat disimpan; pengiriman menunggu penugasan.',
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('permission-reason'),
                controller: _reason,
                readOnly: locked,
                minLines: 3,
                maxLines: 6,
                maxLength: 2000,
                decoration: const InputDecoration(labelText: 'Alasan izin'),
              ),
              const Text(
                'Simpan draf terlebih dahulu. Lampiran opsional dapat ditambahkan dari detail draf jika layanan aktif. Draf belum dikirim sampai kamu memilih Ajukan ke PA.',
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
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : _close,
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(
              _busy
                  ? 'Menyimpan…'
                  : _attempt == null
                  ? 'Simpan draf'
                  : 'Ulangi penyimpanan',
            ),
          ),
        ],
      ),
    );
  }
}
