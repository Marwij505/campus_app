// Panel-panel khusus dashboard dosen dengan tema retro pixel yang seragam
// dengan dashboard mahasiswa (ProfilePanel, StudyProgressPanel, dll.).

import 'package:flutter/material.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import '../../data/dashboard_models.dart';
import '../../data/lecturer_models.dart';
import '../../shared/pixel_widgets.dart';
import 'dashboard_widgets.dart';

/// Kartu profil dosen di bagian atas beranda, mengikuti gaya ProfilePanel mahasiswa.
class LecturerProfilePanel extends StatelessWidget {
  const LecturerProfilePanel({
    super.key,
    required this.profile,
    required this.workload,
    required this.fallbackCode,
  });

  final LecturerProfile? profile;
  final LecturerWorkload workload;
  final String fallbackCode;

  @override
  Widget build(BuildContext context) {
    final isThesis = profile?.isThesisAdvisor ?? false;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF123C80), Color(0xFF166AB1)],
        ),
        border: Border.all(color: AppTheme.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0xFFB9C3C4), offset: Offset(4, 4)),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final identity = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .12),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Icon(
                      isThesis ? Icons.school_outlined : Icons.badge_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InfoChip(
                          profile?.roleLabel ?? 'Dosen Akademik',
                          onDark: true,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          profile?.name ?? 'Profil Dosen',
                          style: AppTheme.pixel(10, color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Kode: ${profile?.code ?? fallbackCode} · NIDN: ${profile?.nidn ?? '—'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${profile?.faculty ?? 'Fakultas: —'} · ${profile?.department ?? 'Prodi: —'}',
                          style: const TextStyle(
                            color: Color(0xFFCFE4FB),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoChip('Status: ${profile?.status ?? '—'}', onDark: true),
                  InfoChip(
                    'Jabatan: ${profile?.academicRank ?? '—'}',
                    onDark: true,
                  ),
                  InfoChip(
                    'Homebase: ${profile?.homebase ?? '—'}',
                    onDark: true,
                  ),
                  InfoChip('Beban: ${workload.totalCredits} SKS', onDark: true),
                ],
              ),
            ],
          );

          final stats = ResponsiveCards(
            minWidth: 92,
            maximum: isThesis ? 4 : 3,
            children: [
              _stat('MATA KULIAH', '${workload.totalCourses}', 'diampu'),
              _stat('MAHASISWA PA', '${workload.paTotal}', 'perwalian'),
              if (isThesis) ...[
                _stat('BIMBINGAN TA', '${workload.thesisActive}', 'mahasiswa'),
                _stat(
                  'REVIEW TA',
                  '${workload.thesisPendingReviews}',
                  'menunggu',
                ),
              ] else
                _stat('KELAS', '${workload.totalClasses}', 'aktif'),
            ],
          );

          if (bounds.maxWidth < 760) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [identity, const SizedBox(height: 18), stats],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 6, child: identity),
              const SizedBox(width: 24),
              Expanded(flex: 4, child: stats),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String label, String value, String caption) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .12),
      border: Border.all(color: Colors.white.withValues(alpha: .28), width: 2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Color(0xFFCFE4FB),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(value, style: AppTheme.pixel(13, color: Colors.white)),
        const SizedBox(height: 4),
        Text(
          caption,
          style: const TextStyle(fontSize: 9, color: Color(0xFFCFE4FB)),
        ),
      ],
    ),
  );
}

/// Panel ringkasan beban mengajar, perwalian, dan (jika pembimbing TA) progres TA.
class LecturerWorkloadPanel extends StatelessWidget {
  const LecturerWorkloadPanel({
    super.key,
    required this.workload,
    required this.isThesisAdvisor,
  });

