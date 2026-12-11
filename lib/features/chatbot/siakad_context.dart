// Penyusun konteks & penjawab lokal khusus SIAKAD agar ChatBot (baik mode AI lokal
// maupun mode terpandu) selalu menjawab spesifik dari data SIAKAD aktif pengguna
// dan tidak mengambil informasi dari luar.

import '../../data/dashboard_models.dart';
import '../../data/lecturer_models.dart';
import '../../data/student_profile.dart';
import '../leave/leave_models.dart';
import 'chat_models.dart';
import 'chat_policy.dart';

/// Tombol bantuan cepat di sidebar/drawer chatbot yang disesuaikan dengan peran aktif.
class RoleHelpItem {
  const RoleHelpItem({
    required this.label,
    required this.iconName,
    this.prompt,
    this.actionTopic,
  });

  final String label;
  final String iconName;
  final String? prompt;
  final HelpTopic? actionTopic;
}

class SiakadKnowledge {
  const SiakadKnowledge({
    required this.roleLabel,
    required this.accountId,
    required this.greetingName,
    required this.quickPrompts,
    required this.profileSummary,
    this.welcomeMessage,
    this.helpItems = const [],
    this.studentData,
    this.lecturerProfile,
    this.lecturerWorkload,
    this.courses = const [],
    this.schedules = const [],
    this.paAdvisees = const [],
    this.thesisAdvisees = const [],
    this.thesisSchedules = const [],
    this.announcements = const [],
    this.news = const [],
    this.guides = const [],
    this.leaveRequests = const [],
    this.leaveCount = 0,
    this.isLecturer = false,
    this.isThesisAdvisor = false,
    this.paFocusOnly = false,
    this.now,
  });

  final String roleLabel;
  final String accountId;
  final String greetingName;
  final List<(String, String)> quickPrompts;
  final String profileSummary;
  final String? welcomeMessage;
  final List<RoleHelpItem> helpItems;
  final DashboardData? studentData;
  final LecturerProfile? lecturerProfile;
  final LecturerWorkload? lecturerWorkload;
  final List<LecturerCourseClass> courses;
  final List<ClassSchedule> schedules;
  final List<AcademicAdvisee> paAdvisees;
  final List<ThesisAdvisee> thesisAdvisees;
  final List<ThesisScheduleItem> thesisSchedules;
  final List<CampusNotice> announcements;
  final List<CampusNotice> news;
  final List<CampusGuide> guides;
  final List<LeaveRequest> leaveRequests;
  final int leaveCount;
  final bool isLecturer;
  final bool isThesisAdvisor;
  final bool paFocusOnly;
  final DateTime? now;

  /// Menyusun konteks SIAKAD terfokus sesuai pertanyaan agar AI lokal tetap
  /// cepat, akurat, dan tidak melebihi batas token.
  String contextForQuery(String query) {
    final v = ChatPolicy.normalize(query);
    final sections = <String>[
      if (paFocusOnly)
        '[FOKUS_PERAN: DOSEN_PA] Jawab HANYA seputar lingkungan kampus dan peran Dosen PA (Pembimbing).',
      profileSummary,
      'Jumlah data Izin Online di kotak masuk sesi ini: $leaveCount.',
    ];

    final mentionedPa = _findPaByQuery(v);
    final mentionedTa = _findTaByQuery(v);
    final mentionedCourse = _findCoursesByQuery(v);

    final askCourses =
        mentionedCourse.isNotEmpty ||
        _match(v, r'mata kuliah|matkul|mk|ampu|kelas|nilai|presensi|sks|pertemuan|kehadiran|beban');
    final askSchedule = _match(v, r'jadwal|mengajar|kuliah|hari ini|besok|ruang|hybrid|tatap muka');
    final askPa =
        mentionedPa.isNotEmpty ||
        _match(
          v,
          r'pa|perwalian|krs|acc|revisi|bimbingan akademik|semester 9|smt 9|mahasiswa akhir|peminatan|cluster|clustering|ips turun|penurunan ips|grafik|permasalahan|mengulang',
        );
    final askTa =
        mentionedTa.isNotEmpty ||
        _match(v, r'ta|tugas akhir|skripsi|sidang|sempro|proposal|pembimbing|bimbingan|bab|review|kuota');
    final askLeave = _match(v, r'izin|bap|surat|kotak masuk|antrean');
    final askInfo = _match(
      v,
      r'pengumuman|berita|info|panduan|pedoman|aturan|prosedur|rubrik|syarat|hibah|workshop|template',
    );
    final general =
        !askCourses && !askSchedule && !askPa && !askTa && !askLeave && !askInfo;

    if ((askCourses || general) && courses.isNotEmpty) {
      sections.add(_coursesText());
    }
    if ((askSchedule || general) && schedules.isNotEmpty) {
      sections.add(_schedulesText());
    }
    if ((askPa || general) && paAdvisees.isNotEmpty) {
      sections.add(_paText());
    }
    if ((askTa || general) && thesisAdvisees.isNotEmpty) {
      sections.add(_taText());
    }
    if ((askTa || askSchedule || general) && thesisSchedules.isNotEmpty) {
      sections.add(_taSchedulesText());
    }
    if ((askLeave || general) && leaveRequests.isNotEmpty) {
      sections.add(_leaveRequestsText());
    }
    if ((askInfo || general) && announcements.isNotEmpty) {
      sections.add(_noticesText('Pengumuman SIAKAD', announcements));
    }
    if ((askInfo || general) && news.isNotEmpty && (askInfo || isLecturer)) {
      sections.add(_noticesText('Berita Kampus', news));
    }
    if ((askInfo || askTa || askPa) && guides.isNotEmpty) {
      sections.add(_guidesText());
    }

    sections.add(SiakadContextBuilder.appCatalog);
    return sections.join('\n\n');
  }

  /// Mengembalikan jawaban langsung 100% akurat dari data SIAKAD/Supabase aktif
  /// untuk pertanyaan data terstruktur (agar tidak lambat dan tidak salah/halusinasi
  /// saat diproses model AI lokal berukuran kecil). Mengembalikan `null` bila
  /// pertanyaan bersifat bebas/analitis sehingga tepat diteruskan ke AI lokal.
  String? exactDataAnswer(String query) {
    final v = ChatPolicy.normalize(query);
    // Pertanyaan konseptual/tips/saran umum diteruskan ke AI lokal agar lebih luwes.
    if (_match(
      v,
      r'^(bagaimana cara|tips|saran|strategi|jelaskan alur|bagaimana alur|mengapa penting)\b',
    )) {
      return null;
    }
    return _matchStructuredData(v);
  }

  /// Jawaban spesifik di Mode Terpandu (tanpa perlu server Ollama aktif),
  /// mengambil langsung bagian data SIAKAD yang relevan dengan pertanyaan user.
  String answerLocally(String query) {
    final v = ChatPolicy.normalize(query);
    final exact = _matchStructuredData(v);
    if (exact != null) return exact;

    // Ringkasan singkat & ramah bila pertanyaan SIAKAD bersifat umum.
    if (isLecturer) {
      return '${_lecturerOverviewAnswer()}\n\n'
          'Ketuk salah satu topik cepat di bawah atau tanyakan spesifik (misal: pantauan masa studi 9+, notifikasi IPS turun, clustering peminatan, PA menunggu ACC, bimbingan TA, siap sidang, jadwal sidang, atau rubrik penilaian TA).';
    }
    return '$profileSummary\n\nKetuk salah satu topik cepat di bawah atau tanyakan spesifik (misal: mata kuliah, jadwal, mahasiswa PA, bimbingan TA, pengumuman, atau panduan).';
  }

