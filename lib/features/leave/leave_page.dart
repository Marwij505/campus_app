// Kotak masuk Izin Online dengan tampilan menarik sesuai peran:
// Mahasiswa (pengajuan & pantau), BAP (dashboard pemeriksa izin), dan Dosen (hasil final).
import 'package:flutter/material.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import '../../data/student_profile.dart';
import '../../shared/pixel_widgets.dart';
import '../chatbot/chat_controller.dart';
import '../chatbot/siakad_context.dart';
import '../dashboard/dashboard_widgets.dart';
import 'leave_detail.dart';
import 'leave_form.dart';
import 'leave_models.dart';
import 'leave_repository.dart';
import 'leave_widgets.dart';

class LeavePage extends StatefulWidget {
  const LeavePage({
    super.key,
    required this.repository,
    this.chat,
    this.onLogout,
  });
  final LeaveRepository repository;
  final ChatController? chat;
  final VoidCallback? onLogout;
  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  late final ChatController chat =
      widget.chat ??
      ChatController(storageKey: widget.repository.session()?.nim);
  LeaveStatus? _filter;

  @override
  void initState() {
    super.initState();
    if (widget.chat == null) {
      chat.openLeave = () =>
          Navigator.of(context).popUntil((route) => route.isFirst);
      chat.knowledgeProvider = () {
        final user = widget.repository.session();
        if (user == null) {
          return SiakadContextBuilder.fromBap(
            user: const StudentProfile(nim: 'BAP001', role: UserRole.bap),
            requests: const [],
          );
        }
        return SiakadContextBuilder.fromBap(
          user: user,
          requests: widget.repository.inbox,
        );
      };
    }
  }

  @override
  void dispose() {
    if (widget.chat == null) chat.dispose();
    super.dispose();
  }

