// Backend Supabase (PostgREST) untuk Role Mahasiswa yang terhubung langsung
// ke tabel bersama pa_advisees, pa_semester_metrics, dan advisor_profiles
// sehingga pembaruan dari Dosen PA / Pembimbing langsung sinkron ke beranda mahasiswa.

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dashboard_models.dart';
import 'dashboard_repository.dart';
import 'student_profile.dart';
import 'supabase_config.dart';

class SupabaseStudentRepository implements DashboardRepository {
  SupabaseStudentRepository({
    SupabaseConfig? config,
    http.Client Function()? clientFactory,
    this.fallback,
  }) : config = config ?? SupabaseConfig.fromEnvironment,
       _clientFactory = clientFactory ?? http.Client.new;

  final SupabaseConfig config;
  final http.Client Function() _clientFactory;
  final DashboardRepository? fallback;

  /// Memilih SupabaseStudentRepository saat konfigurasi Supabase aktif;
  /// jika belum dikonfigurasi, otomatis memakai DemoDashboardRepository lokal.
  static DashboardRepository createDefault() {
    if (SupabaseConfig.fromEnvironment.isConfigured) {
      return SupabaseStudentRepository(
        fallback: const DemoDashboardRepository(),
      );
    }
    return const DemoDashboardRepository();
  }