  String? _matchStructuredData(String v) {

    // 1. Penjawab khusus data akademik mahasiswa (IPK, IPS, SKS, tagihan, konseling).
    final sd = studentData;
    if (sd != null) {
      final st = sd.student;
      if (_match(v, r'\b(ipk|ips|indeks prestasi|predikat|sks|progres|nilai a)\b')) {
        final p = sd.progress;
        return 'Ringkasan capaian akademik ${st?.name ?? accountId}:\n'
            '• IPK Kumulatif: ${st?.gpa?.toStringAsFixed(2) ?? '—'} (IPS terakhir: ${st?.latestGpa?.toStringAsFixed(2) ?? '—'})\n'
            '• Predikat: ${p.predicate ?? '—'}\n'
            '• SKS Lulus: ${p.passedCredits ?? st?.passedCredits ?? '—'}/${p.requiredCredits ?? 144}\n'
            '• Semester: ${st?.semester ?? p.currentSemester ?? '—'}/${p.maxSemesters ?? 14}\n'
            '• Perolehan Nilai A: ${p.aGrades ?? '—'} dari ${p.gradedCourses ?? '—'} mata kuliah\n'
            '• Dosen PA: ${st?.advisor ?? '—'}';
      }
      if (_match(v, r'tagihan|ukt|spp|bayar|pembayaran')) {
        final bill = sd.outstandingBillCount ?? 0;
        return bill > 0
            ? 'Saat ini terdapat $bill tagihan belum dibayar pada akun ${st?.name ?? accountId}. Silakan buka menu Tagihan atau Pembayaran di SIAKAD.'
            : 'Kabar baik! Tidak ada tagihan tertunggak pada akun ${st?.name ?? accountId} (0 tagihan).';
      }
      if (_match(v, r'konseling')) {
        if (sd.counseling.isEmpty) {
          return 'Belum ada jadwal konseling yang tersedia di SIAKAD saat ini.';
        }
        return 'Jadwal layanan konseling di SIAKAD:\n${sd.counseling.map((c) => '• ${c.day}, ${c.time} — ${c.counselor} (${c.kind}, ${c.method}) [${c.isOpen ? 'Buka' : 'Tutup'}]').join('\n')}';
      }
    }

    // 2. Pencarian spesifik mahasiswa bimbingan (PA / TA) berdasarkan nama atau NIM (khusus dosen).
    if (isLecturer) {
      final matchedTa = _findTaByQuery(v);
      final matchedPa = _findPaByQuery(v);
      if (matchedTa.isNotEmpty || matchedPa.isNotEmpty) {
        final parts = <String>[];
        if (matchedTa.isNotEmpty) {
          parts.add(
            'Detail Mahasiswa Bimbingan TA:\n${matchedTa.map(_formatTaItem).join('\n')}',
          );
          final relatedSchedules = thesisSchedules
              .where((s) => matchedTa.any((t) => t.nim == s.nim))
              .toList();
          if (relatedSchedules.isNotEmpty) {
            parts.add(
              'Jadwal TA terkait:\n${relatedSchedules.map(_formatTaScheduleItem).join('\n')}',
            );
          }
        }
        if (matchedPa.isNotEmpty) {
          parts.add(
            'Profil Lengkap Mahasiswa Perwalian PA:\n${matchedPa.map(_formatPaDetailed).join('\n\n')}',
          );
        }
        return parts.join('\n\n');
      }

      // Pencarian spesifik mata kuliah berdasarkan kode atau nama mata kuliah.
      final matchedCourses = _findCoursesByQuery(v);
      if (matchedCourses.isNotEmpty &&
          !_match(v, r'belum input|semua mata kuliah|daftar mata kuliah')) {
        return 'Detail mata kuliah yang Anda ampu:\n${matchedCourses.map(_formatCourseItem).join('\n')}';
      }

      // 2A. Ringkasan Prioritas Eksekutif Dosen PA/Pembimbing (semua hal mendesak dalam 1 jawaban).
      if (_match(
        v,
        r'prioritas|urgent|mendesak|harus apa|ringkasan eksekutif|agenda penting|perlu ditindak|tindak lanjut hari ini',
      )) {
        return _executivePriorityBriefing();
      }

      // 2B. Analisis Statistik & Peringkat IPK/IPS Mahasiswa PA.
      if (_match(
        v,
        r'rata rata ipk|ipk tertinggi|ipk terendah|statistik pa|analisis pa|peringkat|ranking|performa pa|distribusi',
      )) {
        return _paAnalyticsAnswer();
      }

      // 2C. Daftar Lulusan / Yudisium PA.
      if (_match(v, r'lulusan|sudah lulus|siapa yang lulus|daftar lulus|yudisium')) {
        final grads = paAdvisees.where((a) => a.isGraduated).toList();
        if (grads.isEmpty) {
          return 'Belum ada mahasiswa bimbingan PA yang berstatus Lulus / Yudisium pada periode ini.';
        }
        return 'Daftar Lulusan / Yudisium Bimbingan PA (${grads.length} mahasiswa — otomatis keluar dari Pantauan Masa Studi):\n\n'
            '${grads.map(_formatPaDetailed).join('\n\n')}';
      }

      // 2D. Deteksi Kelebihan SKS & Rincian Pengajuan KRS.
      if (_match(v, r'kelebihan sks|melebihi batas|batas sks|rincian krs')) {
        final overLimit = paAdvisees.where((a) => a.exceedsMaxCredits).toList();
        final withCourses =
            paAdvisees.where((a) => a.proposedCourses.isNotEmpty).toList();
        final parts = <String>[];
        if (overLimit.isNotEmpty) {
          parts.add(
            'PERINGATAN KELEBIHAN SKS (${overLimit.length} mahasiswa melebihi batas IPK):\n'
            '${overLimit.map((a) => '• ${a.name} (${a.nim}) · IPK ${a.gpa.toStringAsFixed(2)} · Diajukan ${a.takenCredits}/${a.maxCredits} SKS — ${a.note}\n  MK Diajukan: ${a.proposedCourses.map((c) => '${c.code} ${c.name} (${c.credits} SKS)').join(', ')}').join('\n')}',
          );
        } else {
          parts.add('Tidak ada pengajuan KRS mahasiswa PA yang melebihi batas SKS maksimal.');
        }
        if (withCourses.isNotEmpty) {
          parts.add(
            'Ringkasan Pengajuan KRS (${withCourses.length} mahasiswa memiliki rincian MK):\n'
            '${withCourses.map((a) => '• ${a.name} (${a.takenCredits}/${a.maxCredits} SKS · ${a.proposedCourses.length} MK)').join('\n')}',
          );
        }
        return parts.join('\n\n');
      }

      // 2E. Analitik Komparasi Before & After Revisi Skripsi (khusus Pembimbing TA).
      if (_match(
        v,
        r'before after|before-after|revisi skripsi|draf revisi|revisi bab|bab menunggu review',
      )) {
        if (!isThesisAdvisor) {
          return 'Akun Anda saat ini berperan sebagai $roleLabel (tanpa modul pemeriksaan revisi skripsi).';
        }
        return _thesisRevisionsSummary();
      }

      // 2F. Rekomendasi Tindak Lanjut Cerdas untuk Mahasiswa Bermasalah.
      if (_match(v, r'rekomendasi|saran tindak lanjut|solusi.*(ips|pa|studi)')) {
        return _smartRecommendationsAnswer();
      }

      // Profil & beban mengajar dosen.
      if (_match(
        v,
        r'profil|biodata|nidn|beban|statistik|ringkasan dosen|kehadiran|homebase|jabatan|lektor|kuota ta|kuota bimbingan',
      )) {
        return _lecturerOverviewAnswer();
      }

      // Notifikasi penurunan IPS, grafik IPK/IPS, & analisis permasalahan mahasiswa PA.
      if (_match(
        v,
        r'ips(?:\s+nya)?\s+turun|penurunan\s+ips|notifikasi.*(ips|ipk|pa|peringatan)|kenapa\s+ips|alasan.*ips|permasalahan\s+mahasiswa|grafik\s+ipk|grafik\s+ips',
      )) {
        final alerts = paAdvisees.where((a) => a.hasIpsDrop).toList();
        if (alerts.isEmpty) {
          return 'Saat ini tidak ada notifikasi penurunan IPS signifikan pada mahasiswa bimbingan PA Anda.';
        }
        return 'Notifikasi Penurunan IPS & Permasalahan Mahasiswa PA (${alerts.length} mahasiswa perlu perhatian):\n\n'
            '${alerts.map(_formatIpsAlertItem).join('\n\n')}\n\n'
            'Ketuk nama mahasiswa di panel Perwalian PA untuk melihat grafik tren IPK & IPS lengkap.';
      }

      // Pantauan Masa Studi (Semester 9–14) & Percepatan Kelulusan bimbingan PA.
      if (_match(
        v,
        r'pantauan masa studi|masa studi|percepatan kelulusan|batas do|studi lanjut|semester (9|10|11|12|13|14)|smt (9|10|11|12|13|14)|mahasiswa akhir|tingkat akhir',
      )) {
        final monitored =
            paAdvisees.where((a) => a.isUnderStudyMonitoring).toList()
              ..sort((a, b) => b.semester.compareTo(a.semester));
        if (monitored.isEmpty) {
          return 'Saat ini tidak ada mahasiswa bimbingan PA aktif pada Pantauan Masa Studi (Semester 9–14).';
        }
        final critical = monitored
            .where((a) => a.monitoringTier == StudyMonitoringTier.criticalDo)
            .length;
        final warning = monitored
            .where((a) => a.monitoringTier == StudyMonitoringTier.studyWarning)
            .length;
        final extended = monitored
            .where((a) => a.monitoringTier == StudyMonitoringTier.extendedStudy)
            .length;
        return 'Pantauan Masa Studi (Smt 9–14) & Percepatan Kelulusan (${monitored.length} mahasiswa aktif · '
            '$critical Kritis Batas DO, $warning Waspada Masa Studi, $extended Studi Lanjut):\n\n'
            '${monitored.map(_formatPaDetailed).join('\n\n')}\n\n'
            'Mahasiswa otomatis keluar dari daftar pantauan ini setelah ditandai Lulus / Yudisium.';
      }

      // Clustering peminatan & mata kuliah mahasiswa PA.
      if (_match(v, r'cluster|clustering|peminatan')) {
        if (paAdvisees.isEmpty) {
          return 'Belum ada data clustering peminatan mahasiswa PA pada akun ini.';
        }
        final grouped = <String, List<AcademicAdvisee>>{};
        for (final a in paAdvisees) {
          grouped.putIfAbsent(a.interestCluster, () => []).add(a);
        }
        final parts = <String>[
          'Clustering Peminatan Mahasiswa Bimbingan PA (${paAdvisees.length} mahasiswa · ${grouped.length} cluster):',
        ];
        for (final entry in grouped.entries) {
          final items = entry.value.map((a) {
            final matchStr = a.clusterMatchScore == null
                ? ''
                : ' · cocok ${(a.clusterMatchScore! * 100).round()}%';
            final mkList = a.clusterCourses.isEmpty
                ? ''
                : '\n    MK Peminatan: ${a.clusterCourses.map((c) => '${c.code} ${c.title} (${c.grade})').join(', ')}';
            return '  • ${a.name} (${a.nim}) · Smt ${a.semester} · IPK ${a.gpa.toStringAsFixed(2)}$matchStr$mkList';
          }).join('\n');
          parts.add('${entry.key} (${entry.value.length} mhs):\n$items');
        }
        return parts.join('\n\n');
      }
    }

    // 3. Penjawab khusus kotak masuk Hasil Izin / antrean BAP.
    if (_match(
      v,
      r'hasil izin|kotak masuk izin|jumlah izin|surat izin mahasiswa|daftar izin|antrean|periksa|pending.*izin',
    )) {
      if (leaveRequests.isEmpty) {
        if (isLecturer) {
          return 'Saat ini kotak masuk Hasil Izin Anda masih kosong ($leaveCount surat izin yang diteruskan dari BAP). '
              'Surat izin mahasiswa yang telah disetujui BAP dengan kode dosen $accountId akan otomatis tampil di menu Hasil Izin.';
        }
        return 'Saat ini terdapat $leaveCount pengajuan pada kotak masuk Izin Online akun Anda.';
      }
      final pending = leaveRequests
          .where((r) => r.status == LeaveStatus.pending)
          .toList();
      final approved = leaveRequests
          .where((r) => r.status == LeaveStatus.approved)
          .toList();
      final revision = leaveRequests
          .where((r) => r.status == LeaveStatus.revision)
          .toList();
      final rejected = leaveRequests
          .where((r) => r.status == LeaveStatus.rejected)
          .toList();
      if (_match(v, r'pending|menunggu|antrean') && !isLecturer) {
        if (pending.isEmpty) {
          return 'Semua pengajuan izin di antrean BAP sudah diperiksa (0 menunggu).';
        }
        return 'Ada ${pending.length} pengajuan izin menunggu pemeriksaan BAP:\n${pending.map(_formatLeaveItem).join('\n')}';
      }
      if (isLecturer) {
        return 'Kotak masuk Hasil Izin ($roleLabel · ${leaveRequests.length} surat):\n'
            '${leaveRequests.map(_formatLeaveItem).join('\n')}\n\n'
            'Buka menu Hasil Izin untuk melihat lampiran PDF resmi dari BAP.';
      }
      return 'Ringkasan antrean Izin Online ($roleLabel):\n'
          '• Total pengajuan: ${leaveRequests.length}\n'
          '• Menunggu BAP: ${pending.length}\n'
          '• Disetujui BAP: ${approved.length}\n'
          '• Perlu perbaikan: ${revision.length}\n'
          '• Ditolak: ${rejected.length}';
    }

    // 4. Penjawab khusus Rubrik / Pedoman TA & Panduan Dosen.
    if (_match(v, r'rubrik|penilaian.*(sempro|sidang|ta)|pedoman|panduan|prosedur')) {
      if (guides.isEmpty) {
        return 'Belum ada dokumen panduan SIAKAD yang dimuat pada akun ini.';
      }
      if (_match(v, r'rubrik|penilaian')) {
        final rubrics = guides
            .where((g) => g.title.toLowerCase().contains('rubrik'))
            .toList();
        if (rubrics.isNotEmpty) {
          return rubrics
              .map((g) => '${g.title}:\n${g.content}')
              .join('\n\n');
        }
      }
      if (_match(v, r'presensi|berita acara')) {
        final presensiGuides = guides
            .where((g) => g.title.toLowerCase().contains('presensi'))
            .toList();
        if (presensiGuides.isNotEmpty) {
          return presensiGuides
              .map((g) => '${g.title}:\n${g.content}')
              .join('\n\n');
        }
      }
      if (_match(v, r'krs|perwalian|validasi')) {
        final krsGuides = guides
            .where((g) => g.title.toLowerCase().contains('krs'))
            .toList();
        if (krsGuides.isNotEmpty) {
          return krsGuides
              .map((g) => '${g.title}:\n${g.content}')
              .join('\n\n');
        }
      }
      return 'Panduan resmi yang tersedia di SIAKAD Anda:\n${guides.map((g) => '• ${g.title}\n${g.content}').join('\n\n')}';
    }

    // 5. Mata Kuliah Diampu, Input Nilai, & Progres Pertemuan (Dosen).
    if (_match(
      v,
      r'mata kuliah|matkul|mk|ampu|input nilai|belum input|sudah input|presensi kelas|pertemuan kelas|nilai kelas',
    )) {
      if (courses.isEmpty) {
        return 'Belum ada data mata kuliah yang tercatat di beranda SIAKAD akun ini.';
      }
      final pendingGrades = courses.where((c) => !c.gradeSubmitted).toList();
      final doneGrades = courses.where((c) => c.gradeSubmitted).toList();
      if (_match(v, r'belum input|belum.*nilai|tunggu.*nilai')) {
        if (pendingGrades.isEmpty) {
          return 'Kabar baik! Semua kelas yang Anda ampu sudah berstatus Nilai Terisi.';
        }
        return 'Ada ${pendingGrades.length} kelas yang belum selesai input nilai:\n'
            '${pendingGrades.map(_formatCourseItem).join('\n')}';
      }
      if (_match(v, r'sudah input|sudah.*nilai|terisi')) {
        if (doneGrades.isEmpty) {
          return 'Belum ada kelas yang berstatus Nilai Terisi saat ini.';
        }
        return 'Ada ${doneGrades.length} kelas yang sudah berstatus Nilai Terisi:\n'
            '${doneGrades.map(_formatCourseItem).join('\n')}';
      }
      if (_match(v, r'input nilai|nilai')) {
        if (pendingGrades.isEmpty) {
          return 'Kabar baik! Semua kelas yang Anda ampu (${courses.length} kelas) sudah berstatus Nilai Terisi.';
        }
        return 'Status input nilai (${doneGrades.length}/${courses.length} kelas terisi).\n'
            'Belum input nilai (${pendingGrades.length} kelas):\n'
            '${pendingGrades.map(_formatCourseItem).join('\n')}';
      }
      if (_match(v, r'presensi|pertemuan')) {
        final w = lecturerWorkload;
        final header = w != null && w.targetMeetings > 0
            ? 'Progres pertemuan semester ini: ${w.completedMeetings}/${w.targetMeetings} pertemuan (rata-rata kehadiran ${(w.attendanceRate * 100).round()}%).\n'
            : 'Progres pertemuan per kelas:\n';
        return '$header${_coursesBullets()}';
      }
      return 'Berikut daftar mata kuliah yang Anda ampu semester ini (${courses.length} kelas):\n${_coursesBullets()}';
    }

    // 6. Perwalian PA & Persetujuan KRS (Dosen).
    if (_match(v, r'perwalian|dosen pa|\bpa\b|acc krs|krs.*(tunggu|acc|revisi|disetujui|belum|sudah)')) {
      if (paAdvisees.isEmpty) {
        return 'Belum ada data mahasiswa bimbingan akademik (PA) pada akun ini.';
      }
      final pendingOnly = paAdvisees
          .where((a) => a.krsStatus == KrsApprovalStatus.pending)
          .toList();
      final revisionOnly = paAdvisees
          .where((a) => a.krsStatus == KrsApprovalStatus.revision)
          .toList();
      final approvedOnly = paAdvisees
          .where((a) => a.krsStatus == KrsApprovalStatus.approved)
          .toList();
      final needsAction = [...pendingOnly, ...revisionOnly];

      if (_match(v, r'revisi') && !_match(v, r'tunggu|menunggu|belum')) {
        if (revisionOnly.isEmpty) {
          return 'Tidak ada mahasiswa bimbingan PA yang berstatus Perlu Revisi saat ini.';
        }
        return 'Mahasiswa PA dengan status Perlu Revisi (${revisionOnly.length} orang):\n'
            '${revisionOnly.map(_formatPaItem).join('\n')}';
      }
      if (_match(v, r'sudah.*(acc|disetujui)|telah.*(acc|disetujui)|disetujui') &&
          !_match(v, r'belum|tunggu|menunggu')) {
        if (approvedOnly.isEmpty) {
          return 'Belum ada mahasiswa PA yang berstatus KRS Disetujui.';
        }
        return 'Mahasiswa PA yang KRS-nya sudah Disetujui (${approvedOnly.length}/${paAdvisees.length} orang):\n'
            '${approvedOnly.map(_formatPaItem).join('\n')}';
      }
      if (_match(v, r'menunggu|tunggu|belum|acc|revisi|tindak lanjut')) {
        if (needsAction.isEmpty) {
          return 'Semua mahasiswa bimbingan PA Anda (${paAdvisees.length} orang) sudah berstatus KRS Disetujui.';
        }
        return 'Ada ${needsAction.length} mahasiswa PA yang perlu tindak lanjut (${pendingOnly.length} menunggu ACC, ${revisionOnly.length} perlu revisi):\n'
            '${needsAction.map(_formatPaItem).join('\n')}';
      }
      return 'Ringkasan mahasiswa bimbingan akademik (PA) Anda (${paAdvisees.length} mahasiswa · ${approvedOnly.length} disetujui, ${pendingOnly.length} menunggu ACC, ${revisionOnly.length} revisi):\n${_paBullets()}';
    }

    // 7. Jadwal Bimbingan, Seminar Proposal, & Sidang TA (Khusus Pembimbing TA).
    if (_match(
      v,
      r'sidang|sempro|seminar proposal|jadwal ta|jadwal bimbingan',
    ) && !_match(v, r'siap sidang')) {
      if (!isThesisAdvisor) {
        return 'Akun Anda saat ini berperan sebagai $roleLabel, sehingga belum memiliki jadwal bimbingan/sidang Tugas Akhir.';
      }
      if (thesisSchedules.isEmpty) {
        return 'Belum ada jadwal bimbingan atau sidang TA yang tercatat saat ini.';
      }
      var filtered = thesisSchedules;
      String scope = 'bimbingan & sidang TA';
      if (_match(v, r'sempro|seminar proposal') && !_match(v, r'sidang skripsi|bimbingan')) {
        filtered = thesisSchedules
            .where((t) => t.type.toLowerCase().contains('proposal'))
            .toList();
        scope = 'Seminar Proposal';
      } else if (_match(v, r'sidang skripsi') && !_match(v, r'sempro|bimbingan')) {
        filtered = thesisSchedules
            .where((t) => t.type.toLowerCase().contains('sidang'))
            .toList();
        scope = 'Sidang Skripsi';
      } else if (_match(v, r'besok')) {
        filtered = thesisSchedules
            .where((t) => t.dateLabel.toLowerCase().contains('besok'))
            .toList();
        scope = 'TA untuk besok';
      } else if (_match(v, r'rabu')) {
        filtered = thesisSchedules
            .where((t) => t.dateLabel.toLowerCase().contains('rabu'))
            .toList();
        scope = 'TA hari Rabu';
      } else if (_match(v, r'jumat')) {
        filtered = thesisSchedules
            .where((t) => t.dateLabel.toLowerCase().contains('jumat'))
            .toList();
        scope = 'TA hari Jumat';
      }
      if (filtered.isEmpty) {
        return 'Tidak ada jadwal $scope yang tercatat. Berikut seluruh jadwal bimbingan & sidang TA Anda:\n${_taSchedulesBullets()}';
      }
      return 'Berikut jadwal $scope Anda (${filtered.length} agenda):\n'
          '${filtered.map(_formatTaScheduleItem).join('\n')}';
    }

    // 8. Mahasiswa Bimbingan TA, Antrean Review/ACC, Filter Tahap & Peran (Khusus Pembimbing TA).
    if (_match(
      v,
      r'bimbingan ta|tugas akhir|skripsi|\bta\b|siap sidang|review ta|antrean ta|acc ta|pembimbing 1|pembimbing 2|bab 1|bab 2|bab 3|bab 4|bab 5|tahap proposal|tahap penelitian',
    )) {
      if (!isThesisAdvisor) {
        return 'Akun Anda saat ini berperan sebagai $roleLabel (tanpa tugas Pembimbing TA). '
            'Untuk layanan akademik, Anda dapat menanyakan jadwal mengajar, mata kuliah diampu, input nilai, atau perwalian PA.';
      }
      if (thesisAdvisees.isEmpty) {
        return 'Belum ada mahasiswa bimbingan TA yang tercatat pada akun ini.';
      }
      if (_match(v, r'siap sidang')) {
        final ready = thesisAdvisees
            .where((a) => a.stage == ThesisStage.readyDefense)
            .toList();
        if (ready.isEmpty) {
          return 'Saat ini belum ada mahasiswa bimbingan TA yang berstatus Siap Sidang.';
        }
        return 'Mahasiswa bimbingan TA yang sudah Siap Sidang (${ready.length} orang):\n'
            '${ready.map(_formatTaItem).join('\n')}';
      }
      if (_match(v, r'pembimbing 1')) {
        final p1 = thesisAdvisees
            .where((a) => a.roleInThesis.toLowerCase().contains('pembimbing 1'))
            .toList();
        return 'Mahasiswa bimbingan TA dengan peran Anda sebagai Pembimbing 1 (${p1.length} orang):\n'
            '${p1.map(_formatTaItem).join('\n')}';
      }
      if (_match(v, r'pembimbing 2')) {
        final p2 = thesisAdvisees
            .where((a) => a.roleInThesis.toLowerCase().contains('pembimbing 2'))
            .toList();
        if (p2.isEmpty) {
          return 'Saat ini tidak ada mahasiswa bimbingan TA dengan peran Pembimbing 2.';
        }
        return 'Mahasiswa bimbingan TA dengan peran Anda sebagai Pembimbing 2 (${p2.length} orang):\n'
            '${p2.map(_formatTaItem).join('\n')}';
      }
      if (_match(v, r'review|antrean|tindak lanjut|acc|revisi|pending')) {
        final w = lecturerWorkload;
        final reviewCount = w?.thesisPendingReviews ?? thesisAdvisees.length;
        return 'Antrean review & tindak lanjut bimbingan TA ($reviewCount review prioritas dari ${thesisAdvisees.length} mahasiswa):\n'
            '${thesisAdvisees.map((a) => '• ${a.name} (${a.nim}) · [${_stageLabel(a.stage)} · ${(a.progress * 100).round()}%]\n  Tindak lanjut: ${a.pendingAction} (bimbingan terakhir: ${a.lastGuidanceDate})').join('\n')}';
      }
      if (_match(v, r'proposal|bab 1|bab 2|bab 3|penelitian|bab 4|bab 5')) {
        final stage = _match(v, r'proposal')
            ? ThesisStage.proposal
            : _match(v, r'bab 1|bab 2|bab 3')
            ? ThesisStage.chapter1To3
            : _match(v, r'penelitian')
            ? ThesisStage.research
            : ThesisStage.finalDraft;
        final matched = thesisAdvisees.where((a) => a.stage == stage).toList();
        if (matched.isEmpty) {
          return 'Tidak ada mahasiswa bimbingan TA yang sedang berada di tahap ${_stageLabel(stage)}.';
        }
        return 'Mahasiswa bimbingan TA pada tahap ${_stageLabel(stage)} (${matched.length} orang):\n'
            '${matched.map(_formatTaItem).join('\n')}';
      }
      final w = lecturerWorkload;
      final cap = w != null && w.thesisCapacity > 0
          ? ' (${w.thesisActive}/${w.thesisCapacity} kuota aktif · ${w.thesisPendingReviews} review menunggu · ${w.thesisReadyDefense} siap sidang)'
          : ' (${thesisAdvisees.length} mahasiswa)';
      return 'Daftar mahasiswa bimbingan Tugas Akhir Anda$cap:\n${_taBullets()}';
    }

    // 9. Jadwal Perkuliahan / Mengajar dengan filter hari ini / besok.
    if (_match(v, r'jadwal|mengajar|kuliah|hari ini|besok')) {
      if (schedules.isEmpty) {
        return 'Belum ada jadwal perkuliahan/mengajar yang tersimpan pada beranda SIAKAD akun ini.';
      }
      final ref = (now ?? DateTime.now()).toLocal();
      final todayDate = DateTime(ref.year, ref.month, ref.day);
      final tomorrowDate = todayDate.add(const Duration(days: 1));

      if (_match(v, r'hari ini') && !_match(v, r'besok')) {
        final todayList = schedules
            .where((s) => _sameDay(s.startsAt.toLocal(), todayDate))
            .toList();
        if (todayList.isEmpty) {
          return 'Tidak ada jadwal ${isLecturer ? 'mengajar' : 'kuliah'} untuk hari ini. Berikut jadwal terdekat Anda:\n${_schedulesBullets()}';
        }
        return 'Jadwal ${isLecturer ? 'mengajar' : 'kuliah'} Anda hari ini (${todayList.length} kelas):\n'
            '${todayList.map(_formatScheduleItem).join('\n')}';
      }
      if (_match(v, r'besok') && !_match(v, r'hari ini')) {
        final tomorrowList = schedules
            .where((s) => _sameDay(s.startsAt.toLocal(), tomorrowDate))
            .toList();
        if (tomorrowList.isEmpty) {
          return 'Tidak ada jadwal ${isLecturer ? 'mengajar' : 'kuliah'} untuk besok. Berikut jadwal terdekat Anda:\n${_schedulesBullets()}';
        }
        return 'Jadwal ${isLecturer ? 'mengajar' : 'kuliah'} Anda besok (${tomorrowList.length} kelas):\n'
            '${tomorrowList.map(_formatScheduleItem).join('\n')}';
      }
      return 'Berikut jadwal ${isLecturer ? 'mengajar' : 'perkuliahan'} terdekat Anda di SIAKAD (${schedules.length} agenda):\n${_schedulesBullets()}';
    }

    // 10. Pengumuman & Berita Kampus.
    if (_match(v, r'pengumuman|berita|workshop|hibah|template')) {
      if (announcements.isEmpty && news.isEmpty) {
        return 'Belum ada pengumuman atau berita kampus yang dimuat di beranda SIAKAD Anda.';
      }
      final parts = <String>[];
      if (announcements.isNotEmpty && !_match(v, r'^berita\b')) {
        parts.add(
          'Pengumuman terbaru:\n${announcements.map((n) => '• ${n.title} (${campusDate(n.publishedAt.toLocal())})\n  ${n.body}').join('\n')}',
        );
      }
      if (news.isNotEmpty &&
          (_match(v, r'berita|workshop|hibah|template') || parts.isEmpty)) {
        parts.add(
          'Berita kampus:\n${news.map((n) => '• ${n.title} (${campusDate(n.publishedAt.toLocal())})\n  ${n.body}').join('\n')}',
        );
      }
      return parts.join('\n\n');
    }

    return null;
  }

