// Layanan akses database Supabase untuk modul Dosen, Bimbingan Skripsi, dan BAP.
// Menyediakan fungsi baca/tulis ke tabel PostgreSQL yang didefinisikan di supabase/migrations/.

import '../core/supabase_config.dart';
import '../data/bap_models.dart';
import '../data/lecturer_models.dart';

class SiakadSupabaseService {
  const SiakadSupabaseService._();

  static bool get isReady =>
      SupabaseConfig.isInitialized && SupabaseConfig.clientOrNull != null;

  // =========================================================================
  // DOSEN & BIMBINGAN SKRIPSI (BEFORE - AFTER REVISI)
  // =========================================================================

  /// Mengambil daftar mahasiswa bimbingan skripsi beserta riwayat revisi Before-After.
  static Future<List<ThesisAdvisee>> fetchThesisAdvisees(String nip) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return const [];

    final rows = await client
        .from('thesis_advisees')
        .select('*, students(name), thesis_revision_diffs(*)')
        .eq('advisor_nip', nip)
        .order('id');

    return rows.map<ThesisAdvisee>((row) {
      final studentMap = row['students'] as Map<String, dynamic>?;
      final revRows = (row['thesis_revision_diffs'] as List<dynamic>?) ?? [];

      final revisions = revRows.map<ThesisRevisionDiff>((r) {
        final rMap = r as Map<String, dynamic>;
        final highlights = (rMap['highlighted_changes'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList();

        return ThesisRevisionDiff(
          id: rMap['id'] as String,
          chapter: rMap['chapter'] as String,
          submissionDate: rMap['submission_date'] as String,
          revisionRound: (rMap['revision_round'] as num?)?.toInt() ?? 1,
          studentSummary: rMap['student_summary'] as String,
          lecturerFeedbackBefore: rMap['lecturer_feedback_before'] as String,
          beforeContent: rMap['before_content'] as String,
          afterContent: rMap['after_content'] as String,
          highlightedChanges: highlights,
          status: rMap['status'] as String? ?? 'Menunggu Review',
          lecturerDecisionNotes: rMap['lecturer_decision_notes'] as String?,
        );
      }).toList();

      return ThesisAdvisee(
        id: row['id'] as String,
        studentNim: row['student_nim'] as String,
        studentName: studentMap?['name'] as String? ?? 'Mahasiswa',
        title: row['title'] as String,
        stage: row['stage'] as String,
        progress: (row['progress'] as num).toDouble(),
        lastLogbookDate: row['last_logbook_date'] as String,
        totalConsultations: (row['total_consultations'] as num).toInt(),
        status: row['status'] as String,
        nextTarget: row['next_target'] as String,
        revisions: revisions,
      );
    }).toList();
  }

  /// Menyimpan keputusan dosen (ACC / Minta Revisi Ulang) ke tabel thesis_revision_diffs.
  static Future<void> updateThesisRevisionDecision({
    required String revisionId,
    required String thesisId,
    required String newStatus,
    required String? notes,
    required double newProgress,
    required String newThesisStatus,
    required int newConsultations,
  }) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    await client
        .from('thesis_revision_diffs')
        .update({
          'status': newStatus,
          'lecturer_decision_notes': notes,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', revisionId);

    await client
        .from('thesis_advisees')
        .update({
          'progress': newProgress,
          'status': newThesisStatus,
          'total_consultations': newConsultations,
          'last_logbook_date': 'Hari Ini',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', thesisId);
  }

  // =========================================================================
  // MODUL BAP (KURIKULUM & MATA KULIAH)
  // =========================================================================

  /// Mengambil daftar master mata kuliah dari tabel course_masters.
  static Future<List<Coursemaster>> fetchCourseMasters() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return const [];

    final rows = await client
        .from('course_masters')
        .select()
        .order('semester')
        .order('code');

    return rows.map<Coursemaster>((row) {
      return Coursemaster(
        code: row['code'] as String,
        name: row['name'] as String,
        credits: (row['credits'] as num).toInt(),
        semester: (row['semester'] as num).toInt(),
        programStudy: row['program_study'] as String,
        prerequisite: row['prerequisite'] as String?,
        type: row['type'] as String? ?? 'Wajib',
      );
    }).toList();
  }

  /// Menambah atau memperbarui data mata kuliah di tabel course_masters.
  static Future<void> upsertCourseMaster(Coursemaster course) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    await client.from('course_masters').upsert({
      'code': course.code,
      'name': course.name,
      'credits': course.credits,
      'semester': course.semester,
      'program_study': course.programStudy,
      'prerequisite': course.prerequisite,
      'type': course.type,
    });
  }

  /// Menghapus mata kuliah dari tabel course_masters.
  static Future<void> deleteCourseMaster(String code) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return;

    await client.from('course_masters').delete().eq('code', code);
  }
}