  (Color, IconData) _statusStyle(LeaveStatus status) => switch (status) {
    LeaveStatus.pending => (const Color(0xFFED7D21), Icons.schedule_rounded),
    LeaveStatus.approved => (
      const Color(0xFF198754),
      Icons.check_circle_rounded,
    ),
    LeaveStatus.revision => (AppTheme.blue, Icons.edit_note_rounded),
    LeaveStatus.rejected => (AppTheme.red, Icons.cancel_rounded),
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.repository,
    builder: (context, _) {
      final user = widget.repository.session();
      if (user == null) return const SizedBox.shrink();
      final rows = widget.repository.inbox;
      final filtered = _filter == null
          ? rows
          : rows.where((r) => r.status == _filter).toList();
      final pendingCount = rows
          .where((r) => r.status == LeaveStatus.pending)
          .length;
      final approvedCount = rows
          .where((r) => r.status == LeaveStatus.approved)
          .length;
      final revisionCount = rows
          .where((r) => r.status == LeaveStatus.revision)
          .length;

      final title = switch (user.role) {
        UserRole.student => 'Izin Online',
        UserRole.bap => 'BAP · Pemeriksaan Izin',
        UserRole.lecturer => 'Dosen · Hasil Izin',
      };
      final roleBadge = switch (user.role) {
        UserRole.student => 'LAYANAN MAHASISWA',
        UserRole.bap => 'UNIT PEMERIKSA BAP',
        UserRole.lecturer => 'KOTAK MASUK DOSEN',
      };
      final description = switch (user.role) {
        UserRole.student =>
          'Ajukan izin ke BAP, pantau pemeriksaan, lalu unduh hasil PDF untuk diteruskan manual. Hasil final juga tersedia bagi dosen sesuai kode.',
        UserRole.bap =>
          'BAP adalah unit pemeriksa izin. Tinjau bukti, rentang tanggal, dan kode dosen sebelum memutuskan. Berita Acara Perkuliahan merupakan dokumen kegiatan, bukan akun penerima.',
        UserRole.lecturer =>
          'Hanya hasil final yang ditujukan ke kode akunmu ditampilkan. Hasil tersedia tidak berarti presensi sudah berubah.',
      };

      return LeaveShell(
        title: title,
        chat: chat,
        onLogout: widget.onLogout,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Banner bergaya konsisten dengan beranda Mahasiswa & Dosen.
            Entrance(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: user.role == UserRole.bap
                        ? const [Color(0xFF7B1525), Color(0xFFBD2134)]
                        : const [Color(0xFF123C80), Color(0xFF166AB1)],
                  ),
                  border: Border.all(color: AppTheme.ink, width: 3),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFB9C3C4), offset: Offset(4, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InfoChip(roleBadge, onDark: true),
                        InfoChip('Akun: ${user.nim}', onDark: true),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: AppTheme.pixel(11, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: Color(0xFFEBF4FF),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ResponsiveCards(
                      minWidth: 96,
                      maximum: 3,
                      children: [
                        _heroStat('TOTAL IZIN', '${rows.length}', 'kotak masuk'),
                        _heroStat(
                          user.role == UserRole.lecturer
                              ? 'DISETUJUI'
                              : 'MENUNGGU BAP',
                          user.role == UserRole.lecturer
                              ? '$approvedCount'
                              : '$pendingCount',
                          user.role == UserRole.lecturer
                              ? 'hasil final'
                              : 'antrean aktif',
                        ),
                        _heroStat(
                          user.role == UserRole.student
                              ? 'PERLU REVISI'
                              : 'SELESAI',
                          user.role == UserRole.student
                              ? '$revisionCount'
                              : '$approvedCount',
                          user.role == UserRole.student
                              ? 'perbaikan'
                              : 'disetujui BAP',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Entrance(
              delay: 60,
              child: PixelPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LeaveNotice(),
                    if (user.role == UserRole.student) ...[
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.blue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          AppMotion.route(
                            LeaveForm(repository: widget.repository, chat: chat),
                          ),
                        ),
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Buat pengajuan izin'),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (rows.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _filterPill(
                            'Semua (${rows.length})',
                            selected: _filter == null,
                            color: AppTheme.blue,
                            onTap: () => setState(() => _filter = null),
                          ),
                          for (final st in LeaveStatus.values)
                            if (rows.any((r) => r.status == st))
                              _filterPill(
                                '${st.label} (${rows.where((r) => r.status == st).length})',
                                selected: _filter == st,
                                color: _statusStyle(st).$1,
                                onTap: () => setState(() => _filter = st),
                              ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    AnimatedSize(
                      duration: AppMotion.duration(context, 220),
                      curve: Curves.easeOutCubic,
                      child: filtered.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                rows.isEmpty
                                    ? 'Belum ada pengajuan di kotak masuk ini.'
                                    : 'Tidak ada pengajuan dengan status ini.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppTheme.muted),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < filtered.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  _leaveCard(context, filtered[i]),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _heroStat(String label, String value, String caption) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .14),
      border: Border.all(color: Colors.white.withValues(alpha: .3), width: 2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: Color(0xFFE0ECFA),
          ),
        ),
        const SizedBox(height: 6),
        Text(value, style: AppTheme.pixel(13, color: Colors.white)),
        const SizedBox(height: 4),
        Text(
          caption,
          style: const TextStyle(fontSize: 9, color: Color(0xFFE0ECFA)),
        ),
      ],
    ),
  );

  Widget _filterPill(
    String label, {
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) => Material(
    color: selected ? color : Colors.white,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.ink : color.withValues(alpha: .4),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    ),
  );

  Widget _leaveCard(BuildContext context, LeaveRequest row) {
    final (color, icon) = _statusStyle(row.status);
    return Material(
      color: const Color(0xFFF8FBFF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          AppMotion.route(
            LeaveDetail(repository: widget.repository, id: row.id, chat: chat),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFD2E1F0), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${row.id} · versi ${row.version}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 13, color: color),
                        const SizedBox(width: 4),
                        Text(
                          row.status.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppTheme.muted,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${row.draft.value('Nama')} · ${row.studentId}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.blue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${row.draft.value('Jenis izin')} · ${row.draft.value('Tanggal mulai')} s/d ${row.draft.value('Tanggal akhir')} · ${row.draft.classes.length} kelas',
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
              if (row.note.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Catatan: ${row.note}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