  /// Memeriksa apakah query menyebut langsung nama/NIM mahasiswa bimbingan atau
  /// mata kuliah milik akun dosen aktif agar tidak salah ditolak sebagai out-of-scope.
  bool matchesKnownEntity(String query) {
    final v = ChatPolicy.normalize(query);
    return _findTaByQuery(v).isNotEmpty ||
        _findPaByQuery(v).isNotEmpty ||
        _findCoursesByQuery(v).isNotEmpty;
  }

  static bool _match(String text, String pattern) =>
      RegExp(pattern).hasMatch(text);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _stageLabel(ThesisStage stage) => switch (stage) {
    ThesisStage.proposal => 'Proposal',
    ThesisStage.chapter1To3 => 'Bab 1-3',
    ThesisStage.research => 'Penelitian',
    ThesisStage.finalDraft => 'Bab 4-5',
    ThesisStage.readyDefense => 'Siap Sidang',
  };

  List<ThesisAdvisee> _findTaByQuery(String normalized) {
    if (thesisAdvisees.isEmpty || normalized.length < 3) return const [];
    return thesisAdvisees.where((a) {
      if (normalized.contains(a.nim.toLowerCase())) return true;
      final tokens = a.name
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((t) => t.length >= 4);
      return tokens.any((t) => RegExp('\\b${RegExp.escape(t)}\\b').hasMatch(normalized));
    }).toList();
  }