  @override
  Future<DashboardData> load(String nim) async {
    if (!config.isConfigured) {
      if (fallback != null) return await fallback!.load(nim);
      return const DashboardData();
    }

    final client = _clientFactory();
    try {
      final results = await Future.wait([
        _getList(client, 'pa_advisees', {
          'nim': 'eq.$nim',
          'select': '*,student_profiles(*),pa_semester_metrics(*)',
        }),
        _getList(client, 'student_schedules', {
          'student_nim': 'eq.$nim',
          'order': 'starts_at.asc',
        }),
        _getList(client, 'campus_counseling', {}),
      ]);

      final paRows = results[0];
      if (paRows.isEmpty) {
        if (fallback != null) return await fallback!.load(nim);
        return const DashboardData();
      }

      final row = paRows.first;
      final advisorCode = _str(row['advisor_code']);
      String? advisorName;
      List<Map<String, dynamic>> notices = const [];
      List<Map<String, dynamic>> guideRows = const [];

      if (advisorCode.isNotEmpty) {
        final advisorResults = await Future.wait([
          _getList(client, 'advisor_profiles', {'code': 'eq.$advisorCode'}),
          _getList(client, 'advisor_notices', {
            'advisor_code': 'eq.$advisorCode',
            'order': 'published_at.desc',
          }),
          _getList(client, 'advisor_guides', {
            'advisor_code': 'eq.$advisorCode',
          }),
        ]);
        if (advisorResults[0].isNotEmpty) {
          advisorName = _str(advisorResults[0].first['name']);
        }
        notices = advisorResults[1];
        guideRows = advisorResults[2];
      }

      Map<String, dynamic>? sp;
      final rawSp = row['student_profiles'];
      if (rawSp is List && rawSp.isNotEmpty && rawSp.first is Map) {
        sp = Map<String, dynamic>.from(rawSp.first as Map);
      } else if (rawSp is Map<String, dynamic>) {
        sp = rawSp;
      }

      final rawMetrics = row['pa_semester_metrics'];
      final metricRows = rawMetrics is List
          ? rawMetrics.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      metricRows.sort((a, b) => _int(a['semester']).compareTo(_int(b['semester'])));

      var cumulative = 0;
      final semesters = <SemesterResult>[];
      for (final m in metricRows) {
        final cr = _int(m['credits']);
        cumulative += cr;
        semesters.add(
          SemesterResult(
            semester: _int(m['semester']),
            ips: _double(m['ips']),
            gpa: _double(m['ipk']),
            credits: cr,
            cumulativeCredits: cumulative,
          ),
        );
      }

      final semester = _int(row['semester'], 1);
      final passedCredits = _int(row['passed_credits']);
      final requiredCredits = _int(row['required_credits'], 144);
      final gpa = _double(row['gpa']);
      final latestIps = row['latest_ips'] == null
          ? null
          : _double(row['latest_ips']);

      final profile = StudentProfile(
        nim: nim,
        role: UserRole.student,
        name: _str(row['name'], nim),
        faculty: _str(sp?['faculty'], 'Fakultas Ilmu Komputer'),
        major: _str(sp?['major'], 'Teknik Informatika'),
        status: _str(row['study_status'], 'Aktif'),
        entryYear: _int(sp?['entry_year'], 2024),
        semester: semester,
        advisor: advisorName ?? (advisorCode.isEmpty ? null : advisorCode),
        gpa: gpa,
        latestGpa: latestIps,
        passedCredits: passedCredits,
      );

      final progress = StudyProgress(
        currentSemester: semester,
        maxSemesters: 14,
        passedCredits: passedCredits,
        requiredCredits: requiredCredits,
        gpa: gpa,
        aGrades: sp == null ? null : _int(sp['a_grades']),
        gradedCourses: sp == null ? null : _int(sp['graded_courses']),
        predicate: sp?['predicate'] as String?,
        completedSemesters: (semester - 1).clamp(0, 14),
        plannedSemesters: semester > 8 ? semester : 8,
      );

      final classes = results[1]
          .map(
            (s) => ClassSchedule(
              code: _str(s['code']),
              title: _str(s['title']),
              startsAt: DateTime.tryParse(_str(s['starts_at'])) ?? DateTime.now(),
              endsAt: DateTime.tryParse(_str(s['ends_at'])) ?? DateTime.now(),
              room: _str(s['room']),
              lecturer: _str(s['lecturer']),
              meeting: s['meeting'] is int ? s['meeting'] as int : null,
              method: s['method'] as String?,
            ),
          )
          .toList();

      final counseling = results[2]
          .map(
            (c) => CounselingSession(
              day: _str(c['day']),
              time: _str(c['time']),
              counselor: _str(c['counselor']),
              kind: _str(c['kind']),
              method: _str(c['method']),
              isOpen: c['is_open'] != false,
            ),
          )
          .toList();

      final krsStatus = _str(row['krs_status'], 'pending');
      final paNote = _str(row['note']);
      final krsNotice = CampusNotice(
        title:
            'Status Perwalian KRS dari ${advisorName ?? 'Dosen PA'}: ${krsStatus == 'approved' ? 'Disetujui' : krsStatus == 'revision' ? 'Perlu Revisi' : 'Menunggu ACC'}',
        publishedAt: DateTime.now(),
        body: paNote.isEmpty
            ? 'Status KRS Anda saat ini tercatat sebagai $krsStatus oleh Dosen PA.'
            : 'Catatan Dosen PA (${advisorName ?? advisorCode}): $paNote',
      );

      final announcements = <CampusNotice>[
        krsNotice,
        ...notices
            .where((n) => n['kind'] == 'announcement')
            .map(
              (n) => CampusNotice(
                title: _str(n['title']),
                publishedAt:
                    DateTime.tryParse(_str(n['published_at'])) ?? DateTime.now(),
                body: _str(n['body']),
              ),
            ),
      ];

      final news = notices
          .where((n) => n['kind'] == 'news')
          .map(
            (n) => CampusNotice(
              title: _str(n['title']),
              publishedAt:
                  DateTime.tryParse(_str(n['published_at'])) ?? DateTime.now(),
              body: _str(n['body']),
            ),
          )
          .toList();

      final guides = guideRows
          .map(
            (g) => CampusGuide(
              title: _str(g['title']),
              content: _str(g['content']),
            ),
          )
          .toList();

      return DashboardData(
        student: profile,
        progress: progress,
        classes: classes,
        announcements: announcements,
        news: news,
        counseling: counseling,
        guides: guides,
        semesters: semesters,
        outstandingBillCount: sp == null ? 0 : _int(sp['outstanding_bill_count']),
      );
    } catch (_) {
      if (fallback != null) return await fallback!.load(nim);
      return const DashboardData();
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
      throw StateError('Supabase error pada tabel $table (${response.statusCode}).');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) return const [];
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  static String _str(Object? v, [String fallback = '']) =>
      v is String ? v : fallback;
  static int _int(Object? v, [int fallback = 0]) =>
      v is num ? v.toInt() : fallback;
  static double _double(Object? v, [double fallback = 0.0]) =>
      v is num ? v.toDouble() : fallback;
}
