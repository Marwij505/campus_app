// Model data khusus dashboard dosen: profil dosen, mata kuliah diampu,
// mahasiswa bimbingan akademik (PA), mahasiswa bimbingan tugas akhir (TA),
// serta jadwal bimbingan/sidang TA.

import 'dashboard_models.dart';
import 'student_profile.dart';

/// Identitas dan ringkasan beban akademik seorang dosen.
class LecturerProfile {
  const LecturerProfile({
    required this.code,
    required this.type,
    required this.name,
    required this.nidn,
    required this.faculty,
    required this.department,
    required this.academicRank,
    required this.status,
    required this.homebase,
  });

  final String code;
  final LecturerType type;
  final String name;
  final String nidn;
  final String faculty;
  final String department;
  final String academicRank;
  final String status;
  final String homebase;

  bool get isThesisAdvisor => type == LecturerType.academicAndThesis;

  String get roleLabel =>
      isThesisAdvisor ? 'Dosen Akademik + Pembimbing TA' : 'Dosen Akademik';
}

/// Ringkasan capaian & beban semester berjalan untuk panel statistik dosen.
class LecturerWorkload {
  const LecturerWorkload({
    this.totalCourses = 0,
    this.totalClasses = 0,
    this.totalCredits = 0,
    this.totalStudents = 0,
    this.completedMeetings = 0,
    this.targetMeetings = 0,
    this.gradedClasses = 0,
    this.paApproved = 0,
    this.paTotal = 0,
    this.attendanceRate = 0,
    this.thesisActive = 0,
    this.thesisCapacity = 0,
    this.thesisPendingReviews = 0,
    this.thesisReadyDefense = 0,
  });

  final int totalCourses;
  final int totalClasses;
  final int totalCredits;
  final int totalStudents;
  final int completedMeetings;
  final int targetMeetings;
  final int gradedClasses;
  final int paApproved;
  final int paTotal;
  final double attendanceRate;
  final int thesisActive;
  final int thesisCapacity;
  final int thesisPendingReviews;
  final int thesisReadyDefense;
}

/// Satu kelas mata kuliah yang diampu dosen pada semester berjalan.
class LecturerCourseClass {
  const LecturerCourseClass({
    required this.code,
    required this.title,
    required this.classCode,
    required this.credits,
    required this.studentCount,
    required this.scheduleText,
    required this.room,
    required this.method,
    required this.completedMeetings,
    required this.totalMeetings,
    required this.gradeSubmitted,
  });

  final String code;
  final String title;
  final String classCode;
  final int credits;
  final int studentCount;
  final String scheduleText;
  final String room;
  final String method;
  final int completedMeetings;
  final int totalMeetings;
  final bool gradeSubmitted;
}

/// Status persetujuan KRS mahasiswa bimbingan akademik (PA).
enum KrsApprovalStatus { approved, pending, revision }

/// Satu mata kuliah yang diajukan mahasiswa dalam KRS untuk divalidasi Dosen PA.
class ProposedKrsCourse {
  const ProposedKrsCourse({
    required this.code,
    required this.name,
    required this.credits,
    required this.classSection,
    required this.schedule,
    required this.room,
  });

  final String code;
  final String name;
  final int credits;
  final String classSection;
  final String schedule;
  final String room;
}

/// Satu mata kuliah dalam profil peminatan / riwayat studi mahasiswa PA.
class AdviseeCourseItem {
  const AdviseeCourseItem({
    required this.code,
    required this.title,
    required this.credits,
    required this.grade,
    this.isClusterCore = true,
    this.status = 'Lulus',
  });

  final String code;
  final String title;
  final int credits;
  final String grade;
  final bool isClusterCore;
  final String status;
}

/// Satu titik data riwayat IPS & IPK per semester untuk grafik tren mahasiswa PA.
class AdviseeSemesterMetric {
  const AdviseeSemesterMetric({
    required this.semester,
    required this.ips,
    required this.ipk,
    required this.credits,
    this.note,
  });

  final int semester;
  final double ips;
  final double ipk;
  final int credits;
  final String? note;
}

/// Notifikasi peringatan penurunan IPS beserta analisis permasalahan mahasiswa.
class IpsDropAlert {
  const IpsDropAlert({
    required this.fromSemester,
    required this.toSemester,
    required this.previousIps,
    required this.currentIps,
    required this.severity,
    required this.summary,
    required this.causes,
    required this.studentIssues,
    required this.recommendation,
  });

  final int fromSemester;
  final int toSemester;
  final double previousIps;
  final double currentIps;
  final String severity;
  final String summary;
  final List<String> causes;
  final List<String> studentIssues;
  final String recommendation;

  double get dropAmount => previousIps - currentIps;
}