  List<AcademicAdvisee> _findPaByQuery(String normalized) {
    if (paAdvisees.isEmpty || normalized.length < 3) return const [];
    return paAdvisees.where((a) {
      if (normalized.contains(a.nim.toLowerCase())) return true;
      final tokens = a.name
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((t) => t.length >= 4);
      return tokens.any((t) => RegExp('\\b${RegExp.escape(t)}\\b').hasMatch(normalized));
    }).toList();
  }

  List<LecturerCourseClass> _findCoursesByQuery(String normalized) {
    if (courses.isEmpty || normalized.length < 3) return const [];
    return courses.where((c) {
      if (normalized.contains(c.code.toLowerCase())) return true;
      final titleNorm = ChatPolicy.normalize(c.title);
      if (titleNorm.length >= 5 && normalized.contains(titleNorm)) return true;
      final keywords = titleNorm
          .split(' ')
          .where(
            (w) =>
                w.length >= 5 &&
                !const {
                  'dasar',
                  'sistem',
                  'berbasis',
                  'informatika',
                  'kuliah',
                  'kelas',
                  'seminar',
                  'proposal',
                  'penelitian',
                  'sidang',
                  'bimbingan',
                  'lanjut',
                }.contains(w),
          );
      return keywords.any(
        (w) => RegExp('\\b${RegExp.escape(w)}\\b').hasMatch(normalized),
      );
    }).toList();
  }

