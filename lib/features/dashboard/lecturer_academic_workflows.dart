// Dua modul alur kerja terpisah & terstruktur untuk Dosen:
// 1) GradeInputWorkflowPanel: Input & finalisasi nilai mahasiswa (Tugas, UTS, UAS, Presensi -> Nilai Huruf)
// 2) AttendanceWorkflowPanel: Presensi kelas per pertemuan (Hadir/Izin/Sakit/Alpha) + Berita Acara Perkuliahan (BAP)

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/lecturer_models.dart';
import 'dashboard_widgets.dart';

/// Satu baris nilai mahasiswa pada modul Input Nilai.
class StudentGradeEntry {
  StudentGradeEntry({
    required this.nim,
    required this.name,
    required this.task,
    required this.midterm,
    required this.finalExam,
    required this.attendance,
  });

  final String nim;
  final String name;
  double task; // Bobot 20%
  double midterm; // Bobot 30%
  double finalExam; // Bobot 35%
  double attendance; // Bobot 15%

  double get finalScore =>
      (task * 0.20) + (midterm * 0.30) + (finalExam * 0.35) + (attendance * 0.15);

  String get letterGrade {
    final s = finalScore;
    if (s >= 85) return 'A';
    if (s >= 80) return 'A-';
    if (s >= 75) return 'B+';
    if (s >= 70) return 'B';
    if (s >= 65) return 'B-';
    if (s >= 60) return 'C+';
    if (s >= 55) return 'C';
    if (s >= 45) return 'D';
    return 'E';
  }
}

/// Status kehadiran satu mahasiswa pada modul Presensi Kelas.
enum AttendanceMark {
  present('H', 'Hadir', Color(0xFF198754)),
  excused('I', 'Izin', AppTheme.blue),
  sick('S', 'Sakit', Color(0xFFED7D21)),
  absent('A', 'Alpha', AppTheme.red);

  const AttendanceMark(this.code, this.label, this.color);
  final String code;
  final String label;
  final Color color;
}

class StudentAttendanceEntry {
  StudentAttendanceEntry({
    required this.nim,
    required this.name,
    this.mark = AttendanceMark.present,
  });

  final String nim;
  final String name;
  AttendanceMark mark;
}

List<(String, String)> _sampleRosterForCourse(
  LecturerCourseClass course,
  List<AcademicAdvisee> advisees,
) {
  final list = <(String, String)>[
    for (final a in advisees.where((a) => !a.isGraduated).take(6))
      (a.nim, a.name),
  ];
  if (list.length < 5) {
    const fallback = [
      ('20240801001', 'Reifan Ardissa'),
      ('20240803067', 'Salsabila Hamka'),
      ('20230801041', 'Dimas Wahyu Pratama'),
      ('20240801089', 'Budi Santoso'),
      ('20240801099', 'Zahra Aulia'),
      ('20250801018', 'Amanda Putri Lestari'),
    ];
    for (final item in fallback) {
      if (!list.any((e) => e.$1 == item.$1)) list.add(item);
    }
  }
  return list;
}

// =============================================================================
// 1. MODUL INPUT NILAI KELAS
// =============================================================================

class GradeInputWorkflowPanel extends StatefulWidget {
  const GradeInputWorkflowPanel({
    super.key,
    required this.courses,
    required this.advisees,
    required this.onSubmitGrades,
  });

  final List<LecturerCourseClass> courses;
  final List<AcademicAdvisee> advisees;
  final Future<void> Function(LecturerCourseClass course, double classAverage)
  onSubmitGrades;

  @override
  State<GradeInputWorkflowPanel> createState() =>
      _GradeInputWorkflowPanelState();
}

class _GradeInputWorkflowPanelState extends State<GradeInputWorkflowPanel> {
  int _selectedIdx = 0;
  final Map<String, List<StudentGradeEntry>> _gradeSheets = {};

  LecturerCourseClass? get _selectedCourse =>
      widget.courses.isEmpty ? null : widget.courses[_selectedIdx];