/// Level peringatan otomatis untuk fitur Pantauan Masa Studi (Smt 9–14).
enum StudyMonitoringTier {
  normal('Normal'),
  extendedStudy('Studi Lanjut'), // Semester 9-10
  studyWarning('Waspada Masa Studi'), // Semester 11-12
  criticalDo('Kritis Batas DO'), // Semester 13-14+
  graduated('Lulus / Yudisium');

  const StudyMonitoringTier(this.label);
  final String label;
}

/// Satu mahasiswa bimbingan akademik (PA) lengkap dengan profil peminatan,
/// riwayat IPK/IPS, pantauan masa studi (Smt 9-14), dan notifikasi permasalahan studi.
class AcademicAdvisee {
  const AcademicAdvisee({
    required this.nim,
    required this.name,
    required this.semester,
    required this.gpa,
    required this.takenCredits,
    required this.krsStatus,
    required this.note,
    this.latestIps,
    this.passedCredits = 0,
    this.requiredCredits = 144,
    this.maxSemesters = 14,
    this.isGraduated = false,
    this.studyStatus = 'Aktif',
    this.interestCluster = 'Umum Informatika',
    this.clusterMatchScore,
    this.clusterCourses = const [],
    this.semesterHistory = const [],
    this.ipsDropAlert,
    this.attendanceRate,
    this.retakeCount = 0,
    this.major = 'Teknik Informatika',
    this.entryYear,
    this.maxCredits = 24,
    this.krsSubmissionDate,
    this.proposedCourses = const [],
    this.lastConsultation,
    this.phone,
    this.email,
  });

  final String nim;
  final String name;
  final int semester;
  final double gpa;
  final int takenCredits;
  final KrsApprovalStatus krsStatus;
  final String note;
  final double? latestIps;
  final int passedCredits;
  final int requiredCredits;
  final int maxSemesters;
  final bool isGraduated;
  final String studyStatus;
  final String interestCluster;
  final double? clusterMatchScore;
  final List<AdviseeCourseItem> clusterCourses;
  final List<AdviseeSemesterMetric> semesterHistory;
  final IpsDropAlert? ipsDropAlert;
  final double? attendanceRate;
  final int retakeCount;
  final String major;
  final int? entryYear;
  final int maxCredits;
  final String? krsSubmissionDate;
  final List<ProposedKrsCourse> proposedCourses;
  final String? lastConsultation;
  final String? phone;
  final String? email;

  /// Aktif dalam Pantauan Masa Studi apabila semester >= 9 dan belum lulus.
  bool get isFinalYear => semester >= 9 && !isGraduated;
  bool get isUnderStudyMonitoring => isFinalYear;
  bool get hasIpsDrop => ipsDropAlert != null && !isGraduated;
  bool get exceedsMaxCredits => takenCredits > maxCredits;
  int get remainingCredits =>
      isGraduated ? 0 : (requiredCredits - passedCredits).clamp(0, requiredCredits);
  int get remainingSemesters =>
      isGraduated ? 0 : (maxSemesters - semester).clamp(0, maxSemesters);

  StudyMonitoringTier get monitoringTier {
    if (isGraduated) return StudyMonitoringTier.graduated;
    if (semester >= 13) return StudyMonitoringTier.criticalDo;
    if (semester >= 11) return StudyMonitoringTier.studyWarning;
    if (semester >= 9) return StudyMonitoringTier.extendedStudy;
    return StudyMonitoringTier.normal;
  }

  AcademicAdvisee copyWith({
    int? semester,
    bool? isGraduated,
    String? studyStatus,
    KrsApprovalStatus? krsStatus,
    String? note,
  }) => AcademicAdvisee(
    nim: nim,
    name: name,
    semester: semester ?? this.semester,
    gpa: gpa,
    takenCredits: takenCredits,
    krsStatus: krsStatus ?? this.krsStatus,
    note: note ?? this.note,
    latestIps: latestIps,
    passedCredits: passedCredits,
    requiredCredits: requiredCredits,
    maxSemesters: maxSemesters,
    isGraduated: isGraduated ?? this.isGraduated,
    studyStatus: studyStatus ?? this.studyStatus,
    interestCluster: interestCluster,
    clusterMatchScore: clusterMatchScore,
    clusterCourses: clusterCourses,
    semesterHistory: semesterHistory,
    ipsDropAlert: ipsDropAlert,
    attendanceRate: attendanceRate,
    retakeCount: retakeCount,
    major: major,
    entryYear: entryYear,
    maxCredits: maxCredits,
    krsSubmissionDate: krsSubmissionDate,
    proposedCourses: proposedCourses,
    lastConsultation: lastConsultation,
    phone: phone,
    email: email,
  );
}