  String _lecturerOverviewAnswer() {
    final p = lecturerProfile;
    final w = lecturerWorkload;
    final pendingGrades = courses.where((c) => !c.gradeSubmitted).length;
    final pendingPa = paAdvisees
        .where((a) => a.krsStatus != KrsApprovalStatus.approved)
        .length;
    final lines = <String>[
      'Ringkasan SIAKAD $roleLabel:',
      if (p != null) ...[
        '• Nama: ${p.name} (Kode: ${p.code} · NIDN: ${p.nidn})',
        '• Jabatan & Homebase: ${p.academicRank} · ${p.homebase} (${p.status})',
      ] else
        '• Akun: $greetingName ($accountId)',
      if (w != null) ...[
        '• Beban Mengajar: ${w.totalCourses} mata kuliah (${w.totalClasses} kelas, ${w.totalCredits} SKS, ${w.totalStudents} mahasiswa)',
        '• Progres Pertemuan: ${w.completedMeetings}/${w.targetMeetings} pertemuan · Kehadiran rata-rata ${(w.attendanceRate * 100).round()}%',
        '• Status Nilai: ${w.gradedClasses}/${w.totalClasses} kelas terisi ($pendingGrades belum input nilai)',
        '• Perwalian PA: ${w.paApproved}/${w.paTotal} KRS disetujui ($pendingPa perlu tindak lanjut)',
        if (isThesisAdvisor)
          '• Bimbingan TA: ${w.thesisActive}/${w.thesisCapacity} kuota aktif · ${w.thesisPendingReviews} review menunggu · ${w.thesisReadyDefense} siap sidang · ${thesisSchedules.length} jadwal TA',
      ],
      '• Kotak Masuk Hasil Izin: $leaveCount surat izin dari BAP',
    ];
    return lines.join('\n');
  }

  String _formatCourseItem(LecturerCourseClass c) =>
      '• ${c.code} · ${c.title} (Kelas ${c.classCode}, ${c.credits} SKS)\n'
      '  ${c.scheduleText} · ${c.room} (${c.method}) · ${c.studentCount} mhs · Pertemuan ${c.completedMeetings}/${c.totalMeetings} · ${c.gradeSubmitted ? 'Nilai Terisi' : 'Belum Input Nilai'}';

  String _coursesBullets() => courses.map(_formatCourseItem).join('\n');

  String _coursesText() => 'Daftar Mata Kuliah Diampu:\n${_coursesBullets()}';

  String _formatScheduleItem(ClassSchedule s) =>
      '• ${s.code} · ${s.title}\n'
      '  ${campusDate(s.startsAt.toLocal())} · ${campusTime(s.startsAt)}–${campusTime(s.endsAt)} · ${s.room}${s.method == null ? '' : ' (${s.method})'}${s.meeting == null ? '' : ' · Pertemuan ${s.meeting}'}';

  String _schedulesBullets() => schedules.map(_formatScheduleItem).join('\n');

  String _schedulesText() => 'Jadwal Kuliah/Mengajar:\n${_schedulesBullets()}';

  String _formatPaItem(AcademicAdvisee a) {
    final st = switch (a.krsStatus) {
      KrsApprovalStatus.approved => 'Disetujui',
      KrsApprovalStatus.pending => 'Menunggu ACC',
      KrsApprovalStatus.revision => 'Perlu Revisi',
    };
    final alertTag = a.ipsDropAlert == null
        ? ''
        : ' · [IPS TURUN -${a.ipsDropAlert!.dropAmount.toStringAsFixed(2)}]';
    final smtTag = a.isFinalYear ? 'Smt ${a.semester} (Akhir)' : 'Smt ${a.semester}';
    return '• ${a.name} (${a.nim}) · $smtTag · IPK ${a.gpa.toStringAsFixed(2)}'
        '${a.latestIps == null ? '' : ' · IPS ${a.latestIps!.toStringAsFixed(2)}'}'
        ' · Cluster: ${a.interestCluster} · [$st]$alertTag — ${a.note}';
  }

  String _formatPaDetailed(AcademicAdvisee a) {
    final lines = <String>[
      '• ${a.name} (${a.nim}) — ${a.studyStatus}',
      '  Semester: ${a.semester} · IPK: ${a.gpa.toStringAsFixed(2)}'
          '${a.latestIps == null ? '' : ' · IPS Terakhir: ${a.latestIps!.toStringAsFixed(2)}'}'
          '${a.passedCredits > 0 ? ' · SKS Lulus: ${a.passedCredits}/${a.requiredCredits} (sisa ${a.remainingCredits} SKS)' : ' · SKS Diambil: ${a.takenCredits}'}',
      if (a.attendanceRate != null)
        '  Kehadiran: ${(a.attendanceRate! * 100).round()}% · MK Mengulang: ${a.retakeCount}',
      '  Cluster Peminatan: ${a.interestCluster}'
          '${a.clusterMatchScore == null ? '' : ' (kecocokan ${(a.clusterMatchScore! * 100).round()}%)'}',
      if (a.proposedCourses.isNotEmpty)
        '  Rincian MK KRS (${a.takenCredits}/${a.maxCredits} SKS${a.exceedsMaxCredits ? ' · MELEBIHI BATAS!' : ''}): '
            '${a.proposedCourses.map((c) => '${c.code} ${c.name} (${c.credits} SKS)').join('; ')}',
      if (a.clusterCourses.isNotEmpty)
        '  Mata Kuliah Peminatan: ${a.clusterCourses.map((c) => '${c.code} ${c.title} [${c.grade}/${c.status}]').join('; ')}',
      if (a.semesterHistory.isNotEmpty)
        '  Tren IPS/IPK: ${a.semesterHistory.map((m) => 'S${m.semester}:${m.ips.toStringAsFixed(2)}/${m.ipk.toStringAsFixed(2)}').join(' → ')}',
      if (a.ipsDropAlert != null) ...[
        '  [NOTIFIKASI ${a.ipsDropAlert!.severity.toUpperCase()}] ${a.ipsDropAlert!.summary}',
        '  Alasan IPS Turun: ${a.ipsDropAlert!.causes.join(' | ')}',
        '  Permasalahan: ${a.ipsDropAlert!.studentIssues.join(' | ')}',
        '  Rekomendasi PA: ${a.ipsDropAlert!.recommendation}',
      ],
    ];
    return lines.join('\n');
  }