  final LecturerWorkload workload;
  final bool isThesisAdvisor;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: isThesisAdvisor
        ? 'RINGKASAN AKADEMIK & TA'
        : 'RINGKASAN AKADEMIK DOSEN',
    icon: Icons.trending_up,
    action: DashboardAction(
      'Cara baca',
      () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cara membaca ringkasan dosen'),
          content: SingleChildScrollView(
            child: Text(
              isThesisAdvisor
                  ? 'Pertemuan mengajar membandingkan realisasi pertemuan terhadap target 14 pertemuan per kelas. '
                        'Persetujuan KRS PA menunjukkan jumlah mahasiswa perwalian yang sudah disetujui. '
                        'Bimbingan TA aktif dibandingkan terhadap kuota pembimbingan maksimal. '
                        'Review TA menampilkan jumlah draf/proposal yang menunggu tindak lanjut.'
                  : 'Pertemuan mengajar membandingkan realisasi pertemuan terhadap target 14 pertemuan per kelas. '
                        'Input nilai menampilkan kelas yang komponen nilainya sudah lengkap. '
                        'Persetujuan KRS PA menunjukkan mahasiswa bimbingan akademik yang sudah disetujui.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
      icon: Icons.info_outline,
    ),
    child: ResponsiveCards(
      minWidth: 180,
      children: [
        _MetricCard(
          title: 'PERTEMUAN MENGAJAR',
          icon: Icons.co_present_outlined,
          value: '${workload.completedMeetings}',
          suffix: '/${workload.targetMeetings} sesi',
          progress: safeRatio(
            workload.completedMeetings,
            workload.targetMeetings,
          ),
          color: AppTheme.blue,
          caption: '${workload.totalStudents} total mahasiswa',
        ),
        _MetricCard(
          title: 'PERSETUJUAN KRS PA',
          icon: Icons.fact_check_outlined,
          value: '${workload.paApproved}',
          suffix: '/${workload.paTotal} mhs',
          progress: safeRatio(workload.paApproved, workload.paTotal),
          color: const Color(0xFF1AA95A),
          caption:
              '${workload.paTotal - workload.paApproved} menunggu tindak lanjut',
        ),
        if (isThesisAdvisor) ...[
          _MetricCard(
            title: 'KUOTA BIMBINGAN TA',
            icon: Icons.school_outlined,
            value: '${workload.thesisActive}',
            suffix: '/${workload.thesisCapacity} mhs',
            progress: safeRatio(workload.thesisActive, workload.thesisCapacity),
            color: const Color(0xFF873DD1),
            caption: '${workload.thesisReadyDefense} siap sidang',
          ),
          _MetricCard(
            title: 'REVIEW TA MENUNGGU',
            icon: Icons.rate_review_outlined,
            value: '${workload.thesisPendingReviews}',
            suffix: ' berkas',
            progress: safeRatio(
              workload.thesisPendingReviews,
              workload.thesisActive == 0 ? 1 : workload.thesisActive,
            ),
            color: const Color(0xFFED7D21),
            caption: 'Proposal & draf bab TA',
          ),
        ] else ...[
          _MetricCard(
            title: 'INPUT NILAI KELAS',
            icon: Icons.grading_outlined,
            value: '${workload.gradedClasses}',
            suffix: '/${workload.totalClasses} kelas',
            progress: safeRatio(workload.gradedClasses, workload.totalClasses),
            color: const Color(0xFFED7D21),
            caption: 'Komponen UTS & tugas',
          ),
          _MetricCard(
            title: 'KEHADIRAN KELAS',
            icon: Icons.groups_outlined,
            value: (workload.attendanceRate * 100).toStringAsFixed(0),
            suffix: '%',
            progress: workload.attendanceRate.clamp(0.0, 1.0),
            color: const Color(0xFF873DD1),
            caption: 'Rata-rata seluruh kelas',
          ),
        ],
      ],
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.icon,
    required this.value,
    required this.suffix,
    required this.progress,
    required this.color,
    this.caption,
  });

  final String title;
  final IconData icon;
  final String value;
  final String suffix;
  final double? progress;
  final Color color;
  final String? caption;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FCFD),
      border: Border.all(color: const Color(0xFFD5E0ED), width: 2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 4,
          children: [
            Text(value, style: AppTheme.pixel(14, color: AppTheme.ink)),
            Text(
              suffix,
              style: const TextStyle(fontSize: 10, color: AppTheme.muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress ?? 0),
          duration: AppMotion.duration(context, 420),
          curve: Curves.easeOutCubic,
          builder: (context, val, _) => LinearProgressIndicator(
            value: val,
            minHeight: 7,
            backgroundColor: const Color(0xFFE1E9EC),
            color: color,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 8),
          Text(
            caption!,
            style: const TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
        ],
      ],
    ),
  );
}

/// Daftar mata kuliah & kelas yang diampu dosen.
class LecturerCoursesPanel extends StatelessWidget {
  const LecturerCoursesPanel({
    super.key,
    required this.courses,
    required this.onOpen,
  });