/// Tahapan pengerjaan Tugas Akhir / Skripsi mahasiswa bimbingan.
enum ThesisStage { proposal, chapter1To3, research, finalDraft, readyDefense }

/// Data komparasi Before dan After revisi naskah skripsi mahasiswa.
class ThesisRevisionDiff {
  const ThesisRevisionDiff({
    required this.id,
    required this.chapter,
    required this.submissionDate,
    required this.revisionRound,
    required this.studentSummary,
    required this.lecturerFeedbackBefore,
    required this.beforeContent,
    required this.afterContent,
    this.highlightedChanges = const [],
    this.status = 'Menunggu Review',
    this.lecturerDecisionNotes,
  });

  final String id;
  final String chapter;
  final String submissionDate;
  final int revisionRound;
  final String studentSummary;
  final String lecturerFeedbackBefore;
  final String beforeContent;
  final String afterContent;
  final List<String> highlightedChanges;
  final String status;
  final String? lecturerDecisionNotes;

  ThesisRevisionDiff copyWith({
    String? status,
    String? lecturerDecisionNotes,
  }) => ThesisRevisionDiff(
    id: id,
    chapter: chapter,
    submissionDate: submissionDate,
    revisionRound: revisionRound,
    studentSummary: studentSummary,
    lecturerFeedbackBefore: lecturerFeedbackBefore,
    beforeContent: beforeContent,
    afterContent: afterContent,
    highlightedChanges: highlightedChanges,
    status: status ?? this.status,
    lecturerDecisionNotes: lecturerDecisionNotes ?? this.lecturerDecisionNotes,
  );
}

/// Satu mahasiswa bimbingan Tugas Akhir (khusus dosen pembimbing TA).
class ThesisAdvisee {
  const ThesisAdvisee({
    required this.nim,
    required this.name,
    required this.title,
    required this.roleInThesis,
    required this.stage,
    required this.progress,
    required this.lastGuidanceDate,
    required this.pendingAction,
    this.totalConsultations = 0,
    this.nextTarget,
    this.revisions = const [],
  });

  final String nim;
  final String name;
  final String title;
  final String roleInThesis;
  final ThesisStage stage;
  final double progress;
  final String lastGuidanceDate;
  final String pendingAction;
  final int totalConsultations;
  final String? nextTarget;
  final List<ThesisRevisionDiff> revisions;

  bool get hasRevisions => revisions.isNotEmpty;
  int get pendingRevisionsCount =>
      revisions.where((r) => r.status == 'Menunggu Review').length;

  ThesisAdvisee copyWith({
    ThesisStage? stage,
    double? progress,
    String? lastGuidanceDate,
    String? pendingAction,
    int? totalConsultations,
    String? nextTarget,
    List<ThesisRevisionDiff>? revisions,
  }) => ThesisAdvisee(
    nim: nim,
    name: name,
    title: title,
    roleInThesis: roleInThesis,
    stage: stage ?? this.stage,
    progress: progress ?? this.progress,
    lastGuidanceDate: lastGuidanceDate ?? this.lastGuidanceDate,
    pendingAction: pendingAction ?? this.pendingAction,
    totalConsultations: totalConsultations ?? this.totalConsultations,
    nextTarget: nextTarget ?? this.nextTarget,
    revisions: revisions ?? this.revisions,
  );
}

/// Satu jadwal bimbingan, seminar proposal, atau sidang TA.
class ThesisScheduleItem {
  const ThesisScheduleItem({
    required this.studentName,
    required this.nim,
    required this.type,
    required this.topic,
    required this.dateLabel,
    required this.timeLabel,
    required this.location,
  });

  final String studentName;
  final String nim;
  final String type;
  final String topic;
  final String dateLabel;
  final String timeLabel;
  final String location;
}

/// Paket lengkap data dashboard dosen.
class LecturerDashboardData {
  const LecturerDashboardData({
    this.profile,
    this.workload = const LecturerWorkload(),
    this.schedules = const [],
    this.courses = const [],
    this.paAdvisees = const [],
    this.thesisAdvisees = const [],
    this.thesisSchedules = const [],
    this.announcements = const [],
    this.news = const [],
    this.guides = const [],
  });

  final LecturerProfile? profile;
  final LecturerWorkload workload;
  final List<ClassSchedule> schedules;
  final List<LecturerCourseClass> courses;
  final List<AcademicAdvisee> paAdvisees;
  final List<ThesisAdvisee> thesisAdvisees;
  final List<ThesisScheduleItem> thesisSchedules;
  final List<CampusNotice> announcements;
  final List<CampusNotice> news;
  final List<CampusGuide> guides;
}