  String _formatIpsAlertItem(AcademicAdvisee a) {
    final alert = a.ipsDropAlert!;
    return '• ${a.name} (${a.nim}) · Smt ${a.semester} · [${alert.severity}]\n'
        '  IPS Smt ${alert.fromSemester} (${alert.previousIps.toStringAsFixed(2)}) → Smt ${alert.toSemester} (${alert.currentIps.toStringAsFixed(2)}) [Turun -${alert.dropAmount.toStringAsFixed(2)}] · IPK: ${a.gpa.toStringAsFixed(2)}\n'
        '  Cluster: ${a.interestCluster}\n'
        '  Alasan IPS turun:\n${alert.causes.map((c) => '    - $c').join('\n')}\n'
        '  Permasalahan mahasiswa:\n${alert.studentIssues.map((i) => '    - $i').join('\n')}\n'
        '  Rekomendasi PA: ${alert.recommendation}';
  }

  String _paBullets() => paAdvisees.map(_formatPaItem).join('\n');

  String _paText() =>
      'Daftar Mahasiswa Bimbingan Akademik (PA) beserta Peminatan & Tren IPS:\n'
      '${paAdvisees.map(_formatPaDetailed).join('\n\n')}';

  String _formatTaItem(ThesisAdvisee a) {
    final revSummary = a.revisions.isEmpty
        ? ''
        : '\n  Before-After Revisi: ${a.revisions.map((r) => '${r.chapter} [${r.status} · Putaran #${r.revisionRound}]').join('; ')}';
    return '• ${a.name} (${a.nim}) · ${a.roleInThesis} · [${_stageLabel(a.stage)} · ${(a.progress * 100).round()}%]'
        '${a.totalConsultations > 0 ? ' · ${a.totalConsultations}x bimbingan' : ''}\n'
        '  Judul: ${a.title}\n'
        '  Tindak lanjut: ${a.pendingAction} (terakhir: ${a.lastGuidanceDate})'
        '${a.nextTarget == null ? '' : '\n  Target berikutnya: ${a.nextTarget}'}$revSummary';
  }

  String _executivePriorityBriefing() {
    final criticalDo = paAdvisees
        .where((a) => a.monitoringTier == StudyMonitoringTier.criticalDo)
        .toList();
    final ipsDrops = paAdvisees.where((a) => a.hasIpsDrop).toList();
    final overSks = paAdvisees.where((a) => a.exceedsMaxCredits).toList();
    final pendingKrs = paAdvisees
        .where((a) => !a.isGraduated && a.krsStatus == KrsApprovalStatus.pending)
        .toList();
    final pendingRevs = [
      for (final t in thesisAdvisees)
        for (final r in t.revisions)
          if (r.status == 'Menunggu Review') (t, r),
    ];
    final readyDefense = thesisAdvisees
        .where((t) => t.stage == ThesisStage.readyDefense)
        .toList();
    final pendingGrades = courses.where((c) => !c.gradeSubmitted).toList();
    final grads = paAdvisees.where((a) => a.isGraduated).toList();

    final lines = <String>[
      'RINGKASAN PRIORITAS EKSEKUTIF — $roleLabel ($greetingName):',
      '',
      '[PRIORITAS KRITIS · SEGERA DITINDAKLANJUTI]',
      if (criticalDo.isNotEmpty)
        '• Kritis Batas DO (Smt 13–14): ${criticalDo.map((a) => '${a.name} (Smt ${a.semester}/14, sisa ${a.remainingCredits} SKS)').join(', ')}'
      else
        '• Kritis Batas DO: 0 mahasiswa',
      if (ipsDrops.isNotEmpty)
        '• Penurunan IPS Signifikan (${ipsDrops.length} mhs): ${ipsDrops.map((a) => '${a.name} (-${a.ipsDropAlert!.dropAmount.toStringAsFixed(2)})').join(', ')}'
      else
        '• Penurunan IPS: 0 mahasiswa',
      if (overSks.isNotEmpty)
        '• KRS Melebihi Batas SKS: ${overSks.map((a) => '${a.name} (${a.takenCredits}/${a.maxCredits} SKS)').join(', ')}',
      '',
      '[ANTREAN TINDAKAN PEKAN INI]',
      '• Antrean ACC KRS PA: ${pendingKrs.length} mahasiswa (${pendingKrs.map((a) => a.name).join(', ')})',
      if (isThesisAdvisor)
        '• Review Before-After Revisi Skripsi: ${pendingRevs.length} bab menunggu (${pendingRevs.map((e) => '${e.$1.name} — ${e.$2.chapter}').join('; ')})',
      '• Kelas Belum Input Nilai: ${pendingGrades.length} kelas (${pendingGrades.map((c) => '${c.code} ${c.title}').join(', ')})',
      '',
      '[CAPAIAN & KANDIDAT KELULUSAN]',
      if (isThesisAdvisor)
        '• Kandidat Siap Sidang TA: ${readyDefense.isEmpty ? 'Belum ada' : readyDefense.map((t) => '${t.name} (${(t.progress * 100).round()}%)').join(', ')}',
      '• Mahasiswa Lulus / Yudisium: ${grads.length} mahasiswa${grads.isEmpty ? '' : ' (${grads.map((g) => g.name).join(', ')})'}',
      '',
      'Saran: Ketik nama mahasiswa (misal "Rendy Pratama Putra" atau "Dimas Wahyu Pratama") untuk melihat detail & rencana tindak lanjutnya.',
    ];
    return lines.join('\n');
  }

  String _paAnalyticsAnswer() {
    if (paAdvisees.isEmpty) {
      return 'Belum ada data mahasiswa PA untuk dianalisis.';
    }
    final active = paAdvisees.where((a) => !a.isGraduated).toList();
    final grads = paAdvisees.where((a) => a.isGraduated).toList();
    final avgGpa =
        paAdvisees.fold<double>(0, (s, a) => s + a.gpa) / paAdvisees.length;
    final sortedByGpa = [...paAdvisees]..sort((a, b) => b.gpa.compareTo(a.gpa));
    final highest = sortedByGpa.first;
    final lowest = sortedByGpa.last;

    final clusterCounts = <String, int>{};
    for (final a in paAdvisees) {
      clusterCounts[a.interestCluster] =
          (clusterCounts[a.interestCluster] ?? 0) + 1;
    }
    final clusterLines = clusterCounts.entries
        .map(
          (e) =>
              '  - ${e.key}: ${e.value} mhs (${((e.value / paAdvisees.length) * 100).round()}%)',
        )
        .join('\n');

    final monitored = active.where((a) => a.isUnderStudyMonitoring).length;
    final ipsAlerts = active.where((a) => a.hasIpsDrop).length;

    return 'ANALISIS STATISTIK MAHASISWA BIMBINGAN PA (${paAdvisees.length} mahasiswa):\n'
        '• Rata-rata IPK Anak Wali: ${avgGpa.toStringAsFixed(2)}\n'
        '• IPK Tertinggi: ${highest.name} (${highest.gpa.toStringAsFixed(2)} · Smt ${highest.semester} · ${highest.interestCluster})\n'
        '• IPK Terendah: ${lowest.name} (${lowest.gpa.toStringAsFixed(2)} · Smt ${lowest.semester} · ${lowest.monitoringTier.label})\n'
        '• Status Masa Studi: ${active.length} aktif ($monitored dalam Pantauan Smt 9–14, $ipsAlerts notifikasi IPS turun) · ${grads.length} Lulus/Yudisium\n'
        '• Distribusi Clustering Peminatan:\n$clusterLines';
  }

  String _thesisRevisionsSummary() {
    final all = <(ThesisAdvisee, ThesisRevisionDiff)>[
      for (final t in thesisAdvisees)
        for (final r in t.revisions) (t, r),
    ];
    if (all.isEmpty) {
      return 'Belum ada draf Before-After revisi skripsi yang diunggah mahasiswa bimbingan Anda.';
    }
    final pending = all.where((e) => e.$2.status == 'Menunggu Review').toList();
    final rework =
        all.where((e) => e.$2.status == 'Perlu Revisi Ulang').toList();
    final approved =
        all.where((e) => e.$2.status == 'Disetujui (ACC)').toList();

    String fmt((ThesisAdvisee, ThesisRevisionDiff) e) =>
        '• ${e.$1.name} (${e.$1.nim}) — ${e.$2.chapter} [Putaran #${e.$2.revisionRound}]\n'
        '  Ringkasan perbaikan: ${e.$2.studentSummary}\n'
        '  Poin utama: ${e.$2.highlightedChanges.join(' | ')}';

    final sections = <String>[
      'STATUS KOMPARASI BEFORE & AFTER REVISI SKRIPSI (${all.length} bab · ${pending.length} menunggu review, ${rework.length} revisi ulang, ${approved.length} ACC):',
    ];
    if (pending.isNotEmpty) {
      sections.add('Menunggu Review Anda:\n${pending.map(fmt).join('\n')}');
    }
    if (rework.isNotEmpty) {
      sections.add('Perlu Revisi Ulang:\n${rework.map(fmt).join('\n')}');
    }
    if (approved.isNotEmpty) {
      sections.add('Sudah Disetujui (ACC):\n${approved.map(fmt).join('\n')}');
    }
    sections.add(
      'Buka panel Bimbingan TA → klik nama mahasiswa → tekan "Cek Before-After" untuk membandingkan draf lama & baru.',
    );
    return sections.join('\n\n');
  }

  String _smartRecommendationsAnswer() {
    final atRisk = paAdvisees
        .where((a) => a.hasIpsDrop || a.isUnderStudyMonitoring || a.exceedsMaxCredits)
        .toList();
    if (atRisk.isEmpty) {
      return 'Seluruh mahasiswa bimbingan PA Anda dalam kondisi akademik stabil. Pertahankan sesi konsultasi berkala.';
    }
    final items = atRisk.map((a) {
      final actions = <String>[];
      if (a.ipsDropAlert != null) {
        actions.add(a.ipsDropAlert!.recommendation);
      }
      if (a.exceedsMaxCredits) {
        actions.add(
          'Minta revisi KRS agar tidak melebihi batas ${a.maxCredits} SKS (saat ini ${a.takenCredits} SKS).',
        );
      }
      if (a.isUnderStudyMonitoring && a.ipsDropAlert == null) {
        actions.add(
          'Susun target kelulusan untuk sisa ${a.remainingCredits} SKS dalam ${a.remainingSemesters} semester tersisa.',
        );
      }
      return '• ${a.name} (Smt ${a.semester} · ${a.monitoringTier.label}):\n  ${actions.join(' ')}';
    }).join('\n');
    return 'REKOMENDASI TINDAK LANJUT CERDAS DOSEN PA (${atRisk.length} mahasiswa prioritas):\n$items';
  }

  String _taBullets() => thesisAdvisees.map(_formatTaItem).join('\n');

  String _taText() => 'Daftar Mahasiswa Bimbingan TA:\n${_taBullets()}';

  String _formatTaScheduleItem(ThesisScheduleItem t) =>
      '• [${t.type}] ${t.studentName} (${t.nim})\n'
      '  ${t.dateLabel} · ${t.timeLabel} · ${t.location}\n'
      '  Topik: ${t.topic}';

  String _taSchedulesBullets() =>
      thesisSchedules.map(_formatTaScheduleItem).join('\n');

  String _taSchedulesText() =>
      'Jadwal Bimbingan & Sidang TA:\n${_taSchedulesBullets()}';

  String _formatLeaveItem(LeaveRequest r) =>
      '• ${r.id} [${r.status.label}] · ${r.draft.value('Nama')} (${r.studentId}) — ${r.draft.value('Jenis izin')} (${r.draft.value('Tanggal mulai')} s/d ${r.draft.value('Tanggal akhir')})';

  String _leaveRequestsText() =>
      'Daftar Kotak Masuk Izin Online:\n${leaveRequests.map(_formatLeaveItem).join('\n')}';

  String _noticesText(String title, List<CampusNotice> items) =>
      '$title:\n${items.map((n) => '• ${n.title} (${campusDate(n.publishedAt.toLocal())}): ${n.body}').join('\n')}';

  String _guidesText() =>
      'Panduan SIAKAD:\n${guides.map((g) => '• ${g.title}: ${g.content}').join('\n')}';
}

class SiakadContextBuilder {
  static const appCatalog =
      'Layanan SIAKAD FASILKOM di aplikasi ini:\n'
      '- Mahasiswa: Beranda, Biodata, KRS, Jadwal Kuliah, Nilai & Presensi, Tagihan, Pembayaran, Konseling, Izin Online (diajukan ke BAP, hasil PDF diteruskan ke dosen sesuai kode), Tugas Akhir, Pengumuman, Berita, dan Pedoman.\n'
      '- Dosen Akademik (DOS001): Jadwal Mengajar, Mata Kuliah Diampu, Input Nilai, Presensi Kelas, Perwalian PA (filter/cari/ACC/revisi KRS), Hasil Izin, Pengumuman, Berita, dan Panduan Dosen.\n'
      '- Dosen Akademik + Pembimbing TA (DOS002): Semua menu Dosen Akademik ditambah Mahasiswa Bimbingan TA (filter/cari/log bimbingan/ACC tahap), Jadwal Bimbingan & Sidang TA, Pedoman Pembimbingan TA, dan Rubrik Penilaian Sempro/Sidang.\n'
      '- BAP (BAP001): Pemeriksaan antrean Izin Online serta penerbitan hasil PDF.';

