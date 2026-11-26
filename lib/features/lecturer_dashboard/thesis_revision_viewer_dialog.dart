// Dialog komparasi Before & After revisi skripsi mahasiswa.
// Memungkinkan Dosen Akademik & Pembimbing Tugas Akhir untuk memverifikasi draf lama vs perbaikan mahasiswa.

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

  static void show(
    BuildContext context, {
    required ThesisAdvisee advisee,
    required ValueChanged<ThesisAdvisee> onAdviseeUpdated,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ThesisRevisionViewerDialog(
        advisee: advisee,
        onAdviseeUpdated: onAdviseeUpdated,
      ),
    );
  }

  @override
  State<ThesisRevisionViewerDialog> createState() =>
      _ThesisRevisionViewerDialogState();
}

class _ThesisRevisionViewerDialogState
    extends State<ThesisRevisionViewerDialog> {
  late ThesisAdvisee _currentAdvisee;
  int _selectedRevisionIndex = 0;
  RevisionViewMode _viewMode = RevisionViewMode.split;
  bool _showSummaryHeader = true;
  final TextEditingController _feedbackController = TextEditingController();
  final ScrollController _beforeScroll = ScrollController();
  final ScrollController _afterScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentAdvisee = widget.advisee;
    if (_activeRevision?.lecturerDecisionNotes != null) {
      _feedbackController.text = _activeRevision!.lecturerDecisionNotes!;
    }
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    _beforeScroll.dispose();
    _afterScroll.dispose();
    super.dispose();
  }

  ThesisRevisionDiff? get _activeRevision {
    if (_currentAdvisee.revisions.isEmpty) return null;
    if (_selectedRevisionIndex >= _currentAdvisee.revisions.length) {
      return _currentAdvisee.revisions.first;
    }
    return _currentAdvisee.revisions[_selectedRevisionIndex];
  }

  void _handleApproveRevision() {
    final active = _activeRevision;
    if (active == null) return;

    final updatedRevision = active.copyWith(
      status: 'Disetujui (ACC)',
      lecturerDecisionNotes: _feedbackController.text.trim().isEmpty
          ? 'Revisi bab telah diverifikasi dan disetujui (ACC). Pembahasan sudah sesuai arahan.'
          : _feedbackController.text.trim(),
    );

    final updatedList = List<ThesisRevisionDiff>.from(_currentAdvisee.revisions);
    updatedList[_selectedRevisionIndex] = updatedRevision;

    final newProgress = (_currentAdvisee.progress + 0.05).clamp(0.0, 1.0);
    final updatedAdvisee = _currentAdvisee.copyWith(
      revisions: updatedList,
      progress: newProgress,
      status: newProgress >= 0.95
          ? 'Siap Daftar Sidang'
          : 'Revisi Bab Selesai (ACC)',
      lastLogbookDate: 'Hari Ini',
      totalConsultations: _currentAdvisee.totalConsultations + 1,
    );

    setState(() {
      _currentAdvisee = updatedAdvisee;
    });

    widget.onAdviseeUpdated(updatedAdvisee);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Revisi ${active.chapter} berhasil disetujui (ACC)! Progres naik menjadi ${(newProgress * 100).toInt()}%.',
        ),
        backgroundColor: const Color(0xFF16A34A),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _handleRequestReRevision() {
    final active = _activeRevision;
    if (active == null) return;

    final notes = _feedbackController.text.trim();
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Mohon tuliskan catatan arahan perbaikan sebelum meminta revisi ulang.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final updatedRevision = active.copyWith(
      status: 'Perlu Revisi Ulang',
      lecturerDecisionNotes: notes,
    );

    final updatedList = List<ThesisRevisionDiff>.from(_currentAdvisee.revisions);
    updatedList[_selectedRevisionIndex] = updatedRevision;

    final updatedAdvisee = _currentAdvisee.copyWith(
      revisions: updatedList,
      status: 'Perlu Revisi Ulang',
      lastLogbookDate: 'Hari Ini',
    );

    setState(() {
      _currentAdvisee = updatedAdvisee;
    });

    widget.onAdviseeUpdated(updatedAdvisee);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Status revisi ${active.chapter} diubah menjadi Perlu Revisi Ulang. Catatan terkirim ke mahasiswa.',
        ),
        backgroundColor: const Color(0xFFD97706),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _handlePrintReport() {
    final active = _activeRevision;
    if (active == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Berita Acara Komparasi Revisi [${active.chapter}] untuk ${_currentAdvisee.studentName} berhasil diekspor ke PDF.',
        ),
        backgroundColor: const Color(0xFF4338CA),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeRevision;
    final screenSize = MediaQuery.sizeOf(context);
    final maxDialogHeight = (screenSize.height * 0.92).clamp(320.0, 820.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1140, maxHeight: maxDialogHeight),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.paper,
            border: Border.all(color: AppTheme.ink, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x35000000),
                offset: Offset(6, 7),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildDialogHeader(context),
              if (_currentAdvisee.revisions.length > 1)
                _buildRevisionSelectorBar(),
              Expanded(
                child: active == null
                    ? _buildEmptyState()
                    : _buildRevisionContent(active),
              ),
              _buildBottomActionBar(active),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDialogHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: const Color(0xFF1E293B),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF334155),
              border: Border.all(color: Colors.white24, width: 1),
            ),
            child: const Icon(
              Icons.compare_arrows_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'PEMERIKSAAN BEFORE & AFTER REVISI SKRIPSI',
                      style: AppTheme.pixel(9, color: Colors.white),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      color: const Color(0xFF3B82F6),
                      child: const Text(
                        'DOSEN PEMBIMBING',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${_currentAdvisee.studentName} (${_currentAdvisee.studentNim}) · "${_currentAdvisee.title}"',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Tutup Dialog',
            icon: const Icon(Icons.close, color: Colors.white, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildRevisionSelectorBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Text(
              'PILIH BAB: ',
              style: TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            for (int i = 0; i < _currentAdvisee.revisions.length; i++) ...[
              InkWell(
                onTap: () {
                  setState(() {
                    _selectedRevisionIndex = i;
                    _feedbackController.text =
                        _currentAdvisee
                            .revisions[i]
                            .lecturerDecisionNotes ??
                        '';
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: _selectedRevisionIndex == i
                        ? AppTheme.blue
                        : const Color(0xFF1E293B),
                    border: Border.all(
                      color: _selectedRevisionIndex == i
                          ? Colors.white
                          : Colors.white24,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _currentAdvisee.revisions[i].chapter,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _selectedRevisionIndex == i
                          ? Colors.white
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRevisionContent(ThesisRevisionDiff diff) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 840;
        final isShort = constraints.maxHeight < 480;

        if (isNarrow || isShort) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildControlToolbar(diff, isNarrow),
                _buildSummaryComparisonHeader(diff, isNarrow),
                _buildDiffPanels(diff, isNarrow, shrinkWrapForScroll: true),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bar kontrol mode tampilan & status
            _buildControlToolbar(diff, isNarrow),
            // Header ringkasan feedback & perbaikan (bisa di-collapse)
            _buildSummaryComparisonHeader(diff, isNarrow),
            // Panel komparasi inti (Before vs After)
            Expanded(
              child: _buildDiffPanels(diff, isNarrow, shrinkWrapForScroll: false),
            ),
          ],
        );
      },
    );
  }

  Widget _buildControlToolbar(ThesisRevisionDiff diff, bool isNarrow) {
    Color statusBg;
    Color statusText;
    Color statusBorder;

    if (diff.status == 'Disetujui (ACC)') {
      statusBg = const Color(0xFFDCFCE7);
      statusText = const Color(0xFF15803D);
      statusBorder = const Color(0xFF16A34A);
    } else if (diff.status == 'Perlu Revisi Ulang') {
      statusBg = const Color(0xFFFEE2E2);
      statusText = const Color(0xFFB91C1C);
      statusBorder = const Color(0xFFDC2626);
    } else {
      statusBg = const Color(0xFFFEF3C7);
      statusText = const Color(0xFFB45309);
      statusBorder = const Color(0xFFD97706);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: Color(0xFFF1F5F9),
        border: Border(
          bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                diff.chapter,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: AppTheme.ink,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  border: Border.all(color: statusBorder, width: 1.5),
                ),
                child: Text(
                  diff.status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusText,
                  ),
                ),
              ),
              Text(
                'Putaran #${diff.revisionRound} · Diajukan: ${diff.submissionDate}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
          // Segmented Switcher Mode Tampilan (aman dari horizontal overflow)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppTheme.ink, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildModeButton(
                    mode: RevisionViewMode.split,
                    label: isNarrow ? 'Split' : '◫ Dua Tampilan',
                    icon: Icons.splitscreen,
                  ),
                  Container(width: 1.5, height: 24, color: AppTheme.ink),
                  _buildModeButton(
                    mode: RevisionViewMode.beforeOnly,
                    label: isNarrow ? 'Before' : '🔴 Sebelum',
                    icon: Icons.history,
                  ),
                  Container(width: 1.5, height: 24, color: AppTheme.ink),
                  _buildModeButton(
                    mode: RevisionViewMode.afterOnly,
                    label: isNarrow ? 'After' : '🟢 Sesudah',
                    icon: Icons.verified,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required RevisionViewMode mode,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _viewMode == mode;
    return InkWell(
      onTap: () => setState(() => _viewMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        color: isSelected ? const Color(0xFF1E293B) : Colors.white,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : AppTheme.ink,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppTheme.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryComparisonHeader(ThesisRevisionDiff diff, bool isNarrow) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () =>
                setState(() => _showSummaryHeader = !_showSummaryHeader),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'RINGKASAN ARAHAN DOSEN & POIN PERBAIKAN',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.muted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _showSummaryHeader ? 'Sembunyikan' : 'Tampilkan',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.blue,
                        ),
                      ),
                      Icon(
                        _showSummaryHeader
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 16,
                        color: AppTheme.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_showSummaryHeader) ...[
            const SizedBox(height: 6),
            if (isNarrow)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildFeedbackCard(
                    title: 'ARAHAN DOSEN SEBELUMNYA (Koreksi):',
                    content: diff.lecturerFeedbackBefore,
                    bgColor: const Color(0xFFFFFBEB),
                    borderColor: const Color(0xFFF59E0B),
                    textColor: const Color(0xFF92400E),
                    icon: Icons.rate_review_outlined,
                  ),
                  const SizedBox(height: 8),
                  _buildFeedbackCard(
                    title: 'RESPON PERBAIKAN MAHASISWA:',
                    content: diff.studentSummary,
                    bgColor: const Color(0xFFF0FDF4),
                    borderColor: const Color(0xFF10B981),
                    textColor: const Color(0xFF065F46),
                    icon: Icons.task_alt,
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildFeedbackCard(
                      title: 'ARAHAN DOSEN SEBELUMNYA (Koreksi):',
                      content: diff.lecturerFeedbackBefore,
                      bgColor: const Color(0xFFFFFBEB),
                      borderColor: const Color(0xFFF59E0B),
                      textColor: const Color(0xFF92400E),
                      icon: Icons.rate_review_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildFeedbackCard(
                      title: 'RESPON PERBAIKAN MAHASISWA:',
                      content: diff.studentSummary,
                      bgColor: const Color(0xFFF0FDF4),
                      borderColor: const Color(0xFF10B981),
                      textColor: const Color(0xFF065F46),
                      icon: Icons.task_alt,
                    ),
                  ),
                ],
              ),
            if (diff.highlightedChanges.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 4, right: 4),
                    child: Text(
                      'POIN PERUBAHAN UTAMA:',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  for (final point in diff.highlightedChanges) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: point.startsWith('[+]')
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        border: Border.all(
                          color: point.startsWith('[+]')
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFFCD34D),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        point,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: point.startsWith('[+]')
                              ? const Color(0xFF166534)
                              : const Color(0xFF92400E),
                          fontFamily: 'SpaceMono',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildFeedbackCard({
    required String title,
    required String content,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: textColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            content,
            style: TextStyle(
              fontSize: 11,
              color: textColor,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiffPanels(
    ThesisRevisionDiff diff,
    bool isNarrow, {
    required bool shrinkWrapForScroll,
  }) {
    if (_viewMode == RevisionViewMode.beforeOnly) {
      final panel = _buildSinglePanel(
        title: 'TAMPILAN SEBELUM REVISI (DRAF LAMA)',
        badgeText: 'DRAF LAMA',
        headerColor: const Color(0xFFEF4444),
        panelBgColor: const Color(0xFFFEF2F2),
        panelBorderColor: const Color(0xFFFCA5A5),
        content: diff.beforeContent,
        scrollController: _beforeScroll,
        isBefore: true,
      );
      if (shrinkWrapForScroll) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(height: 360, child: panel),
        );
      }
      return Padding(padding: const EdgeInsets.all(12), child: panel);
    }

    if (_viewMode == RevisionViewMode.afterOnly) {
      final panel = _buildSinglePanel(
        title: 'TAMPILAN SESUDAH REVISI (DRAF PERBAIKAN)',
        badgeText: 'DRAF BARU',
        headerColor: const Color(0xFF16A34A),
        panelBgColor: const Color(0xFFF0FDF4),
        panelBorderColor: const Color(0xFF86EFAC),
        content: diff.afterContent,
        scrollController: _afterScroll,
        isBefore: false,
      );
      if (shrinkWrapForScroll) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(height: 380, child: panel),
        );
      }
      return Padding(padding: const EdgeInsets.all(12), child: panel);
    }

    // Split View (Dua Tampilan Berdampingan / Bertumpuk pada mobile)
    if (isNarrow) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SizedBox(
              height: 340,
              child: _buildSinglePanel(
                title: 'SEBELUM REVISI (DRAF LAMA)',
                badgeText: 'DRAF LAMA',
                headerColor: const Color(0xFFEF4444),
                panelBgColor: const Color(0xFFFEF2F2),
                panelBorderColor: const Color(0xFFFCA5A5),
                content: diff.beforeContent,
                scrollController: _beforeScroll,
                isBefore: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 380,
              child: _buildSinglePanel(
                title: 'SESUDAH REVISI (PERBAIKAN)',
                badgeText: 'DRAF BARU',
                headerColor: const Color(0xFF16A34A),
                panelBgColor: const Color(0xFFF0FDF4),
                panelBorderColor: const Color(0xFF86EFAC),
                content: diff.afterContent,
                scrollController: _afterScroll,
                isBefore: false,
              ),
            ),
          ],
        ),
      );
    }

    final rowContent = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // SISI KIRI: BEFORE REVISI
        Expanded(
          child: _buildSinglePanel(
            title: 'TAMPILAN 1: SEBELUM REVISI',
            badgeText: 'DRAF LAMA',
            headerColor: const Color(0xFFDC2626),
            panelBgColor: const Color(0xFFFEF2F2),
            panelBorderColor: const Color(0xFFF87171),
            content: diff.beforeContent,
            scrollController: _beforeScroll,
            isBefore: true,
          ),
        ),
        const SizedBox(width: 10),
        // SISI KANAN: AFTER REVISI
        Expanded(
          child: _buildSinglePanel(
            title: 'TAMPILAN 2: SESUDAH REVISI',
            badgeText: 'DRAF BARU',
            headerColor: const Color(0xFF15803D),
            panelBgColor: const Color(0xFFF0FDF4),
            panelBorderColor: const Color(0xFF4ADE80),
            content: diff.afterContent,
            scrollController: _afterScroll,
            isBefore: false,
          ),
        ),
      ],
    );

    if (shrinkWrapForScroll) {
      return Container(
        height: 400,
        padding: const EdgeInsets.all(12),
        color: const Color(0xFFE2E8F0),
        child: rowContent,
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      color: const Color(0xFFE2E8F0),
      child: rowContent,
    );
  }

  Widget _buildSinglePanel({
    required String title,
    required String badgeText,
    required Color headerColor,
    required Color panelBgColor,
    required Color panelBorderColor,
    required String content,
    required ScrollController scrollController,
    required bool isBefore,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: panelBgColor,
        border: Border.all(color: panelBorderColor, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x15000000),
            offset: Offset(2, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Panel Title Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: headerColor,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        isBefore
                            ? Icons.history_toggle_off
                            : Icons.check_circle,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11.5,
                            letterSpacing: 0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    border: Border.all(color: Colors.white38, width: 1),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Info banner naskah
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: isBefore
                ? const Color(0xFFFEE2E2)
                : const Color(0xFFDCFCE7),
            child: Row(
              children: [
                Icon(
                  isBefore ? Icons.info_outline : Icons.auto_awesome,
                  size: 13,
                  color: isBefore
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFF15803D),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isBefore
                        ? 'Naskah draf terdahulu (sebelum revisi) yang memerlukan koreksi dosen.'
                        : 'Naskah draf perbaikan yang telah diperbarui oleh mahasiswa.',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isBefore
                          ? const Color(0xFF991B1B)
                          : const Color(0xFF166534),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Document Text Scrollable Body
          Expanded(
            child: Scrollbar(
              controller: scrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(14),
                child: SelectableText(
                  content,
                  style: const TextStyle(
                    fontFamily: 'SpaceMono',
                    fontSize: 11.5,
                    height: 1.6,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(ThesisRevisionDiff? active) {
    if (active == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        color: Colors.white,
        alignment: Alignment.centerRight,
        child: OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      );
    }

    final isApproved = active.status == 'Disetujui (ACC)';

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: (MediaQuery.sizeOf(context).height * 0.35).clamp(140.0, 260.0),
      ),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: AppTheme.ink, width: 2),
            ),
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: _feedbackController,
                  maxLines: 1,
                  decoration: InputDecoration(
                    labelText: 'Catatan Keputusan Dosen Pembimbing',
                    hintText: isApproved
                        ? 'Revisi bab telah disetujui (ACC).'
                        : 'Tuliskan catatan tindak lanjut jika meminta revisi ulang...',
                    prefixIcon: const Icon(Icons.edit_note, size: 18),
                    border: const OutlineInputBorder(),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 11.5, fontFamily: 'SpaceMono'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
                  OutlinedButton.icon(
                    onPressed: _handlePrintReport,
                    icon: const Icon(Icons.print_outlined, size: 15),
                    label: const Text(
                      'Cetak Lembar Revisi',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.ink,
                      side: const BorderSide(color: AppTheme.ink, width: 1.5),
                      shape: const RoundedRectangleBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color(0xFF64748B),
                            width: 1.5,
                          ),
                          shape: const RoundedRectangleBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                        ),
                        child: const Text('Tutup', style: TextStyle(fontSize: 11)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _handleRequestReRevision,
                        icon: const Icon(Icons.replay, size: 14),
                        label: const Text(
                          'Minta Perbaikan Ulang',
                          style: TextStyle(fontSize: 11),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(
                            color: Color(0xFFDC2626),
                            width: 1.5,
                          ),
                          shape: const RoundedRectangleBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _handleApproveRevision,
                        icon: const Icon(Icons.check_circle_outline, size: 15),
                        label: Text(
                          isApproved
                              ? 'Perbarui Persetujuan (ACC)'
                              : 'ACC Revisi Bab Ini',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          shape: const RoundedRectangleBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 48,
              color: AppTheme.muted,
            ),
            SizedBox(height: 12),
            Text(
              'Belum ada data draf revisi yang diunggah oleh mahasiswa.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppTheme.ink,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Mahasiswa dapat mengunggah draf perbaikan bab pada portal bimbingan skripsi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