  List<StudentGradeEntry> _sheetFor(LecturerCourseClass c) {
    final key = '${c.code}-${c.classCode}';
    return _gradeSheets.putIfAbsent(key, () {
      final roster = _sampleRosterForCourse(c, widget.advisees);
      return [
        for (var i = 0; i < roster.length; i++)
          StudentGradeEntry(
            nim: roster[i].$1,
            name: roster[i].$2,
            task: c.gradeSubmitted ? (82 + (i * 3) % 15).toDouble() : 78.0,
            midterm: c.gradeSubmitted ? (76 + (i * 4) % 18).toDouble() : 72.0,
            finalExam: c.gradeSubmitted ? (80 + (i * 5) % 16).toDouble() : 75.0,
            attendance: (88 + (i * 2) % 12).toDouble(),
          ),
      ];
    });
  }

  Future<void> _editStudentGrade(StudentGradeEntry entry) async {
    final taskCtrl = TextEditingController(text: entry.task.round().toString());
    final utsCtrl = TextEditingController(
      text: entry.midterm.round().toString(),
    );
    final uasCtrl = TextEditingController(
      text: entry.finalExam.round().toString(),
    );
    final absCtrl = TextEditingController(
      text: entry.attendance.round().toString(),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Input Nilai · ${entry.name}',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _scoreField(taskCtrl, 'Nilai Tugas (Bobot 20%)'),
              const SizedBox(height: 10),
              _scoreField(utsCtrl, 'Nilai UTS (Bobot 30%)'),
              const SizedBox(height: 10),
              _scoreField(uasCtrl, 'Nilai UAS (Bobot 35%)'),
              const SizedBox(height: 10),
              _scoreField(absCtrl, 'Nilai Kehadiran (Bobot 15%)'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan Nilai'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        entry.task = _parseScore(taskCtrl.text, entry.task);
        entry.midterm = _parseScore(utsCtrl.text, entry.midterm);
        entry.finalExam = _parseScore(uasCtrl.text, entry.finalExam);
        entry.attendance = _parseScore(absCtrl.text, entry.attendance);
      });
    }
    taskCtrl.dispose();
    utsCtrl.dispose();
    uasCtrl.dispose();
    absCtrl.dispose();
  }

  Widget _scoreField(TextEditingController c, String label) => TextField(
    controller: c,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: label,
      hintText: '0 - 100',
      border: const OutlineInputBorder(),
    ),
  );

  double _parseScore(String raw, double fallback) {
    final parsed = double.tryParse(raw.trim());
    if (parsed == null) return fallback;
    return parsed.clamp(0.0, 100.0);
  }

  @override
  Widget build(BuildContext context) {
    final course = _selectedCourse;
    if (course == null) {
      return const DashboardEmpty(
        title: 'Belum ada kelas untuk input nilai',
        icon: Icons.grading_outlined,
      );
    }

    final sheet = _sheetFor(course);
    final avg =
        sheet.fold<double>(0, (s, e) => s + e.finalScore) / sheet.length;
    final aCount = sheet.where((e) => e.letterGrade.startsWith('A')).length;
    final bCount = sheet.where((e) => e.letterGrade.startsWith('B')).length;
    final cOrLower = sheet.length - aCount - bCount;
    final gradedCount = widget.courses.where((c) => c.gradeSubmitted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Header & Bobot Penilaian
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F9FE),
            border: Border.all(color: AppTheme.ink, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.grading_rounded, color: AppTheme.blue, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'MODUL INPUT & FINALISASI NILAI MAHASISWA',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.blue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoChip(
                    'Kelas Terisi: $gradedCount/${widget.courses.length}',
                    color: gradedCount == widget.courses.length
                        ? const Color(0xFF198754)
                        : const Color(0xFFED7D21),
                  ),
                  const InfoChip(
                    'Bobot: Tugas 20% · UTS 30% · UAS 35% · Absen 15%',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Pilih Kelas
        const Text(
          '1. PILIH KELAS MATA KULIAH',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < widget.courses.length; i++)
              ChoiceChip(
                selected: _selectedIdx == i,
                label: Text(
                  '${widget.courses[i].code} (${widget.courses[i].classCode}) · '
                  '${widget.courses[i].gradeSubmitted ? 'Terisi' : 'Belum'}',
                  style: const TextStyle(fontSize: 11),
                ),
                onSelected: (_) => setState(() => _selectedIdx = i),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. Ringkasan Kelas Terpilih
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppTheme.ink, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${course.code} · ${course.title} (Kelas ${course.classCode})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoChip(
                    course.gradeSubmitted
                        ? 'Status: Nilai Terisi'
                        : 'Status: Belum Finalisasi',
                    color: course.gradeSubmitted
                        ? const Color(0xFF198754)
                        : const Color(0xFFED7D21),
                  ),
                  InfoChip('Rata-rata: ${avg.toStringAsFixed(1)}'),
                  InfoChip('Nilai A: $aCount', color: const Color(0xFF198754)),
                  InfoChip('Nilai B: $bCount', color: AppTheme.blue),
                  InfoChip(
                    'Nilai C/D/E: $cOrLower',
                    color: cOrLower > 0 ? AppTheme.red : AppTheme.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Daftar Input Nilai Mahasiswa
        const Text(
          '2. DAFTAR KOMPONEN NILAI MAHASISWA (KLIK UBAH UNTUK EDIT)',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        for (final entry in sheet)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFD2E1F0), width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.name} (${entry.nim})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tugas: ${entry.task.round()} · UTS: ${entry.midterm.round()} · '
                        'UAS: ${entry.finalExam.round()} · Absen: ${entry.attendance.round()}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    InfoChip(
                      '${entry.finalScore.toStringAsFixed(1)} (${entry.letterGrade})',
                      color: entry.letterGrade.startsWith('A')
                          ? const Color(0xFF198754)
                          : entry.letterGrade.startsWith('B')
                          ? AppTheme.blue
                          : AppTheme.red,
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 26),
                      ),
                      onPressed: () => _editStudentGrade(entry),
                      child: const Text(
                        'Ubah Nilai',
                        style: TextStyle(fontSize: 10.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

        const SizedBox(height: 12),
        DashboardAction(
          course.gradeSubmitted
              ? 'Perbarui & Simpan Ulang Nilai ${course.code}'
              : 'Simpan & Finalisasi Nilai ${course.code} (${course.classCode})',
          () => widget.onSubmitGrades(course, avg),
          icon: Icons.verified_outlined,
        ),
      ],
    );
  }
}