  static SiakadKnowledge fromStudent({
    required StudentProfile student,
    required DashboardData data,
    int leaveCount = 0,
    DateTime? now,
  }) {
    final p = data.student ?? student;
    final billCount = data.outstandingBillCount ?? 0;
    final lines = <String>[
      'Peran aktif: Mahasiswa (NIM: ${p.nim}).',
      if (p.name != null) 'Nama: ${p.name}.',
      if (p.major != null) 'Program Studi: ${p.major}.',
      if (p.semester != null) 'Semester: ${p.semester}.',
      if (p.gpa != null) 'IPK: ${p.gpa!.toStringAsFixed(2)}.',
      if (p.latestGpa != null) 'IPS terakhir: ${p.latestGpa!.toStringAsFixed(2)}.',
      if (p.passedCredits != null)
        'SKS lulus: ${p.passedCredits}/${data.progress.requiredCredits ?? 144}.',
      if (data.progress.predicate != null) 'Predikat: ${data.progress.predicate}.',
      if (p.advisor != null) 'Dosen PA: ${p.advisor}.',
      'Tagihan belum dibayar: $billCount.',
      if (data.counseling.isNotEmpty)
        'Layanan konseling tersedia: ${data.counseling.map((c) => '${c.day} ${c.time} (${c.counselor}, ${c.method})').join('; ')}.',
      'Jadwal kuliah tersimpan: ${data.classes.length}, pengumuman: ${data.announcements.length}, panduan: ${data.guides.length}.',
    ];
    return SiakadKnowledge(
      roleLabel: 'Mahasiswa',
      accountId: p.nim,
      greetingName: p.name ?? p.nim,
      profileSummary: lines.join('\n'),
      studentData: data,
      schedules: data.classes,
      announcements: data.announcements,
      news: data.news,
      guides: data.guides,
      leaveCount: leaveCount,
      now: now,
      quickPrompts: const [
        ('Cek IPK & SKS', 'Bagaimana ringkasan IPK dan SKS saya di SIAKAD?'),
        ('Jadwal Kuliah', 'Apa jadwal kuliah saya di SIAKAD?'),
        ('Cek Tagihan', 'Apakah saya punya tagihan UKT di SIAKAD?'),
        ('Jadwal Konseling', 'Apa saja jadwal konseling di SIAKAD?'),
        ('Pengumuman', 'Ada pengumuman kampus apa di SIAKAD?'),
      ],
    );
  }

  static SiakadKnowledge fromBap({
    required StudentProfile user,
    required List<LeaveRequest> requests,
  }) {
    final pending = requests
        .where((r) => r.status == LeaveStatus.pending)
        .length;
    final approved = requests
        .where((r) => r.status == LeaveStatus.approved)
        .length;
    final revision = requests
        .where((r) => r.status == LeaveStatus.revision)
        .length;
    final rejected = requests
        .where((r) => r.status == LeaveStatus.rejected)
        .length;
    final lines = <String>[
      'Peran aktif: Petugas BAP (Kode: ${user.nim}).',
      'Ringkasan antrean Izin Online: ${requests.length} total · $pending menunggu pemeriksaan · $approved disetujui · $revision perlu perbaikan · $rejected ditolak.',
      if (requests.isNotEmpty)
        'Daftar pengajuan:\n${requests.map((r) => '• ${r.id} (${r.status.label}) — ${r.draft.value('Nama')} (${r.studentId}), ${r.draft.value('Jenis izin')} [${r.draft.value('Tanggal mulai')} s/d ${r.draft.value('Tanggal akhir')}]').join('\n')}',
    ];
    return SiakadKnowledge(
      roleLabel: 'Petugas BAP',
      accountId: user.nim,
      greetingName: 'Petugas BAP (${user.nim})',
      profileSummary: lines.join('\n'),
      leaveRequests: requests,
      leaveCount: requests.length,
      quickPrompts: const [
        ('Antrean Menunggu', 'Ada berapa antrean izin yang menunggu pemeriksaan BAP?'),
        ('Ringkasan Izin', 'Bagaimana ringkasan semua pengajuan izin di BAP?'),
        ('Tugas & Alur BAP', 'apa itu bap'),
        ('Alur Izin Online', 'apa itu surat izin'),
      ],
    );
  }

