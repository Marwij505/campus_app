// Dialog komparasi Before & After revisi naskah skripsi mahasiswa
// untuk Role Dosen Pembimbing (diadaptasi dari cipeng_work agar terpadu
// dengan tema retro pixel & backend Supabase campus-app).

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/lecturer_models.dart';

enum RevisionViewMode { split, beforeOnly, afterOnly }

class ThesisRevisionViewerDialog extends StatefulWidget {
  const ThesisRevisionViewerDialog({
    super.key,
    required this.advisee,
    required this.onAdviseeUpdated,
  });

  final ThesisAdvisee advisee;
  final ValueChanged<ThesisAdvisee> onAdviseeUpdated;

  static Future<void> show(
    BuildContext context, {
    required ThesisAdvisee advisee,
    required ValueChanged<ThesisAdvisee> onAdviseeUpdated,
  }) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ThesisRevisionViewerDialog(
      advisee: advisee,
      onAdviseeUpdated: onAdviseeUpdated,
    ),
  );

  @override
  State<ThesisRevisionViewerDialog> createState() =>
      _ThesisRevisionViewerDialogState();
}

class _ThesisRevisionViewerDialogState
    extends State<ThesisRevisionViewerDialog> {
  late ThesisAdvisee _current;
  final int _selectedIdx = 0;
  RevisionViewMode _viewMode = RevisionViewMode.split;
  bool _showSummary = true;
  final _feedbackCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _current = widget.advisee;
    if (_active?.lecturerDecisionNotes != null) {
      _feedbackCtrl.text = _active!.lecturerDecisionNotes!;
    }
  }

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  ThesisRevisionDiff? get _active {
    if (_current.revisions.isEmpty) return null;
    if (_selectedIdx >= _current.revisions.length) {
      return _current.revisions.first;
    }
    return _current.revisions[_selectedIdx];
  }

  void _approve() {
    final active = _active;
    if (active == null) return;
    final notes = _feedbackCtrl.text.trim().isEmpty
        ? 'Revisi bab telah diverifikasi dan disetujui (ACC).'
        : _feedbackCtrl.text.trim();
    final updatedList = List<ThesisRevisionDiff>.from(_current.revisions);
    updatedList[_selectedIdx] = active.copyWith(
      status: 'Disetujui (ACC)',
      lecturerDecisionNotes: notes,
    );
    final newProgress = (_current.progress + 0.05).clamp(0.0, 1.0);
    final updated = _current.copyWith(
      revisions: updatedList,
      progress: newProgress,
      stage: newProgress >= 0.95 ? ThesisStage.readyDefense : _current.stage,
      lastGuidanceDate: 'Hari Ini',
      totalConsultations: _current.totalConsultations + 1,
      pendingAction: newProgress >= 0.95
          ? 'ACC Pendaftaran Sidang'
          : 'Revisi Bab Selesai (ACC)',
    );
    setState(() => _current = updated);
    widget.onAdviseeUpdated(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Revisi ${active.chapter} disetujui (ACC). Progres: ${(newProgress * 100).round()}%.',
        ),
        backgroundColor: const Color(0xFF198754),
      ),
    );
  }

  void _requestReRevision() {
    final active = _active;
    if (active == null) return;
    final notes = _feedbackCtrl.text.trim();
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi catatan arahan perbaikan terlebih dahulu.'),
          backgroundColor: AppTheme.red,
        ),
      );
      return;
    }
    final updatedList = List<ThesisRevisionDiff>.from(_current.revisions);
    updatedList[_selectedIdx] = active.copyWith(
      status: 'Perlu Revisi Ulang',
      lecturerDecisionNotes: notes,
    );
    final updated = _current.copyWith(
      revisions: updatedList,
      lastGuidanceDate: 'Hari Ini',
      pendingAction: 'Perlu Revisi Ulang',
    );
    setState(() => _current = updated);
    widget.onAdviseeUpdated(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Permintaan revisi ulang ${active.chapter} dikirim.'),
        backgroundColor: const Color(0xFFED7D21),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _active;
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 1040,
          maxHeight: (screen.height * 0.90).clamp(360.0, 800.0),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.paper,
            border: Border.all(color: AppTheme.ink, width: 3),
            boxShadow: const [
              BoxShadow(color: Color(0x35000000), offset: Offset(6, 7)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                color: const Color(0xFF1E293B),
                child: Row(
                  children: [
                    const Icon(
                      Icons.compare_arrows_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KOMPARASI BEFORE & AFTER REVISI SKRIPSI',
                            style: AppTheme.pixel(8, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_current.name} (${_current.nim}) · ${_current.title}',
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              if (active == null)
                const Expanded(
                  child: Center(
                    child: Text('Belum ada draf revisi yang diunggah.'),
                  ),
                )
              else
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Toolbar status & mode tampilan
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  active.chapter,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  color: active.status == 'Disetujui (ACC)'
                                      ? const Color(0xFFDCFCE7)
                                      : active.status == 'Perlu Revisi Ulang'
                                      ? const Color(0xFFFEE2E2)
                                      : const Color(0xFFFEF3C7),
                                  child: Text(
                                    '${active.status} · Putaran #${active.revisionRound}',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 6,
                              children: [
                                _modeBtn(RevisionViewMode.split, 'Split'),
                                _modeBtn(RevisionViewMode.beforeOnly, 'Before'),
                                _modeBtn(RevisionViewMode.afterOnly, 'After'),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Ringkasan arahan dosen & respon mahasiswa
                        InkWell(
                          onTap: () =>
                              setState(() => _showSummary = !_showSummary),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'ARAHAN DOSEN & POIN PERBAIKAN',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.blue,
                                  ),
                                ),
                              ),
                              Icon(
                                _showSummary
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                size: 18,
                                color: AppTheme.blue,
                              ),
                            ],
                          ),
                        ),
                        if (_showSummary) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              border: Border.all(
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                            child: Text(
                              'Arahan Sebelumnya: ${active.lecturerFeedbackBefore}',
                              style: const TextStyle(fontSize: 11, height: 1.4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              border: Border.all(
                                color: const Color(0xFF10B981),
                              ),
                            ),
                            child: Text(
                              'Respon Mahasiswa: ${active.studentSummary}',
                              style: const TextStyle(fontSize: 11, height: 1.4),
                            ),
                          ),
                          if (active.highlightedChanges.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final p in active.highlightedChanges)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.startsWith('[+]')
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFFEF3C7),
                                      border: Border.all(
                                        color: p.startsWith('[+]')
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFFD97706),
                                      ),
                                    ),
                                    child: Text(
                                      p,
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                        const SizedBox(height: 12),
                        // Panel Before & After
                        LayoutBuilder(
                          builder: (context, bounds) {
                            final narrow = bounds.maxWidth < 680;
                            final beforeBox = _diffCard(
                              title: 'BEFORE (DRAF LAMA)',
                              content: active.beforeContent,
                              headerColor: AppTheme.red,
                              bgColor: const Color(0xFFFEF2F2),
                            );
                            final afterBox = _diffCard(
                              title: 'AFTER (DRAF PERBAIKAN)',
                              content: active.afterContent,
                              headerColor: const Color(0xFF198754),
                              bgColor: const Color(0xFFF0FDF4),
                            );
                            if (_viewMode == RevisionViewMode.beforeOnly) {
                              return beforeBox;
                            }
                            if (_viewMode == RevisionViewMode.afterOnly) {
                              return afterBox;
                            }
                            if (narrow) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  beforeBox,
                                  const SizedBox(height: 10),
                                  afterBox,
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: beforeBox),
                                const SizedBox(width: 10),
                                Expanded(child: afterBox),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _feedbackCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Catatan Keputusan Pembimbing',
                            hintText:
                                'Tuliskan persetujuan ACC atau poin revisi ulang...',
                            border: OutlineInputBorder(),
                          ),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ),
              // Action bar bawah
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                  ),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Tutup'),
                    ),
                    if (active != null) ...[
                      OutlinedButton.icon(
                        onPressed: _requestReRevision,
                        icon: const Icon(Icons.edit_note, size: 16),
                        label: const Text('Revisi Ulang'),
                      ),
                      FilledButton.icon(
                        onPressed: _approve,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF198754),
                        ),
                        icon: const Icon(Icons.verified_outlined, size: 16),
                        label: const Text('Setujui Revisi (ACC)'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeBtn(RevisionViewMode mode, String label) {
    final selected = _viewMode == mode;
    return InkWell(
      onTap: () => setState(() => _viewMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E293B) : Colors.white,
          border: Border.all(color: AppTheme.ink, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : AppTheme.ink,
          ),
        ),
      ),
    );
  }

  Widget _diffCard({
    required String title,
    required String content,
    required Color headerColor,
    required Color bgColor,
  }) => Container(
    decoration: BoxDecoration(
      color: bgColor,
      border: Border.all(color: headerColor, width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: headerColor,
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: SelectableText(
            content,
            style: const TextStyle(fontSize: 11, height: 1.5),
          ),
        ),
      ],
    ),
  );
}
