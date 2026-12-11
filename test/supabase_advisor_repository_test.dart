// Uji unit backend Supabase khusus Role Dosen Pembimbing (PA + Pembimbing TA)
// menggunakan MockClient tanpa membutuhkan koneksi internet nyata.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:campus_app/data/lecturer_models.dart';
import 'package:campus_app/data/student_profile.dart';
import 'package:campus_app/data/supabase_advisor_repository.dart';
import 'package:campus_app/data/supabase_config.dart';
import 'package:campus_app/data/supabase_leave_sync.dart';
import 'package:campus_app/data/supabase_student_repository.dart';
import 'package:campus_app/features/leave/leave_models.dart';
import 'package:campus_app/features/leave/leave_repository.dart';

void main() {
  const testConfig = SupabaseConfig(
    url: 'https://demo.supabase.co',
    anonKey: 'anon-test-key',
  );

  http.Response jsonOk(Object body) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  test('SupabaseAdvisorRepository memuat data lengkap Dosen Pembimbing (DOS002)', () async {
    final repo = SupabaseAdvisorRepository(
      config: testConfig,
      clientFactory: () => MockClient((request) async {
        expect(request.headers['apikey'], 'anon-test-key');
        expect(request.headers['Authorization'], 'Bearer anon-test-key');
        final path = request.url.path;

        if (path.endsWith('/advisor_profiles')) {
          return jsonOk([
            {
              'code': 'DOS002',
              'nidn': '0312058702',
              'name': 'Dr. Ir. Ratna Sari, S.T., M.T.',
              'faculty': 'Fakultas Ilmu Komputer',
              'department': 'Teknik Informatika',
              'academic_rank': 'Lektor Kepala',
              'status': 'Aktif Mengajar',
              'homebase': 'S1 Teknik Informatika',
              'lecturer_type': 'academicAndThesis',
              'thesis_capacity': 8,
              'attendance_rate': 0.94,
            },
          ]);
        }
        if (path.endsWith('/advisor_courses')) {
          return jsonOk([
            {
              'code': 'IF3105',
              'title': 'Rekayasa Perangkat Lunak',
              'class_code': 'A',
              'credits': 3,
              'student_count': 38,
              'schedule_text': 'Senin · 09:00 - 11:30',
              'room': 'Ruang R-402',
              'method': 'Tatap Muka',
              'completed_meetings': 11,
              'total_meetings': 14,
              'grade_submitted': true,
            },
          ]);
        }
        if (path.endsWith('/pa_advisees')) {
          return jsonOk([
            {
              'nim': '20220801004',
              'name': 'Bayu Setiawan',
              'semester': 9,
              'gpa': 3.12,
              'latest_ips': 2.55,
              'taken_credits': 9,
              'passed_credits': 135,
              'required_credits': 144,
              'study_status': 'Mahasiswa Akhir · Semester 9',
              'interest_cluster': 'Kecerdasan Buatan & Data Science',
              'cluster_match_score': 0.87,
              'attendance_rate': 0.71,
              'retake_count': 1,
              'krs_status': 'pending',
              'note': 'Perlu pendampingan TA.',
              'pa_advisee_courses': [
                {
                  'code': 'IF4302',
                  'title': 'Pembelajaran Mesin Lanjut',
                  'credits': 3,
                  'grade': 'C-',
                  'is_cluster_core': true,
                  'status': 'Mengulang',
                },
              ],
              'pa_semester_metrics': [
                {'semester': 8, 'ips': 3.48, 'ipk': 3.35, 'credits': 9},
                {'semester': 9, 'ips': 2.55, 'ipk': 3.12, 'credits': 9},
              ],
              'pa_ips_drop_alerts': [
                {
                  'from_semester': 8,
                  'to_semester': 9,
                  'previous_ips': 3.48,
                  'current_ips': 2.55,
                  'severity': 'Kritis',
                  'summary': 'IPS turun tajam 0.93 poin.',
                  'causes': ['Kesulitan akuisisi dataset TA'],
                  'student_issues': ['Jeda bimbingan 3 minggu'],
                  'recommendation': 'Konseling PA tatap muka.',
                },
              ],
            },
          ]);
        }
        if (path.endsWith('/thesis_advisees')) {
          return jsonOk([
            {
              'nim': '20230801012',
              'name': 'Fajar Ramadhan',
              'title': 'Deteksi Anomali Jaringan Random Forest',
              'role_in_thesis': 'Pembimbing 1',
              'stage': 'readyDefense',
              'progress': 0.92,
              'last_guidance_date': '2 hari lalu',
              'pending_action': 'ACC Pendaftaran Sidang',
            },
          ]);
        }
        return jsonOk([]);
      }),
    );

    final data = await repo.load('DOS002');
    expect(data.profile?.name, 'Dr. Ir. Ratna Sari, S.T., M.T.');
    expect(data.profile?.type, LecturerType.academicAndThesis);
    expect(data.courses.length, 1);
    expect(data.paAdvisees.length, 1);

    final bayu = data.paAdvisees.first;
    expect(bayu.isFinalYear, isTrue);
    expect(bayu.interestCluster, 'Kecerdasan Buatan & Data Science');
    expect(bayu.clusterCourses.single.code, 'IF4302');
    expect(bayu.semesterHistory.length, 2);
    expect(bayu.ipsDropAlert?.severity, 'Kritis');
    expect(bayu.ipsDropAlert?.causes.first, contains('dataset TA'));

    expect(data.thesisAdvisees.single.stage, ThesisStage.readyDefense);
    expect(data.workload.thesisReadyDefense, 1);
    expect(data.workload.paTotal, 1);
  });

  test('Mutasi ACC KRS PA, progres TA, dan log bimbingan mengirim request PostgREST yang benar', () async {
    final recorded = <(String method, String path, Map<String, dynamic> body)>[];
    final repo = SupabaseAdvisorRepository(
      config: testConfig,
      clientFactory: () => MockClient((request) async {
        recorded.add((
          request.method,
          request.url.path,
          jsonDecode(request.body) as Map<String, dynamic>,
        ));
        return http.Response('[]', 200);
      }),
    );

    await repo.updatePaKrsStatus(
      advisorCode: 'DOS002',
      studentNim: '20220801004',
      status: KrsApprovalStatus.approved,
      note: 'Disetujui',
    );
    await repo.updateThesisProgress(
      advisorCode: 'DOS002',
      studentNim: '20230801012',
      stage: ThesisStage.readyDefense,
      progress: 0.95,
      lastGuidanceDate: 'Baru saja',
      pendingAction: 'Terjadwal Sidang',
    );
    await repo.addGuidanceLog(
      advisorCode: 'DOS002',
      studentNim: '20230801012',
      note: 'Revisi Bab 4 selesai.',
    );

    expect(recorded.length, 3);
    expect(recorded[0].$1, 'PATCH');
    expect(recorded[0].$2, '/rest/v1/pa_advisees');
    expect(recorded[0].$3['krs_status'], 'approved');

    expect(recorded[1].$1, 'PATCH');
    expect(recorded[1].$2, '/rest/v1/thesis_advisees');
    expect(recorded[1].$3['stage'], 'readyDefense');

    expect(recorded[2].$1, 'POST');
    expect(recorded[2].$2, '/rest/v1/thesis_guidance_logs');
    expect(recorded[2].$3['note'], 'Revisi Bab 4 selesai.');
  });

  test('Kolaborasi lintas role: Mahasiswa membaca status PA & Izin Online sinkron ke BAP & Dosen', () async {
    final studentRepo = SupabaseStudentRepository(
      config: testConfig,
      clientFactory: () => MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/pa_advisees')) {
          return jsonOk([
            {
              'nim': '20240801001',
              'advisor_code': 'DOS001',
              'name': 'Reifan Ardissa',
              'semester': 5,
              'gpa': 3.73,
              'latest_ips': 3.81,
              'passed_credits': 86,
              'required_credits': 144,
              'study_status': 'Aktif · Berprestasi',
              'krs_status': 'approved',
              'note': 'KRS disetujui oleh Dr. Budi Santoso.',
              'student_profiles': [
                {
                  'faculty': 'Fakultas Ilmu Komputer',
                  'major': 'Teknik Informatika',
                  'entry_year': 2024,
                  'predicate': 'Dengan Pujian',
                  'a_grades': 24,
                  'graded_courses': 30,
                  'outstanding_bill_count': 0,
                },
              ],
              'pa_semester_metrics': [
                {'semester': 4, 'ips': 3.76, 'ipk': 3.71, 'credits': 23},
                {'semester': 5, 'ips': 3.81, 'ipk': 3.73, 'credits': 21},
              ],
            },
          ]);
        }
        if (path.endsWith('/advisor_profiles')) {
          return jsonOk([
            {'code': 'DOS001', 'name': 'Dr. Budi Santoso, M.Kom.'},
          ]);
        }
        return jsonOk([]);
      }),
    );

    final studentData = await studentRepo.load('20240801001');
    expect(studentData.student?.name, 'Reifan Ardissa');
    expect(studentData.student?.advisor, 'Dr. Budi Santoso, M.Kom.');
    expect(studentData.semesters.length, 2);
    expect(
      studentData.announcements.first.title,
      contains('Disetujui'),
    );

    // Sinkronisasi Izin Online lintas role (Mahasiswa -> BAP -> Dosen Akademik & Pembimbing)
    final leaveSync = SupabaseLeaveSync(
      config: testConfig,
      clientFactory: () => MockClient((request) async {
        if (request.method == 'GET' && request.url.path.endsWith('/leave_requests')) {
          return jsonOk([
            {
              'id': 'IZN-2026-0099',
              'student_nim': '20240801001',
              'student_name': 'Reifan Ardissa',
              'leave_type': 'Sakit',
              'start_date': '2026-10-12',
              'end_date': '2026-10-13',
              'reason': 'Demam tinggi',
              'recipient_codes': ['DOS001', 'DOS002'],
              'status': 'approved',
              'note': 'Disetujui BAP',
              'reviewer': 'BAP001',
              'submitted_at': '2026-10-11T08:00:00Z',
              'version': 1,
            },
          ]);
        }
        return jsonOk([]);
      }),
    );

    StudentProfile? activeUser = const StudentProfile(
      nim: 'DOS002',
      role: UserRole.lecturer,
      lecturerType: LecturerType.academicAndThesis,
    );
    final leaves = LeaveRepository(
      session: () => activeUser,
      supabaseSync: leaveSync,
    );
    await leaves.syncFromSupabase();
    expect(leaves.inbox.length, 1);
    expect(leaves.inbox.first.id, 'IZN-2026-0099');
    expect(leaves.inbox.first.status, LeaveStatus.approved);

    // Dosen Akademik (DOS001) juga menerima surat izin yang sama
    activeUser = const StudentProfile(
      nim: 'DOS001',
      role: UserRole.lecturer,
      lecturerType: LecturerType.academic,
    );
    expect(leaves.inbox.length, 1);
    expect(leaves.inbox.first.id, 'IZN-2026-0099');

    // Mahasiswa (20240801001) melihat status persetujuannya
    activeUser = const StudentProfile(
      nim: '20240801001',
      role: UserRole.student,
    );
    expect(leaves.inbox.length, 1);
    expect(leaves.inbox.first.status, LeaveStatus.approved);
    leaves.dispose();
  });
}