  static SiakadKnowledge fromLecturer({
    required StudentProfile user,
    required LecturerDashboardData data,
    int leaveCount = 0,
    List<LeaveRequest> leaveRequests = const [],
    DateTime? now,
  }) {
    final prof = data.profile;
    final w = data.workload;
    final isThesis =
        prof?.isThesisAdvisor ??
        (user.lecturerType == LecturerType.academicAndThesis);
    final pendingPa = data.paAdvisees
        .where((a) => a.krsStatus != KrsApprovalStatus.approved)
        .length;
    final pendingGrades =
        data.courses.where((c) => !c.gradeSubmitted).length;
    final effectiveLeaveCount =
        leaveRequests.isNotEmpty ? leaveRequests.length : leaveCount;
    final roleLabel = prof?.roleLabel ??
        (isThesis ? 'Dosen Akademik + Pembimbing TA' : 'Dosen Akademik');
    final displayName = prof?.name ?? user.nim;

    final lines = <String>[
      'Peran aktif: $roleLabel (Kode: ${prof?.code ?? user.nim}).',
      if (prof != null)
        'Nama: ${prof.name} · NIDN: ${prof.nidn} · ${prof.department} (${prof.academicRank}, ${prof.status}, Homebase: ${prof.homebase}).',
      'Beban semester: ${w.totalCourses} mata kuliah (${w.totalClasses} kelas, ${w.totalCredits} SKS, ${w.totalStudents} mahasiswa).',
      'Pertemuan: ${w.completedMeetings}/${w.targetMeetings} · Rata-rata kehadiran: ${(w.attendanceRate * 100).round()}% · Belum input nilai: $pendingGrades kelas · Perwalian PA: ${w.paApproved}/${w.paTotal} disetujui ($pendingPa perlu tindak lanjut).',
      if (isThesis)
        'Bimbingan TA: ${w.thesisActive}/${w.thesisCapacity} kuota aktif · ${w.thesisPendingReviews} review menunggu · ${w.thesisReadyDefense} siap sidang · ${data.thesisSchedules.length} jadwal TA.',
      'Kotak masuk Hasil Izin dari BAP: $effectiveLeaveCount surat.',
    ];

    final welcome = isThesis
        ? 'Halo, $displayName! Saya Asisten Khusus SIAKAD untuk peran $roleLabel. '
            'Silakan pilih bantuan cepat atau tanyakan tentang mahasiswa bimbingan TA, antrean review/ACC tahap, kandidat siap sidang, jadwal Sempro/Sidang, rubrik penilaian TA, perwalian PA, jadwal mengajar, input nilai, atau kotak masuk Hasil Izin.'
        : 'Halo, $displayName! Saya Asisten Khusus SIAKAD untuk peran $roleLabel. '
            'Silakan pilih bantuan cepat atau tanyakan tentang beban mengajar, jadwal hari ini/besok, mata kuliah diampu, kelas yang belum input nilai, perwalian PA (ACC/revisi KRS), kotak masuk Hasil Izin, atau panduan dosen.';

    final helpItems = <RoleHelpItem>[
      const RoleHelpItem(
        label: 'Prioritas Hari Ini',
        iconName: 'review',
        prompt: 'Apa ringkasan prioritas eksekutif dan tindak lanjut hari ini?',
      ),
      const RoleHelpItem(
        label: 'Pantauan Masa Studi (9+)',
        iconName: 'thesis',
        prompt: 'Bagaimana Pantauan Masa Studi (Smt 9-14) & Percepatan Kelulusan PA saya?',
      ),
      const RoleHelpItem(
        label: 'Notifikasi IPS Turun',
        iconName: 'review',
        prompt: 'Siapa mahasiswa PA yang IPS-nya turun dan apa alasannya?',
      ),
      const RoleHelpItem(
        label: 'Statistik & Analisis PA',
        iconName: 'badge',
        prompt: 'Bagaimana analisis statistik IPK tertinggi, terendah, dan distribusi peminatan PA?',
      ),
      const RoleHelpItem(
        label: 'Clustering Peminatan PA',
        iconName: 'rubric',
        prompt: 'Bagaimana clustering peminatan dan mata kuliah mahasiswa PA saya?',
      ),
      const RoleHelpItem(
        label: 'Perwalian PA & Cek SKS',
        iconName: 'groups',
        prompt: 'Siapa mahasiswa PA yang kelebihan SKS atau menunggu ACC KRS?',
      ),
      const RoleHelpItem(
        label: 'Daftar Lulusan PA',
        iconName: 'defense',
        prompt: 'Siapa saja mahasiswa bimbingan PA yang sudah lulus atau yudisium?',
      ),
      if (isThesis) ...[
        const RoleHelpItem(
          label: 'Review Before-After TA',
          iconName: 'review',
          prompt: 'Bagaimana status komparasi Before-After revisi skripsi mahasiswa bimbingan saya?',
        ),
        const RoleHelpItem(
          label: 'Mahasiswa Bimbingan TA',
          iconName: 'thesis',
          prompt: 'Siapa saja mahasiswa bimbingan TA saya?',
        ),
        const RoleHelpItem(
          label: 'Kandidat Siap Sidang TA',
          iconName: 'defense',
          prompt: 'Siapa mahasiswa bimbingan TA yang siap sidang?',
        ),
        const RoleHelpItem(
          label: 'Jadwal Sempro & Sidang',
          iconName: 'calendar',
          prompt: 'Apa jadwal bimbingan dan sidang TA saya?',
        ),
        const RoleHelpItem(
          label: 'Pedoman & Rubrik TA',
          iconName: 'rubric',
          prompt: 'Bagaimana pedoman pembimbingan dan rubrik penilaian TA?',
        ),
      ],
      const RoleHelpItem(
        label: 'Profil & Beban Mengajar',
        iconName: 'badge',
        prompt: 'Bagaimana ringkasan profil dan beban mengajar saya semester ini?',
      ),
      const RoleHelpItem(
        label: 'Mata Kuliah & Input Nilai',
        iconName: 'class',
        prompt: 'Kelas mana yang belum input nilai?',
      ),
      const RoleHelpItem(
        label: 'Kotak Masuk Hasil Izin',
        iconName: 'inbox',
        prompt: 'Bagaimana status kotak masuk hasil izin mahasiswa saya?',
        actionTopic: HelpTopic.letter,
      ),
      const RoleHelpItem(
        label: 'Laporkan Kendala',
        iconName: 'support',
        actionTopic: HelpTopic.issue,
      ),
    ];

    return SiakadKnowledge(
      roleLabel: roleLabel,
      accountId: prof?.code ?? user.nim,
      greetingName: displayName,
      welcomeMessage: welcome,
      helpItems: helpItems,
      profileSummary: lines.join('\n'),
      lecturerProfile: prof,
      lecturerWorkload: w,
      courses: data.courses,
      schedules: data.schedules,
      paAdvisees: data.paAdvisees,
      thesisAdvisees: data.thesisAdvisees,
      thesisSchedules: data.thesisSchedules,
      announcements: data.announcements,
      news: data.news,
      guides: data.guides,
      leaveRequests: leaveRequests,
      leaveCount: effectiveLeaveCount,
      isLecturer: true,
      isThesisAdvisor: isThesis,
      paFocusOnly: true,
      now: now,
      quickPrompts: isThesis
          ? const [
              ('Prioritas Hari Ini', 'Apa ringkasan prioritas eksekutif dan tindak lanjut hari ini?'),
              ('Pantauan Masa Studi 9+', 'Bagaimana Pantauan Masa Studi (Smt 9-14) & Percepatan Kelulusan PA saya?'),
              ('Notifikasi IPS Turun', 'Siapa mahasiswa PA yang IPS-nya turun dan apa alasannya?'),
              ('Review Before-After TA', 'Bagaimana status komparasi Before-After revisi skripsi mahasiswa bimbingan saya?'),
              ('Statistik & Analisis PA', 'Bagaimana analisis statistik IPK tertinggi, terendah, dan distribusi peminatan PA?'),
              ('Cek Kelebihan SKS', 'Siapa mahasiswa PA yang kelebihan SKS?'),
              ('Lulusan PA', 'Siapa saja mahasiswa bimbingan PA yang sudah lulus atau yudisium?'),
              ('Siap Sidang TA', 'Siapa mahasiswa bimbingan TA yang siap sidang?'),
              ('Cluster Peminatan PA', 'Bagaimana clustering peminatan dan mata kuliah mahasiswa PA saya?'),
              ('Rekomendasi PA', 'Apa rekomendasi tindak lanjut untuk mahasiswa PA bermasalah?'),
            ]
          : const [
              ('Prioritas Hari Ini', 'Apa ringkasan prioritas eksekutif dan tindak lanjut hari ini?'),
              ('Pantauan Masa Studi 9+', 'Bagaimana Pantauan Masa Studi (Smt 9-14) & Percepatan Kelulusan PA saya?'),
              ('Notifikasi IPS Turun', 'Siapa mahasiswa PA yang IPS-nya turun dan apa alasannya?'),
              ('Statistik & Analisis PA', 'Bagaimana analisis statistik IPK tertinggi, terendah, dan distribusi peminatan PA?'),
              ('Cluster Peminatan PA', 'Bagaimana clustering peminatan dan mata kuliah mahasiswa PA saya?'),
              ('PA Menunggu ACC', 'Siapa saja mahasiswa PA yang menunggu ACC KRS?'),
              ('Belum Input Nilai', 'Kelas mana yang belum input nilai?'),
              ('Hasil Izin', 'Bagaimana status kotak masuk hasil izin mahasiswa saya?'),
            ],
    );
  }
}