  final List<LecturerCourseClass> courses;
  final ValueChanged<LecturerCourseClass> onOpen;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'MATA KULIAH DIAMPU',
    icon: Icons.menu_book_outlined,
    child: courses.isEmpty
        ? const DashboardEmpty(
            title: 'Belum ada mata kuliah diampu',
            icon: Icons.menu_book_outlined,
          )
        : Column(
            children: [
              for (var i = 0; i < courses.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _CourseCard(course: courses[i], onTap: () => onOpen(courses[i])),
              ],
            ],
          ),
  );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.onTap});

  final LecturerCourseClass course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = safeRatio(course.completedMeetings, course.totalMeetings) ?? 0;
    return _InteractivePixelCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${course.code} · ${course.title} (Kelas ${course.classCode})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InfoChip(
                course.gradeSubmitted ? 'Nilai Terisi' : 'Belum Input Nilai',
                color: course.gradeSubmitted
                    ? const Color(0xFF198754)
                    : const Color(0xFFED7D21),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppTheme.muted),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${course.scheduleText} · ${course.room} · ${course.method}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoChip('${course.credits} SKS'),
              InfoChip('${course.studentCount} Mahasiswa'),
              InfoChip(
                'Pertemuan ${course.completedMeetings}/${course.totalMeetings}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: AppMotion.duration(context, 420),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) => LinearProgressIndicator(
              value: val,
              minHeight: 6,
              backgroundColor: const Color(0xFFE1E9EC),
              color: AppTheme.blue,
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar mahasiswa bimbingan akademik (PA) dengan status KRS dan filter interaktif.
class AcademicAdviseesPanel extends StatefulWidget {
  const AcademicAdviseesPanel({
    super.key,
    required this.advisees,
    required this.onOpen,
  });

  final List<AcademicAdvisee> advisees;
  final ValueChanged<AcademicAdvisee> onOpen;

  @override
  State<AcademicAdviseesPanel> createState() => _AcademicAdviseesPanelState();
}

enum _PaFilter {
  all,
  studyMonitoring,
  ipsDrop,
  pending,
  approved,
  revision,
  graduated,
}

class _AcademicAdviseesPanelState extends State<AcademicAdviseesPanel> {
  _PaFilter _filter = _PaFilter.all;
  String _query = '';
  bool _sortByName = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final alertAdvisees = widget.advisees.where((a) => a.hasIpsDrop).toList();
    final monitoringList =
        widget.advisees.where((a) => a.isUnderStudyMonitoring).toList();
    final graduatedCount = widget.advisees.where((a) => a.isGraduated).length;

    final filtered = widget.advisees.where((a) {
      final passFilter = switch (_filter) {
        _PaFilter.all => true,
        _PaFilter.studyMonitoring => a.isUnderStudyMonitoring,
        _PaFilter.ipsDrop => a.hasIpsDrop,
        _PaFilter.pending =>
            !a.isGraduated && a.krsStatus == KrsApprovalStatus.pending,
        _PaFilter.approved =>
            !a.isGraduated && a.krsStatus == KrsApprovalStatus.approved,
        _PaFilter.revision =>
            !a.isGraduated && a.krsStatus == KrsApprovalStatus.revision,
        _PaFilter.graduated => a.isGraduated,
      };
      if (!passFilter) return false;
      if (q.isEmpty) return true;
      return a.name.toLowerCase().contains(q) ||
          a.nim.toLowerCase().contains(q) ||
          a.interestCluster.toLowerCase().contains(q) ||
          a.monitoringTier.label.toLowerCase().contains(q) ||
          'semester ${a.semester}'.contains(q);
    }).toList();

    if (_sortByName) {
      filtered.sort((a, b) => a.name.compareTo(b.name));
    } else {
      filtered.sort((a, b) {
        final aScore =
            (a.monitoringTier == StudyMonitoringTier.criticalDo ? 8 : 0) +
            (a.hasIpsDrop ? 4 : 0) +
            (a.isUnderStudyMonitoring ? 2 : 0) +
            (a.isGraduated ? -5 : a.krsStatus.index);
        final bScore =
            (b.monitoringTier == StudyMonitoringTier.criticalDo ? 8 : 0) +
            (b.hasIpsDrop ? 4 : 0) +
            (b.isUnderStudyMonitoring ? 2 : 0) +
            (b.isGraduated ? -5 : b.krsStatus.index);
        return bScore.compareTo(aScore);
      });
    }

    return DashboardPanel(
      title: 'MAHASISWA BIMBINGAN AKADEMIK (PA)',
      icon: Icons.supervisor_account_outlined,
      action: DashboardAction(
        _sortByName ? 'Urut: Nama' : 'Urut: Prioritas',
        () => setState(() => _sortByName = !_sortByName),
        icon: Icons.swap_vert,
      ),
      child: widget.advisees.isEmpty
          ? const DashboardEmpty(
              title: 'Belum ada mahasiswa bimbingan PA',
              icon: Icons.supervisor_account_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (alertAdvisees.isNotEmpty || monitoringList.isNotEmpty) ...[
                  _PaNotificationBanner(
                    alertAdvisees: alertAdvisees,
                    monitoringCount: monitoringList.length,
                    criticalDoCount: monitoringList
                        .where(
                          (a) =>
                              a.monitoringTier == StudyMonitoringTier.criticalDo,
                        )
                        .length,
                    onOpen: widget.onOpen,
                  ),
                  const SizedBox(height: 12),
                ],
                _PanelSearchField(
                  controller: _searchCtrl,
                  hint:
                      'Cari nama, NIM, peminatan, batas DO, atau semester 9-14...',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChipButton(
                      label: 'Semua (${widget.advisees.length})',
                      selected: _filter == _PaFilter.all,
                      onTap: () => setState(() => _filter = _PaFilter.all),
                    ),
                    _FilterChipButton(
                      label: 'Pantauan Masa Studi (${monitoringList.length})',
                      selected: _filter == _PaFilter.studyMonitoring,
                      color: const Color(0xFF7B3FD1),
                      onTap: () => setState(
                        () => _filter = _PaFilter.studyMonitoring,
                      ),
                    ),
                    _FilterChipButton(
                      label: 'IPS Turun (${alertAdvisees.length})',
                      selected: _filter == _PaFilter.ipsDrop,
                      color: AppTheme.red,
                      onTap: () => setState(() => _filter = _PaFilter.ipsDrop),
                    ),
                    _FilterChipButton(
                      label:
                          'Menunggu (${widget.advisees.where((a) => !a.isGraduated && a.krsStatus == KrsApprovalStatus.pending).length})',
                      selected: _filter == _PaFilter.pending,
                      color: const Color(0xFFED7D21),
                      onTap: () => setState(() => _filter = _PaFilter.pending),
                    ),
                    _FilterChipButton(
                      label:
                          'Disetujui (${widget.advisees.where((a) => !a.isGraduated && a.krsStatus == KrsApprovalStatus.approved).length})',
                      selected: _filter == _PaFilter.approved,
                      color: const Color(0xFF198754),
                      onTap: () => setState(() => _filter = _PaFilter.approved),
                    ),
                    _FilterChipButton(
                      label:
                          'Revisi (${widget.advisees.where((a) => !a.isGraduated && a.krsStatus == KrsApprovalStatus.revision).length})',
                      selected: _filter == _PaFilter.revision,
                      color: AppTheme.red,
                      onTap: () => setState(() => _filter = _PaFilter.revision),
                    ),
                    _FilterChipButton(
                      label: 'Lulusan ($graduatedCount)',
                      selected: _filter == _PaFilter.graduated,
                      color: const Color(0xFF198754),
                      onTap: () =>
                          setState(() => _filter = _PaFilter.graduated),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedSize(
                  duration: AppMotion.duration(context, 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: AppMotion.duration(context, 220),
                    child: filtered.isEmpty
                        ? const DashboardEmpty(
                            key: ValueKey('pa-empty'),
                            title: 'Tidak ada mahasiswa yang cocok',
                            message:
                                'Ubah kata kunci pencarian atau pilih filter lain.',
                          )
                        : Column(
                            key: ValueKey('pa-${_filter.name}-$_query-$_sortByName'),
                            children: [
                              for (var i = 0; i < filtered.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                _PaCard(
                                  advisee: filtered[i],
                                  onTap: () => widget.onOpen(filtered[i]),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _PaNotificationBanner extends StatelessWidget {
  const _PaNotificationBanner({
    required this.alertAdvisees,
    required this.monitoringCount,
    required this.criticalDoCount,
    required this.onOpen,
  });

  final List<AcademicAdvisee> alertAdvisees;
  final int monitoringCount;
  final int criticalDoCount;
  final ValueChanged<AcademicAdvisee> onOpen;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4F4),
      border: Border.all(color: AppTheme.red, width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0x18D92D20), offset: Offset(3, 3)),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.notifications_active_rounded,
              size: 16,
              color: AppTheme.red,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'PANTAUAN MASA STUDI (SMT 9–14) & NOTIFIKASI PA · $monitoringCount PANTAUAN'
                '${criticalDoCount > 0 ? ' ($criticalDoCount KRITIS DO)' : ''} · ${alertAdvisees.length} IPS TURUN',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.red,
                ),
              ),
            ),
          ],
        ),
        if (alertAdvisees.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final a in alertAdvisees) ...[
            InkWell(
              onTap: () => onOpen(a),
              child: Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(
                    color: AppTheme.red.withValues(alpha: .45),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${a.name} (Smt ${a.semester}) · IPS ${a.ipsDropAlert!.previousIps.toStringAsFixed(2)} → ${a.ipsDropAlert!.currentIps.toStringAsFixed(2)} (-${a.ipsDropAlert!.dropAmount.toStringAsFixed(2)})',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Alasan utama: ${a.ipsDropAlert!.causes.first}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppTheme.muted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InfoChip(
                      a.ipsDropAlert!.severity,
                      color: a.ipsDropAlert!.severity == 'Kritis'
                          ? AppTheme.red
                          : const Color(0xFFED7D21),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: AppTheme.muted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    ),
  );
}

class _PaCard extends StatelessWidget {
  const _PaCard({required this.advisee, required this.onTap});

  final AcademicAdvisee advisee;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = switch (advisee.krsStatus) {
      KrsApprovalStatus.approved => ('Disetujui', const Color(0xFF198754)),
      KrsApprovalStatus.pending => ('Menunggu ACC', const Color(0xFFED7D21)),
      KrsApprovalStatus.revision => ('Perlu Revisi', AppTheme.red),
    };
    final alert = advisee.ipsDropAlert;
    return _InteractivePixelCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${advisee.name} (${advisee.nim})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InfoChip(statusLabel, color: statusColor),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppTheme.muted),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (advisee.monitoringTier != StudyMonitoringTier.normal)
                InfoChip(
                  advisee.isGraduated
                      ? 'Lulus / Yudisium'
                      : '${advisee.monitoringTier.label} · Smt ${advisee.semester}/${advisee.maxSemesters}',
                  color: switch (advisee.monitoringTier) {
                    StudyMonitoringTier.criticalDo => AppTheme.red,
                    StudyMonitoringTier.studyWarning => const Color(0xFFED7D21),
                    StudyMonitoringTier.extendedStudy =>
                      const Color(0xFF7B3FD1),
                    StudyMonitoringTier.graduated => const Color(0xFF198754),
                    StudyMonitoringTier.normal => AppTheme.blue,
                  },
                ),
              InfoChip(advisee.interestCluster, color: AppTheme.blue),
              if (alert != null && !advisee.isGraduated)
                InfoChip(
                  'IPS Turun -${alert.dropAmount.toStringAsFixed(2)}',
                  color: AppTheme.red,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Semester ${advisee.semester} · IPK ${advisee.gpa.toStringAsFixed(2)}'
            '${advisee.latestIps == null ? '' : ' · IPS ${advisee.latestIps!.toStringAsFixed(2)}'}'
            ' · ${advisee.passedCredits > 0 ? 'Lulus ${advisee.passedCredits}/${advisee.requiredCredits} SKS' : '${advisee.takenCredits} SKS'}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
          const SizedBox(height: 4),
          Text(advisee.note, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

/// Profil lengkap mahasiswa bimbingan PA: ringkasan akademik, notifikasi penurunan IPS
/// beserta penyebab & permasalahan, grafik IPK & IPS per semester, serta clustering peminatan.
class PaStudentProfileSection extends StatelessWidget {
  const PaStudentProfileSection({super.key, required this.advisee});

  final AcademicAdvisee advisee;

  @override
  Widget build(BuildContext context) {
    final alert = advisee.ipsDropAlert;
    final progress = advisee.requiredCredits > 0
        ? (advisee.passedCredits / advisee.requiredCredits).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Ringkasan Akademik Lengkap
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F9FE),
            border: Border.all(color: AppTheme.ink, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PROFIL AKADEMIK MAHASISWA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.blue,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoChip(advisee.studyStatus, color: advisee.isFinalYear ? const Color(0xFF7B3FD1) : AppTheme.blue),
                  InfoChip('IPK ${advisee.gpa.toStringAsFixed(2)}'),
                  if (advisee.latestIps != null)
                    InfoChip(
                      'IPS Terakhir ${advisee.latestIps!.toStringAsFixed(2)}',
                      color: alert != null ? AppTheme.red : const Color(0xFF198754),
                    ),
                  if (advisee.attendanceRate != null)
                    InfoChip(
                      'Kehadiran ${(advisee.attendanceRate! * 100).round()}%',
                      color: advisee.attendanceRate! < 0.75
                          ? AppTheme.red
                          : const Color(0xFF198754),
                    ),
                  InfoChip(
                    'Mengulang: ${advisee.retakeCount} MK',
                    color: advisee.retakeCount > 0
                        ? const Color(0xFFED7D21)
                        : AppTheme.muted,
                  ),
                  InfoChip(
                    'SKS KRS: ${advisee.takenCredits}/${advisee.maxCredits}',
                    color: advisee.exceedsMaxCredits
                        ? AppTheme.red
                        : AppTheme.blue,
                  ),
                ],
              ),
              if (advisee.entryYear != null ||
                  advisee.lastConsultation != null ||
                  advisee.phone != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${advisee.major}'
                  '${advisee.entryYear == null ? '' : ' · Angkatan ${advisee.entryYear}'}'
                  '${advisee.lastConsultation == null ? '' : ' · Konsultasi terakhir: ${advisee.lastConsultation}'}'
                  '${advisee.phone == null ? '' : ' · Kontak: ${advisee.phone}'}',
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.muted),
                ),
              ],
              if (advisee.passedCredits > 0) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progres SKS Lulus: ${advisee.passedCredits}/${advisee.requiredCredits} SKS',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Sisa ${advisee.remainingCredits} SKS',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFDCE7F2),
                  valueColor: AlwaysStoppedAnimation(
                    advisee.isFinalYear
                        ? const Color(0xFF7B3FD1)
                        : AppTheme.blue,
                  ),
                ),
              ],
            ],
          ),
        ),

        // 1B. Kartu Pantauan Masa Studi (Smt 9-14) & Percepatan Kelulusan
        if (advisee.isUnderStudyMonitoring || advisee.isGraduated) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: advisee.isGraduated
                  ? const Color(0xFFF0FDF4)
                  : advisee.monitoringTier == StudyMonitoringTier.criticalDo
                  ? const Color(0xFFFFF4F4)
                  : const Color(0xFFF8F5FF),
              border: Border.all(
                color: switch (advisee.monitoringTier) {
                  StudyMonitoringTier.criticalDo => AppTheme.red,
                  StudyMonitoringTier.studyWarning => const Color(0xFFED7D21),
                  StudyMonitoringTier.extendedStudy => const Color(0xFF7B3FD1),
                  StudyMonitoringTier.graduated => const Color(0xFF198754),
                  StudyMonitoringTier.normal => AppTheme.blue,
                },
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      advisee.isGraduated
                          ? Icons.school_rounded
                          : Icons.hourglass_bottom_rounded,
                      size: 16,
                      color: switch (advisee.monitoringTier) {
                        StudyMonitoringTier.criticalDo => AppTheme.red,
                        StudyMonitoringTier.studyWarning =>
                          const Color(0xFFED7D21),
                        StudyMonitoringTier.extendedStudy =>
                          const Color(0xFF7B3FD1),
                        StudyMonitoringTier.graduated =>
                          const Color(0xFF198754),
                        StudyMonitoringTier.normal => AppTheme.blue,
                      },
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        advisee.isGraduated
                            ? 'STATUS KELULUSAN · SELESAI PANTAUAN'
                            : 'PANTAUAN MASA STUDI & PERCEPATAN KELULUSAN',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    InfoChip(
                      advisee.monitoringTier.label,
                      color: switch (advisee.monitoringTier) {
                        StudyMonitoringTier.criticalDo => AppTheme.red,
                        StudyMonitoringTier.studyWarning =>
                          const Color(0xFFED7D21),
                        StudyMonitoringTier.extendedStudy =>
                          const Color(0xFF7B3FD1),
                        StudyMonitoringTier.graduated =>
                          const Color(0xFF198754),
                        StudyMonitoringTier.normal => AppTheme.blue,
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  advisee.isGraduated
                      ? 'Mahasiswa telah dinyatakan Lulus / Yudisium dan otomatis keluar dari daftar pantauan masa studi aktif.'
                      : 'Semester berjalan: ${advisee.semester}/${advisee.maxSemesters} '
                            '(sisa ${advisee.remainingSemesters} semester menuju batas studi) · '
                            'Sisa SKS kelulusan: ${advisee.remainingCredits} SKS.',
                  style: const TextStyle(fontSize: 11, height: 1.45),
                ),
              ],
            ),
          ),
        ],

        // 2. Notifikasi Penurunan IPS & Analisis Permasalahan Mahasiswa
        if (alert != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4F4),
              border: Border.all(color: AppTheme.red, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: AppTheme.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'NOTIFIKASI PENURUNAN IPS (${alert.severity.toUpperCase()})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.red,
                        ),
                      ),
                    ),
                    InfoChip(
                      'Smt ${alert.fromSemester}→${alert.toSemester}: -${alert.dropAmount.toStringAsFixed(2)}',
                      color: AppTheme.red,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  alert.summary,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Alasan IPS Turun:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.red,
                  ),
                ),
                const SizedBox(height: 4),
                for (final cause in alert.causes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '• $cause',
                      style: const TextStyle(fontSize: 11, height: 1.4),
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Permasalahan Mahasiswa:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF9A3412),
                  ),
                ),
                const SizedBox(height: 4),
                for (final issue in alert.studentIssues)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '• $issue',
                      style: const TextStyle(fontSize: 11, height: 1.4),
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFED7D21)),
                  ),
                  child: Text(
                    'Rekomendasi Dosen PA: ${alert.recommendation}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // 3. Grafik Tren IPK & IPS per Semester
        if (advisee.semesterHistory.isNotEmpty) ...[
          const SizedBox(height: 14),
          PaGpaTrendChart(history: advisee.semesterHistory),
        ],

        // 4. Rincian Mata Kuliah KRS yang Diajukan (Validasi KRS Dosen PA)
        if (advisee.proposedCourses.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: advisee.exceedsMaxCredits ? AppTheme.red : AppTheme.ink,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 16,
                      color: AppTheme.blue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'RINCIAN MATA KULIAH KRS DIAJUKAN (${advisee.proposedCourses.length} MK)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.blue,
                        ),
                      ),
                    ),
                    InfoChip(
                      '${advisee.takenCredits}/${advisee.maxCredits} SKS',
                      color: advisee.exceedsMaxCredits
                          ? AppTheme.red
                          : const Color(0xFF198754),
                    ),
                  ],
                ),
                if (advisee.krsSubmissionDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Pengajuan: ${advisee.krsSubmissionDate}',
                    style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                  ),
                ],
                if (advisee.exceedsMaxCredits) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Peringatan: SKS diajukan melebihi batas maksimal IPK. Minta revisi KRS sebelum ACC.',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.red,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                for (final mk in advisee.proposedCourses)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FAFD),
                      border: Border.all(color: const Color(0xFFD2E1F0)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${mk.code} · ${mk.name} (${mk.classSection})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${mk.schedule} · ${mk.room}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InfoChip('${mk.credits} SKS', color: AppTheme.blue),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],

        // 5. Clustering Peminatan & Mata Kuliah Peminatan
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppTheme.ink, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.hub_outlined,
                    size: 16,
                    color: AppTheme.blue,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'CLUSTERING PEMINATAN & MATA KULIAH',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.blue,
                      ),
                    ),
                  ),
                  if (advisee.clusterMatchScore != null)
                    InfoChip(
                      'Kecocokan ${(advisee.clusterMatchScore! * 100).round()}%',
                      color: const Color(0xFF198754),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Cluster Peminatan: ${advisee.interestCluster}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (advisee.clusterCourses.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final c in advisee.clusterCourses)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: c.status == 'Mengulang'
                          ? const Color(0xFFFFF4F4)
                          : const Color(0xFFF7FAFD),
                      border: Border.all(
                        color: c.status == 'Mengulang'
                            ? AppTheme.red.withValues(alpha: .5)
                            : const Color(0xFFD2E1F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.code} · ${c.title}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${c.credits} SKS · ${c.status}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InfoChip(
                          'Nilai ${c.grade}',
                          color: c.status == 'Mengulang'
                              ? AppTheme.red
                              : c.grade.startsWith('A')
                              ? const Color(0xFF198754)
                              : AppTheme.blue,
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Grafik garis ganda IPK Kumulatif & IPS per Semester (mendukung hingga Semester 9+).
class PaGpaTrendChart extends StatelessWidget {
  const PaGpaTrendChart({super.key, required this.history});

  final List<AdviseeSemesterMetric> history;

  @override
  Widget build(BuildContext context) {
    final sorted = [...history]
      ..sort((a, b) => a.semester.compareTo(b.semester));
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.ink, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart_rounded, size: 16, color: AppTheme.blue),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'GRAFIK TREN IPK & IPS PER SEMESTER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.blue,
                  ),
                ),
              ),
              _legendDot(AppTheme.blue, 'IPK'),
              const SizedBox(width: 10),
              _legendDot(const Color(0xFFED7D21), 'IPS'),
              const SizedBox(width: 10),
              _legendDot(AppTheme.red, 'Turun'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 170,
            width: double.infinity,
            child: CustomPaint(painter: _PaGpaChartPainter(sorted)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < sorted.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: i > 0 && sorted[i - 1].ips - sorted[i].ips >= 0.30
                        ? const Color(0xFFFFF4F4)
                        : const Color(0xFFF6FAFE),
                    border: Border.all(
                      color: i > 0 && sorted[i - 1].ips - sorted[i].ips >= 0.30
                          ? AppTheme.red
                          : const Color(0xFFD2E1F0),
                    ),
                  ),
                  child: Text(
                    'S${sorted[i].semester}: IPS ${sorted[i].ips.toStringAsFixed(2)} · IPK ${sorted[i].ipk.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: i > 0 && sorted[i - 1].ips - sorted[i].ips >= 0.30
                          ? AppTheme.red
                          : AppTheme.ink,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
    ],
  );
}

