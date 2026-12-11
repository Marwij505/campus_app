// Backend Supabase (PostgREST) khusus Role Dosen Pembimbing (PA + Pembimbing TA).
// Mengelola pembacaan profil, mahasiswa akhir Smt 9, clustering peminatan, grafik IPK/IPS,
// notifikasi penurunan IPS, mahasiswa bimbingan TA, jadwal sidang, serta mutasi ACC KRS,
// progres TA, dan log bimbingan.

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dashboard_models.dart';
import 'lecturer_models.dart';
import 'lecturer_repository.dart';
import 'student_profile.dart';
import 'supabase_config.dart';

class SupabaseAdvisorException implements Exception {
  const SupabaseAdvisorException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SupabaseAdvisorRepository implements LecturerRepository {
  SupabaseAdvisorRepository({
    SupabaseConfig? config,
    http.Client Function()? clientFactory,
    this.fallback,
  }) : config = config ?? SupabaseConfig.fromEnvironment,
       _clientFactory = clientFactory ?? http.Client.new;

  final SupabaseConfig config;
  final http.Client Function() _clientFactory;
  final LecturerRepository? fallback;

  bool get isEnabled => config.isConfigured;

  /// Memilih repository otomatis: Supabase untuk seluruh peran Dosen
  /// (Dosen Akademik & Dosen Pembimbing TA/PA) saat konfigurasi aktif;
  /// selain itu memakai DemoLecturerRepository lokal sebagai fallback.
  static LecturerRepository forLecturer(StudentProfile lecturer) {
    if (lecturer.role == UserRole.lecturer &&
        SupabaseConfig.fromEnvironment.isConfigured) {
      return SupabaseAdvisorRepository(
        fallback: const DemoLecturerRepository(),
      );
    }
    return const DemoLecturerRepository();
  }

  @override
  Future<LecturerDashboardData> load(String code, {DateTime? now}) async {
    if (!config.isConfigured) {
      if (fallback != null) return fallback!.load(code, now: now);
      throw const SupabaseAdvisorException(
        'Konfigurasi Supabase belum diisi (SUPABASE_URL / SUPABASE_ANON_KEY).',
      );
    }

    final client = _clientFactory();
    try {
      final results = await Future.wait([
        _getList(client, 'advisor_profiles', {'code': 'eq.$code'}),
        _getList(client, 'advisor_courses', {'advisor_code': 'eq.$code'}),
        _getList(client, 'advisor_schedules', {
          'advisor_code': 'eq.$code',
          'order': 'starts_at.asc',
        }),
        _getList(client, 'pa_advisees', {
          'advisor_code': 'eq.$code',
          'select':
              '*,pa_advisee_courses(*),pa_semester_metrics(*),pa_ips_drop_alerts(*)',
          'order': 'semester.desc,name.asc',
        }),
        _getList(client, 'thesis_advisees', {
          'advisor_code': 'eq.$code',
          'select': '*,thesis_revisions(*)',
          'order': 'progress.desc',
        }),
        _getList(client, 'thesis_schedules', {'advisor_code': 'eq.$code'}),
        _getList(client, 'advisor_notices', {
          'advisor_code': 'eq.$code',
          'order': 'published_at.desc',
        }),
        _getList(client, 'advisor_guides', {'advisor_code': 'eq.$code'}),
      ]);

      final profileRows = results[0];
      if (profileRows.isEmpty) {
        if (fallback != null) return await fallback!.load(code, now: now);
        throw SupabaseAdvisorException(
          'Profil dosen pembimbing ($code) tidak ditemukan di Supabase.',
        );
      }

      final pRow = profileRows.first;
      final profile = LecturerProfile(
        code: _str(pRow['code'], code),
        type: _parseLecturerType(pRow['lecturer_type']),
        name: _str(pRow['name']),
        nidn: _str(pRow['nidn']),
        faculty: _str(pRow['faculty']),
        department: _str(pRow['department']),
        academicRank: _str(pRow['academic_rank']),
        status: _str(pRow['status'], 'Aktif Mengajar'),
        homebase: _str(pRow['homebase']),
      );

      final courses = results[1].map(_parseCourse).toList();
      final schedules = results[2].map(_parseSchedule).toList();
      final paAdvisees = results[3].map(_parsePaAdvisee).toList();
      final thesisAdvisees = results[4].map(_parseThesisAdvisee).toList();
      final thesisSchedules = results[5].map(_parseThesisSchedule).toList();
      final notices = results[6];
      final announcements = notices
          .where((n) => n['kind'] == 'announcement')
          .map(_parseNotice)
          .toList();
      final news = notices
          .where((n) => n['kind'] == 'news')
          .map(_parseNotice)
          .toList();
      final guides = results[7].map(_parseGuide).toList();

      final uniqueCourseCodes = courses.map((c) => c.code).toSet().length;
      final totalCredits = courses.fold<int>(0, (s, c) => s + c.credits);
      final totalStudents = courses.fold<int>(0, (s, c) => s + c.studentCount);
      final completedMeetings = courses.fold<int>(
        0,
        (s, c) => s + c.completedMeetings,
      );
      final targetMeetings = courses.fold<int>(
        0,
        (s, c) => s + c.totalMeetings,
      );
      final gradedClasses = courses.where((c) => c.gradeSubmitted).length;
      final paApproved = paAdvisees
          .where((a) => a.krsStatus == KrsApprovalStatus.approved)
          .length;
      final thesisReady = thesisAdvisees
          .where((a) => a.stage == ThesisStage.readyDefense)
          .length;
      final thesisPending = thesisAdvisees
          .where((a) => a.pendingAction.trim().isNotEmpty)
          .length;

      final workload = LecturerWorkload(
        totalCourses: uniqueCourseCodes,
        totalClasses: courses.length,
        totalCredits: totalCredits,
        totalStudents: totalStudents,
        completedMeetings: completedMeetings,
        targetMeetings: targetMeetings,
        gradedClasses: gradedClasses,
        paApproved: paApproved,
        paTotal: paAdvisees.length,
        attendanceRate: _double(pRow['attendance_rate'], 0.94),
        thesisActive: thesisAdvisees.length,
        thesisCapacity: _int(pRow['thesis_capacity'], 8),
        thesisPendingReviews: thesisPending,
        thesisReadyDefense: thesisReady,
      );

      return LecturerDashboardData(
        profile: profile,
        workload: workload,
        schedules: schedules,
        courses: courses,
        paAdvisees: paAdvisees,
        thesisAdvisees: thesisAdvisees,
        thesisSchedules: thesisSchedules,
        announcements: announcements,
        news: news,
        guides: guides,
      );
    } catch (e) {
      if (fallback != null) return await fallback!.load(code, now: now);
      if (e is SupabaseAdvisorException) rethrow;
      throw SupabaseAdvisorException(
        'Gagal memuat data dosen pembimbing dari Supabase: $e',
      );
    } finally {
      client.close();
    }
  }

  /// Mengambil riwayat log bimbingan TA per NIM dari Supabase.
  Future<Map<String, List<String>>> loadGuidanceLogs(String advisorCode) async {
    if (!config.isConfigured) return const {};
    final client = _clientFactory();
    try {
      final rows = await _getList(client, 'thesis_guidance_logs', {
        'advisor_code': 'eq.$advisorCode',
        'order': 'created_at.desc',
      });
      final grouped = <String, List<String>>{};
      for (final row in rows) {
        final nim = _str(row['student_nim']);
        final note = _str(row['note']);
        if (nim.isNotEmpty && note.isNotEmpty) {
          grouped.putIfAbsent(nim, () => []).add(note);
        }
      }
      return grouped;
    } finally {
      client.close();
    }
  }

  /// Memperbarui status persetujuan KRS mahasiswa PA di Supabase.
  Future<void> updatePaKrsStatus({
    required String advisorCode,
    required String studentNim,
    required KrsApprovalStatus status,
    required String note,
  }) async {
    if (!config.isConfigured) return;
    final client = _clientFactory();
    try {
      final response = await client
          .patch(
            config.restUri('pa_advisees', {
              'advisor_code': 'eq.$advisorCode',
              'nim': 'eq.$studentNim',
            }),
            headers: config.headers(),
            body: jsonEncode({
              'krs_status': status.name,
              'note': note,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SupabaseAdvisorException(
          'Gagal menyimpan status KRS PA ke Supabase (${response.statusCode}).',
        );
      }
    } finally {
      client.close();
    }
  }

  /// Memperbarui status masa studi (naik semester atau tandai lulus/yudisium) di Supabase.
  Future<void> updatePaStudyProgress({
    required String advisorCode,
    required String studentNim,
    required int semester,
    required bool isGraduated,
    required String studyStatus,
    required String note,
  }) async {
    if (!config.isConfigured) return;
    final client = _clientFactory();
    try {
      final response = await client
          .patch(
            config.restUri('pa_advisees', {
              'advisor_code': 'eq.$advisorCode',
              'nim': 'eq.$studentNim',
            }),
            headers: config.headers(),
            body: jsonEncode({
              'semester': semester,
              'is_graduated': isGraduated,
              'study_status': studyStatus,
              'note': note,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SupabaseAdvisorException(
          'Gagal memperbarui status masa studi di Supabase (${response.statusCode}).',
        );
      }
    } finally {
      client.close();
    }
  }

  /// Memperbarui progres pertemuan (Presensi/BAP) atau status Input Nilai di Supabase.
  Future<void> updateCourseProgress({
    required String advisorCode,
    required String courseCode,
    required String classCode,
    int? completedMeetings,
    bool? gradeSubmitted,
  }) async {
    if (!config.isConfigured) return;
    final payload = <String, Object>{
      'completed_meetings': ?completedMeetings,
      'grade_submitted': ?gradeSubmitted,
    };
    if (payload.isEmpty) return;
    final client = _clientFactory();
    try {
      final response = await client
          .patch(
            config.restUri('advisor_courses', {
              'advisor_code': 'eq.$advisorCode',
              'code': 'eq.$courseCode',
              'class_code': 'eq.$classCode',
            }),
            headers: config.headers(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SupabaseAdvisorException(
          'Gagal memperbarui data kelas di Supabase (${response.statusCode}).',
        );
      }
    } finally {
      client.close();
    }
  }

  /// Memperbarui tahap & progres bimbingan TA di Supabase.
  Future<void> updateThesisProgress({
    required String advisorCode,
    required String studentNim,
    required ThesisStage stage,
    required double progress,
    required String lastGuidanceDate,
    required String pendingAction,
  }) async {
    if (!config.isConfigured) return;
    final client = _clientFactory();
    try {
      final response = await client
          .patch(
            config.restUri('thesis_advisees', {
              'advisor_code': 'eq.$advisorCode',
              'nim': 'eq.$studentNim',
            }),
            headers: config.headers(),
            body: jsonEncode({
              'stage': stage.name,
              'progress': progress,
              'last_guidance_date': lastGuidanceDate,
              'pending_action': pendingAction,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SupabaseAdvisorException(
          'Gagal memperbarui progres TA di Supabase (${response.statusCode}).',
        );
      }
    } finally {
      client.close();
    }
  }

  /// Menambahkan catatan log bimbingan TA baru ke Supabase.
  Future<void> addGuidanceLog({
    required String advisorCode,
    required String studentNim,
    required String note,
  }) async {
    if (!config.isConfigured) return;
    final client = _clientFactory();
    try {
      final response = await client
          .post(
            config.restUri('thesis_guidance_logs'),
            headers: config.headers(preferReturn: true),
            body: jsonEncode({
              'advisor_code': advisorCode,
              'student_nim': studentNim,
              'note': note,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SupabaseAdvisorException(
          'Gagal menyimpan log bimbingan TA ke Supabase (${response.statusCode}).',
        );
      }
    } finally {
      client.close();
    }
  }

  Future<List<Map<String, dynamic>>> _getList(
    http.Client client,
    String table,
    Map<String, String> query,
  ) async {
    final response = await client
        .get(config.restUri(table, query), headers: config.headers())
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SupabaseAdvisorException(
        'Supabase error pada tabel $table (${response.statusCode}).',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) return const [];
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  static LecturerType _parseLecturerType(Object? value) =>
      value == 'academic'
      ? LecturerType.academic
      : LecturerType.academicAndThesis;

  static KrsApprovalStatus _parseKrsStatus(Object? value) => switch (value) {
    'approved' => KrsApprovalStatus.approved,
    'revision' => KrsApprovalStatus.revision,
    _ => KrsApprovalStatus.pending,
  };

  static ThesisStage _parseThesisStage(Object? value) => switch (value) {
    'chapter1To3' => ThesisStage.chapter1To3,
    'research' => ThesisStage.research,
    'finalDraft' => ThesisStage.finalDraft,
    'readyDefense' => ThesisStage.readyDefense,
    _ => ThesisStage.proposal,
  };

  static LecturerCourseClass _parseCourse(Map<String, dynamic> r) =>
      LecturerCourseClass(
        code: _str(r['code']),
        title: _str(r['title']),
        classCode: _str(r['class_code']),
        credits: _int(r['credits']),
        studentCount: _int(r['student_count']),
        scheduleText: _str(r['schedule_text']),
        room: _str(r['room']),
        method: _str(r['method'], 'Tatap Muka'),
        completedMeetings: _int(r['completed_meetings']),
        totalMeetings: _int(r['total_meetings'], 14),
        gradeSubmitted: r['grade_submitted'] == true,
      );

  static ClassSchedule _parseSchedule(Map<String, dynamic> r) => ClassSchedule(
    code: _str(r['code']),
    title: _str(r['title']),
    startsAt: DateTime.tryParse(_str(r['starts_at'])) ?? DateTime.now(),
    endsAt: DateTime.tryParse(_str(r['ends_at'])) ?? DateTime.now(),
    room: _str(r['room']),
    lecturer: _str(r['lecturer']),
    meeting: r['meeting'] is int ? r['meeting'] as int : null,
    method: r['method'] as String?,
  );

  static AcademicAdvisee _parsePaAdvisee(Map<String, dynamic> r) {
    final rawCourses = r['pa_advisee_courses'];
    final courses = rawCourses is List
        ? rawCourses
            .whereType<Map<String, dynamic>>()
            .map(
              (c) => AdviseeCourseItem(
                code: _str(c['code']),
                title: _str(c['title']),
                credits: _int(c['credits']),
                grade: _str(c['grade']),
                isClusterCore: c['is_cluster_core'] != false,
                status: _str(c['status'], 'Lulus'),
              ),
            )
            .toList()
        : const <AdviseeCourseItem>[];

    final rawMetrics = r['pa_semester_metrics'];
    final metrics = rawMetrics is List
        ? (rawMetrics
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => AdviseeSemesterMetric(
                semester: _int(m['semester']),
                ips: _double(m['ips']),
                ipk: _double(m['ipk']),
                credits: _int(m['credits']),
                note: m['note'] as String?,
              ),
            )
            .toList()
          ..sort((a, b) => a.semester.compareTo(b.semester)))
        : const <AdviseeSemesterMetric>[];

    IpsDropAlert? alert;
    final rawAlerts = r['pa_ips_drop_alerts'];
    Map<String, dynamic>? alertRow;
    if (rawAlerts is List && rawAlerts.isNotEmpty && rawAlerts.first is Map) {
      alertRow = Map<String, dynamic>.from(rawAlerts.first as Map);
    } else if (rawAlerts is Map<String, dynamic>) {
      alertRow = rawAlerts;
    }
    if (alertRow != null) {
      alert = IpsDropAlert(
        fromSemester: _int(alertRow['from_semester']),
        toSemester: _int(alertRow['to_semester']),
        previousIps: _double(alertRow['previous_ips']),
        currentIps: _double(alertRow['current_ips']),
        severity: _str(alertRow['severity'], 'Waspada'),
        summary: _str(alertRow['summary']),
        causes: _strList(alertRow['causes']),
        studentIssues: _strList(alertRow['student_issues']),
        recommendation: _str(alertRow['recommendation']),
      );
    }

    return AcademicAdvisee(
      nim: _str(r['nim']),
      name: _str(r['name']),
      semester: _int(r['semester']),
      gpa: _double(r['gpa']),
      latestIps: r['latest_ips'] == null ? null : _double(r['latest_ips']),
      takenCredits: _int(r['taken_credits']),
      passedCredits: _int(r['passed_credits']),
      requiredCredits: _int(r['required_credits'], 144),
      maxSemesters: _int(r['max_semesters'], 14),
      isGraduated: r['is_graduated'] == true,
      studyStatus: _str(r['study_status'], 'Aktif'),
      interestCluster: _str(r['interest_cluster'], 'Umum Informatika'),
      clusterMatchScore: r['cluster_match_score'] == null
          ? null
          : _double(r['cluster_match_score']),
      clusterCourses: courses,
      semesterHistory: metrics,
      ipsDropAlert: alert,
      attendanceRate: r['attendance_rate'] == null
          ? null
          : _double(r['attendance_rate']),
      retakeCount: _int(r['retake_count']),
      krsStatus: _parseKrsStatus(r['krs_status']),
      note: _str(r['note']),
      major: _str(r['major'], 'Teknik Informatika'),
      entryYear: r['entry_year'] is num ? (r['entry_year'] as num).toInt() : null,
      maxCredits: _int(r['max_credits'], 24),
      krsSubmissionDate: r['krs_submission_date'] as String?,
      proposedCourses: r['proposed_courses_json'] is List
          ? (r['proposed_courses_json'] as List)
              .whereType<Map<String, dynamic>>()
              .map(
                (c) => ProposedKrsCourse(
                  code: _str(c['code']),
                  name: _str(c['name']),
                  credits: _int(c['credits']),
                  classSection: _str(c['classSection']),
                  schedule: _str(c['schedule']),
                  room: _str(c['room']),
                ),
              )
              .toList()
          : const [],
      lastConsultation: r['last_consultation'] as String?,
      phone: r['phone'] as String?,
      email: r['email'] as String?,
    );
  }

  static ThesisAdvisee _parseThesisAdvisee(Map<String, dynamic> r) {
    final rawRevs = r['thesis_revisions'];
    final revisions = rawRevs is List
        ? rawRevs
            .whereType<Map<String, dynamic>>()
            .map(
              (rev) => ThesisRevisionDiff(
                id: _str(rev['id']),
                chapter: _str(rev['chapter']),
                submissionDate: _str(rev['submission_date']),
                revisionRound: _int(rev['revision_round'], 1),
                studentSummary: _str(rev['student_summary']),
                lecturerFeedbackBefore: _str(rev['lecturer_feedback_before']),
                beforeContent: _str(rev['before_content']),
                afterContent: _str(rev['after_content']),
                highlightedChanges: _strList(rev['highlighted_changes']),
                status: _str(rev['status'], 'Menunggu Review'),
                lecturerDecisionNotes: rev['lecturer_decision_notes'] as String?,
              ),
            )
            .toList()
        : const <ThesisRevisionDiff>[];
    return ThesisAdvisee(
      nim: _str(r['nim']),
      name: _str(r['name']),
      title: _str(r['title']),
      roleInThesis: _str(r['role_in_thesis'], 'Pembimbing 1'),
      stage: _parseThesisStage(r['stage']),
      progress: _double(r['progress']),
      lastGuidanceDate: _str(r['last_guidance_date'], 'Hari ini'),
      pendingAction: _str(r['pending_action']),
      totalConsultations: _int(r['total_consultations']),
      nextTarget: r['next_target'] as String?,
      revisions: revisions,
    );
  }

  static ThesisScheduleItem _parseThesisSchedule(Map<String, dynamic> r) =>
      ThesisScheduleItem(
        studentName: _str(r['student_name']),
        nim: _str(r['nim']),
        type: _str(r['type']),
        topic: _str(r['topic']),
        dateLabel: _str(r['date_label']),
        timeLabel: _str(r['time_label']),
        location: _str(r['location']),
      );

  static CampusNotice _parseNotice(Map<String, dynamic> r) => CampusNotice(
    title: _str(r['title']),
    publishedAt: DateTime.tryParse(_str(r['published_at'])) ?? DateTime.now(),
    body: _str(r['body']),
  );

  static CampusGuide _parseGuide(Map<String, dynamic> r) => CampusGuide(
    title: _str(r['title']),
    content: _str(r['content']),
  );

  static String _str(Object? v, [String fallback = '']) =>
      v is String ? v : fallback;
  static int _int(Object? v, [int fallback = 0]) =>
      v is num ? v.toInt() : fallback;
  static double _double(Object? v, [double fallback = 0.0]) =>
      v is num ? v.toDouble() : fallback;
  static List<String> _strList(Object? v) =>
      v is List ? v.whereType<String>().toList() : const [];
}
