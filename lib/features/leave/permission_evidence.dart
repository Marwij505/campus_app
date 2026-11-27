import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import 'permission_repository.dart';

class PermissionUploadDialog extends StatefulWidget {
  const PermissionUploadDialog({
    super.key,
    required this.repository,
    required this.request,
    required this.owner,
  });
  final PermissionRepository repository;
  final PermissionJson request;
  final String owner;
  @override
  State<PermissionUploadDialog> createState() => _PermissionUploadDialogState();
}

class _PermissionUploadDialogState extends State<PermissionUploadDialog> {
  Uint8List? _bytes;
  String? _name, _error;
  bool _busy = false, _attempted = false;
  final _key = PermissionRepository.newRequestKey();

  void _checkActor() {
    if (widget.repository.userId != widget.owner) {
      throw StateError('Sesi berubah. Silakan masuk ulang.');
    }
  }

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _checkActor();
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Bukti izin',
            extensions: ['pdf', 'jpg', 'jpeg', 'png'],
          ),
        ],
      );
      if (file == null) return;
      final size = await file.length();
      if (size < 1 || size > 524288) {
        throw StateError('Maksimal 512 KB per berkas.');
      }
      final bytes = await file.readAsBytes();
      _checkActor();
      if (mounted) {
        setState(() {
          _bytes = bytes;
          _name = file.name;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Berkas tidak dapat dibaca. Pilih PDF/JPG/PNG maksimal 512 KB.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    if (_busy || _bytes == null) return;
    setState(() {
      _busy = true;
      _attempted = true;
      _error = null;
    });
    try {
      _checkActor();
      await widget.repository.upload({
        'request_id': widget.request['id'],
        'version': widget.request['version'],
        'upload_key': _key,
        'file_name': _name,
      }, _bytes!);
      _checkActor();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Hasil belum terkonfirmasi. Ulangi berkas yang sama, atau tutup dan periksa lampiran tertunda pada draf.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('Lampiran privat'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Opsional · PDF/JPG/PNG · maksimal 512 KB/berkas, 3 lampiran aktif. PA, pengampu, dan BAP dapat membaca setelah izin diajukan.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy || _attempted ? null : _pick,
                icon: const Icon(Icons.attach_file),
                label: Text(_name ?? 'Pilih berkas'),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
        FilledButton(
          onPressed: _busy || _bytes == null ? null : _upload,
          child: Text(_attempted ? 'Ulangi unggahan' : 'Unggah privat'),
        ),
      ],
    ),
  );
}

Future<void> showPermissionEvidence(
  BuildContext context,
  PermissionJson file,
  Uint8List bytes,
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(
      file['file_name'] as String,
      style: const TextStyle(fontSize: 12),
    ),
    content: SizedBox(
      width: 650,
      height: 450,
      child: file['mime_type'] == 'application/pdf'
          ? PdfPreview(
              build: (_) async => bytes,
              allowPrinting: false,
              allowSharing: false,
              canChangePageFormat: false,
              canChangeOrientation: false,
            )
          : Image.memory(
              bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Text('Isi gambar tidak dapat dibaca.'),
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