class _PaGpaChartPainter extends CustomPainter {
  _PaGpaChartPainter(this.points);

  final List<AdviseeSemesterMetric> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const leftPad = 32.0;
    const rightPad = 14.0;
    const topPad = 12.0;
    const bottomPad = 24.0;
    final chartW = (size.width - leftPad - rightPad).clamp(1.0, double.infinity);
    final chartH = (size.height - topPad - bottomPad).clamp(1.0, double.infinity);

    final gridPaint = Paint()
      ..color = const Color(0xFFD8E4F0)
      ..strokeWidth = 1;

    // Garis acuan skala 1.0 - 4.0
    for (final level in [4.0, 3.0, 2.0, 1.0]) {
      final y = topPad + chartH * (1 - level / 4.0);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: level.toStringAsFixed(1),
          style: const TextStyle(fontSize: 9, color: AppTheme.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    Offset pos(int index, double value) {
      final x = points.length == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * index / (points.length - 1));
      final clamped = value.clamp(0.0, 4.0);
      final y = topPad + chartH * (1 - clamped / 4.0);
      return Offset(x, y);
    }

    final ipkPath = Path();
    final ipsPath = Path();
    for (var i = 0; i < points.length; i++) {
      final pIpk = pos(i, points[i].ipk);
      final pIps = pos(i, points[i].ips);
      if (i == 0) {
        ipkPath.moveTo(pIpk.dx, pIpk.dy);
        ipsPath.moveTo(pIps.dx, pIps.dy);
      } else {
        ipkPath.lineTo(pIpk.dx, pIpk.dy);
        ipsPath.lineTo(pIps.dx, pIps.dy);
      }
    }

    canvas.drawPath(
      ipkPath,
      Paint()
        ..color = AppTheme.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawPath(
      ipsPath,
      Paint()
        ..color = const Color(0xFFED7D21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    for (var i = 0; i < points.length; i++) {
      final pIpk = pos(i, points[i].ipk);
      final pIps = pos(i, points[i].ips);
      final isDrop = i > 0 && (points[i - 1].ips - points[i].ips) >= 0.30;

      canvas.drawCircle(pIpk, 3.5, Paint()..color = AppTheme.blue);
      canvas.drawCircle(
        pIps,
        isDrop ? 5.0 : 3.5,
        Paint()..color = isDrop ? AppTheme.red : const Color(0xFFED7D21),
      );

      final label = TextPainter(
        text: TextSpan(
          text: 'S${points[i].semester}',
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: isDrop ? FontWeight.bold : FontWeight.normal,
            color: isDrop ? AppTheme.red : AppTheme.muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(pIps.dx - label.width / 2, size.height - bottomPad + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PaGpaChartPainter oldDelegate) =>
      oldDelegate.points != points;
}

/// Panel khusus Dosen Pembimbing TA: daftar mahasiswa bimbingan skripsi/TA dengan filter.
class ThesisAdviseesPanel extends StatefulWidget {
  const ThesisAdviseesPanel({
    super.key,
    required this.advisees,
    required this.onOpen,
  });

  final List<ThesisAdvisee> advisees;
  final ValueChanged<ThesisAdvisee> onOpen;

  @override
  State<ThesisAdviseesPanel> createState() => _ThesisAdviseesPanelState();
}

class _ThesisAdviseesPanelState extends State<ThesisAdviseesPanel> {
  String _filter = 'all';
  String _query = '';
  bool _sortByProgressDesc = true;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.advisees.where((a) {
      if (_filter == 'ready' && a.stage != ThesisStage.readyDefense) {
        return false;
      }
      if (_filter == 'progress' && a.stage == ThesisStage.readyDefense) {
        return false;
      }
      if (q.isEmpty) return true;
      return a.name.toLowerCase().contains(q) ||
          a.nim.toLowerCase().contains(q) ||
          a.title.toLowerCase().contains(q);
    }).toList();

    if (_sortByProgressDesc) {
      filtered.sort((a, b) => b.progress.compareTo(a.progress));
    } else {
      filtered.sort((a, b) => a.name.compareTo(b.name));
    }

    return DashboardPanel(
      title: 'MAHASISWA BIMBINGAN TUGAS AKHIR (TA)',
      icon: Icons.school_outlined,
      action: DashboardAction(
        _sortByProgressDesc ? 'Urut: Progres' : 'Urut: Nama',
        () => setState(() => _sortByProgressDesc = !_sortByProgressDesc),
        icon: Icons.swap_vert,
      ),
      child: widget.advisees.isEmpty
          ? const DashboardEmpty(
              title: 'Belum ada mahasiswa bimbingan TA',
              icon: Icons.school_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PanelSearchField(
                  controller: _searchCtrl,
                  hint: 'Cari nama, NIM, atau judul TA...',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChipButton(
                      label: 'Semua (${widget.advisees.length})',
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                    ),
                    _FilterChipButton(
                      label:
                          'Dalam Bimbingan (${widget.advisees.where((a) => a.stage != ThesisStage.readyDefense).length})',
                      selected: _filter == 'progress',
                      color: const Color(0xFF873DD1),
                      onTap: () => setState(() => _filter = 'progress'),
                    ),
                    _FilterChipButton(
                      label:
                          'Siap Sidang (${widget.advisees.where((a) => a.stage == ThesisStage.readyDefense).length})',
                      selected: _filter == 'ready',
                      color: const Color(0xFF198754),
                      onTap: () => setState(() => _filter = 'ready'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedSize(
                  duration: AppMotion.duration(context, 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: AppMotion.duration(context, 220),
                    child: filtered.isEmpty
                        ? const DashboardEmpty(
                            key: ValueKey('ta-empty'),
                            title: 'Tidak ada mahasiswa TA yang cocok',
                            message:
                                'Ubah kata kunci pencarian atau pilih filter lain.',
                          )
                        : Column(
                            key: ValueKey(
                              'ta-$_filter-$_query-$_sortByProgressDesc',
                            ),
                            children: [
                              for (var i = 0; i < filtered.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _ThesisCard(
                                  advisee: filtered[i],
                                  onTap: () => widget.onOpen(filtered[i]),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _PanelSearchField extends StatelessWidget {
  const _PanelSearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    style: const TextStyle(fontSize: 11),
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.blue),
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Hapus pencarian',
              icon: const Icon(Icons.close, size: 16),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
    ),
  );
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = AppTheme.blue,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: AnimatedContainer(
      duration: AppMotion.duration(context, 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? color : Colors.white,
        border: Border.all(
          color: selected ? AppTheme.ink : color.withValues(alpha: .35),
          width: 2,
        ),
        boxShadow: selected
            ? const [BoxShadow(color: AppTheme.ink, offset: Offset(2, 2))]
            : const [],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: selected ? Colors.white : color,
        ),
      ),
    ),
  );
}

class _InteractivePixelCard extends StatefulWidget {
  const _InteractivePixelCard({
    required this.onTap,
    required this.child,
    this.background = const Color(0xFFF8FBFF),
    this.border = const Color(0xFFD5E0ED),
  });

  final VoidCallback onTap;
  final Widget child;
  final Color background;
  final Color border;

  @override
  State<_InteractivePixelCard> createState() => _InteractivePixelCardState();
}

class _InteractivePixelCardState extends State<_InteractivePixelCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = _hovered && !_pressed;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.99 : 1.0,
          duration: AppMotion.duration(context, 120),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, 160),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(
              0,
              active ? -2 : (_pressed ? 1 : 0),
              0,
            ),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _hovered ? Colors.white : widget.background,
              border: Border.all(
                color: _hovered ? AppTheme.blue : widget.border,
                width: 2,
              ),
              boxShadow: active
                  ? const [
                      BoxShadow(
                        color: Color(0xFFB9C8D9),
                        offset: Offset(3, 3),
                      ),
                    ]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _ThesisCard extends StatelessWidget {
  const _ThesisCard({required this.advisee, required this.onTap});

  final ThesisAdvisee advisee;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (stageLabel, stageColor) = switch (advisee.stage) {
      ThesisStage.proposal => ('Proposal', const Color(0xFFED7D21)),
      ThesisStage.chapter1To3 => ('Bab 1-3', AppTheme.blue),
      ThesisStage.research => ('Penelitian', const Color(0xFF873DD1)),
      ThesisStage.finalDraft => ('Bab 4-5', const Color(0xFF174C8A)),
      ThesisStage.readyDefense => ('Siap Sidang', const Color(0xFF198754)),
    };

    return _InteractivePixelCard(
      onTap: onTap,
      background: const Color(0xFFFBF9FF),
      border: const Color(0xFFD9CFEF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${advisee.name} (${advisee.nim})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InfoChip(stageLabel, color: stageColor),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppTheme.muted),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            advisee.title,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoChip(advisee.roleInThesis),
              InfoChip('Terakhir: ${advisee.lastGuidanceDate}'),
              InfoChip(advisee.pendingAction, color: const Color(0xFFED7D21)),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: advisee.progress.clamp(0.0, 1.0)),
            duration: AppMotion.duration(context, 420),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) => Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: val,
                    minHeight: 7,
                    backgroundColor: const Color(0xFFE6E0F0),
                    color: stageColor,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${(val * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel jadwal bimbingan, seminar proposal, dan sidang TA.
class ThesisSchedulePanel extends StatelessWidget {
  const ThesisSchedulePanel({
    super.key,
    required this.items,
    required this.onAll,
    this.onAdd,
  });

  final List<ThesisScheduleItem> items;
  final VoidCallback onAll;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    title: 'JADWAL BIMBINGAN & SIDANG TA',
    icon: Icons.event_available_outlined,
    action: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (onAdd != null)
          DashboardAction('Tambah', onAdd, icon: Icons.add),
        DashboardAction('Semua', onAll),
      ],
    ),
    child: items.isEmpty
        ? const DashboardEmpty(
            title: 'Belum ada jadwal TA',
            icon: Icons.event_available_outlined,
          )
        : Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FBFF),
                    border: Border.all(
                      color: const Color(0xFFD5E0ED),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${items[i].studentName} (${items[i].nim})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          InfoChip(
                            items[i].type,
                            color: items[i].type == 'Sidang Skripsi'
                                ? AppTheme.red
                                : const Color(0xFF873DD1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        items[i].topic,
                        style: const TextStyle(fontSize: 11),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${items[i].dateLabel} · ${items[i].timeLabel} · ${items[i].location}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
  );
}

/// Skeleton loading bergaya retro pixel dengan animasi denyut halus.
class LecturerSkeletonLoader extends StatefulWidget {
  const LecturerSkeletonLoader({super.key});

  @override
  State<LecturerSkeletonLoader> createState() => _LecturerSkeletonLoaderState();
}

class _LecturerSkeletonLoaderState extends State<LecturerSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.45,
      upperBound: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 0.8;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LinearProgressIndicator(minHeight: 3),
        const SizedBox(height: 12),
        PixelPanel(
          color: const Color(0xFFF5F8FA),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(width: 200, height: 14),
              const SizedBox(height: 10),
              _bar(width: double.infinity, height: 11),
              const SizedBox(height: 8),
              _bar(width: 260, height: 11),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PixelPanel(
          color: const Color(0xFFF5F8FA),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _bar(width: 140, height: 28),
              _bar(width: 160, height: 28),
              _bar(width: 130, height: 28),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _bar({required double width, required double height}) => Container(
    width: width,
    height: height,
    color: const Color(0xFFDCE5EC).withValues(alpha: _pulse.value),
  );
}