// =============================================================================
// 2. MODUL PRESENSI KELAS & BERITA ACARA PERKULIAHAN (BAP)
// =============================================================================

class AttendanceWorkflowPanel extends StatefulWidget {
  const AttendanceWorkflowPanel({
    super.key,
    required this.courses,
    required this.advisees,
    required this.courseLogs,
    required this.leaveInboxCount,
    required this.onSaveAttendance,
  });

  final List<LecturerCourseClass> courses;
  final List<AcademicAdvisee> advisees;
  final Map<String, List<String>> courseLogs;
  final int leaveInboxCount;
  final Future<void> Function(
    LecturerCourseClass course,
    String topic,
    int presentCount,
    int totalCount,
  )
  onSaveAttendance;

  @override
  State<AttendanceWorkflowPanel> createState() =>
      _AttendanceWorkflowPanelState();
}

class _AttendanceWorkflowPanelState extends State<AttendanceWorkflowPanel> {
  int _selectedIdx = 0;
  final Map<String, List<StudentAttendanceEntry>> _attendanceSheets = {};
  final _topicCtrl = TextEditingController();

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  LecturerCourseClass? get _selectedCourse =>
      widget.courses.isEmpty ? null : widget.courses[_selectedIdx];

  List<StudentAttendanceEntry> _sheetFor(LecturerCourseClass c) {
    final key = '${c.code}-${c.classCode}';
    return _attendanceSheets.putIfAbsent(key, () {
      final roster = _sampleRosterForCourse(c, widget.advisees);
      return [
        for (final item in roster)
          StudentAttendanceEntry(nim: item.$1, name: item.$2),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final course = _selectedCourse;
    if (course == null) {
      return const DashboardEmpty(
        title: 'Belum ada kelas untuk presensi',
        icon: Icons.how_to_reg_outlined,
      );
    }

    final key = '${course.code}-${course.classCode}';
    final sheet = _sheetFor(course);
    final present = sheet.where((e) => e.mark == AttendanceMark.present).length;
    final excused = sheet.where((e) => e.mark == AttendanceMark.excused).length;
    final sick = sheet.where((e) => e.mark == AttendanceMark.sick).length;
    final absent = sheet.where((e) => e.mark == AttendanceMark.absent).length;
    final nextMeeting = (course.completedMeetings + 1).clamp(
      1,
      course.totalMeetings,
    );
    final logs = widget.courseLogs[key] ?? const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Header Presensi & Integrasi Izin BAP
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            border: Border.all(color: const Color(0xFF198754), width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.how_to_reg_rounded,
                    color: Color(0xFF198754),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'MODUL PRESENSI KELAS & BERITA ACARA PERKULIAHAN (BAP)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF198754),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoChip(
                    'Pertemuan Berikutnya: Ke-$nextMeeting/${course.totalMeetings}',
                    color: const Color(0xFF198754),
                  ),
                  InfoChip(
                    'Kotak Masuk Izin BAP: ${widget.leaveInboxCount} surat',
                    color: AppTheme.blue,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Pilih Kelas
        const Text(
          '1. PILIH KELAS PERKULIAHAN',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < widget.courses.length; i++)
              ChoiceChip(
                selected: _selectedIdx == i,
                label: Text(
                  '${widget.courses[i].code} (${widget.courses[i].classCode}) · '
                  'P${widget.courses[i].completedMeetings}/${widget.courses[i].totalMeetings}',
                  style: const TextStyle(fontSize: 11),
                ),
                onSelected: (_) => setState(() => _selectedIdx = i),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. Rekap Kehadiran Real-time + Tombol Semua Hadir
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppTheme.ink, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${course.code} · ${course.title} (${course.scheduleText} · ${course.room})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InfoChip('Hadir: $present', color: const Color(0xFF198754)),
                  InfoChip('Izin: $excused', color: AppTheme.blue),
                  InfoChip('Sakit: $sick', color: const Color(0xFFED7D21)),
                  InfoChip('Alpha: $absent', color: AppTheme.red),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      for (final e in sheet) {
                        e.mark = AttendanceMark.present;
                      }
                    }),
                    child: const Text(
                      'Tandai Semua Hadir',
                      style: TextStyle(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Daftar Presensi Mahasiswa (H / I / S / A)
        const Text(
          '2. DAFTAR HADIR MAHASISWA (H = HADIR, I = IZIN, S = SAKIT, A = ALPHA)',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        for (final entry in sheet)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFD2E1F0), width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        entry.nim,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    for (final mark in AttendanceMark.values)
                      InkWell(
                        onTap: () => setState(() => entry.mark = mark),
                        child: Container(
                          width: 30,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: entry.mark == mark
                                ? mark.color
                                : Colors.white,
                            border: Border.all(
                              color: entry.mark == mark
                                  ? mark.color
                                  : const Color(0xFFCBD5E1),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            mark.code,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: entry.mark == mark
                                  ? Colors.white
                                  : AppTheme.ink,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

        const SizedBox(height: 12),

        // 5. Form Berita Acara Perkuliahan (BAP)
        const Text(
          '3. BERITA ACARA PERKULIAHAN (BAP) PERTEMUAN',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _topicCtrl,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Materi / Topik Pertemuan Ke-$nextMeeting',
            hintText:
                'Contoh: Pembahasan Normalisasi Database & Latihan Query SQL',
            border: const OutlineInputBorder(),
          ),
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 12),
        DashboardAction(
          'Simpan Presensi & BAP Pertemuan Ke-$nextMeeting',
          () async {
            final topic = _topicCtrl.text.trim().isEmpty
                ? 'Presensi & materi pertemuan ke-$nextMeeting tercatat.'
                : _topicCtrl.text.trim();
            await widget.onSaveAttendance(
              course,
              topic,
              present,
              sheet.length,
            );
            if (mounted) {
              _topicCtrl.clear();
              setState(() {});
            }
          },
          icon: Icons.save_outlined,
        ),

        if (logs.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'RIWAYAT BAP PERTEMUAN TERCATAT',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.blue,
            ),
          ),
          const SizedBox(height: 6),
          for (final log in logs)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $log', style: const TextStyle(fontSize: 11)),
            ),
        ],
      ],
    );
  }
}
