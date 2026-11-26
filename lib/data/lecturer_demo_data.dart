// Data dummy komprehensif untuk Dosen Akademik dan Dosen Pembimbing SIAKAD FASILKOM.
// Disediakan dua profil dosen uji:
// 1. DOS001: Dr. Ir. Hendra Gunawan, S.Kom., M.T. (Dosen Akademik / Pengampu Mata Kuliah)
// 2. DOS002: Prof. Dr. Sri Wahyuni, M.Kom., Ph.D. (Dosen Akademik & Pembimbing Akademik / DPA & Skripsi)

import 'lecturer_models.dart';

abstract final class LecturerDemoData {
  // ==========================================
  // PROFIL DOSEN
  // ==========================================

  static const profileDos001 = LecturerProfileData(
    nip: 'DOS001',
    nidn: '0312048001',
    nameWithTitle: 'Dr. Ir. Hendra Gunawan, S.Kom., M.T.',
    faculty: 'Fakultas Ilmu Komputer',
    department: 'Teknik Informatika',
    functionalRole: 'Lektor Kepala',
    status: 'Aktif Mengajar',
    activeSemester: 'Ganjil 2026/2027',
    email: 'hendra.gunawan@esaunggul.ac.id',
    roomOffice: 'Ruang Dosen FASILKOM Lt. 2 (R.204)',
    roleType: LecturerRoleType.academic,
  );

  static const profileDos002 = LecturerProfileData(
    nip: 'DOS002',
    nidn: '0328097502',
    nameWithTitle: 'Prof. Dr. Sri Wahyuni, M.Kom., Ph.D.',
    faculty: 'Fakultas Ilmu Komputer',
    department: 'Teknik Informatika & Sistem Informasi',
    functionalRole: 'Guru Besar / Lektor Kepala',
    status: 'Aktif Mengajar & Membimbing',
    activeSemester: 'Ganjil 2026/2027',
    email: 'sri.wahyuni@esaunggul.ac.id',
    roomOffice: 'Ruang DPA & Kaprodi TI Lt. 3 (R.310)',
    roleType: LecturerRoleType.both,
  );

  static LecturerProfileData getProfile(String nip) {
    if (nip == 'DOS002') return profileDos002;
    return profileDos001;
  }

  // ==========================================
  // STATISTIK DASHBOARD
  // ==========================================

  static const statsDos001 = LecturerDashboardStats(
    totalClasses: 4,
    totalCredits: 12,
    totalStudentsTaught: 148,
    averageAttendance: 92.4,
    bapCompletionRate: 87.5,
    totalAdvisees: 0,
    pendingKrsCount: 0,
    activeThesisCount: 0,
    studentsWarningCount: 0,
  );

  static const statsDos002 = LecturerDashboardStats(
    totalClasses: 3,
    totalCredits: 9,
    totalStudentsTaught: 116,
    averageAttendance: 95.8,
    bapCompletionRate: 94.0,
    totalAdvisees: 28,
    pendingKrsCount: 5,
    activeThesisCount: 6,
    studentsWarningCount: 2,
  );

  static LecturerDashboardStats getStats(String nip) {
    if (nip == 'DOS002') return statsDos002;
    return statsDos001;
  }

  // ==========================================
  // JADWAL MENGAJAR DOSEN
  // ==========================================

  static List<TeachingScheduleItem> getTeachingSchedules(String nip) {
    if (nip == 'DOS002') {
      return [
        const TeachingScheduleItem(
          id: 'SCH-0201',
          courseCode: 'TIF302',
          courseName: 'Basis Data Lanjut',
          classSection: 'KJ001',
          credits: 3,
          day: 'Senin',
          time: '08:00 - 10:30 WIB',
          room: 'Lab Basis Data (R.604)',
          currentMeeting: 6,
          totalMeetings: 14,
          enrolledStudents: 38,
          attendedStudents: 36,
          bapSubmitted: true,
          bapTopic: 'Normalisasi Database & Query Optimization',
          status: 'Selesai',
        ),
        const TeachingScheduleItem(
          id: 'SCH-0202',
          courseCode: 'TIF408',
          courseName: 'Algoritma & Pemrograman Lanjut',
          classSection: 'CR002',
          credits: 3,
          day: 'Selasa',
          time: '10:45 - 13:15 WIB',
          room: 'Lab Komputer 3 (R.603)',
          currentMeeting: 6,
          totalMeetings: 14,
          enrolledStudents: 42,
          attendedStudents: 40,
          bapSubmitted: false,
          bapTopic: 'Graf & Algoritma Lintasan Terpendek (Dijkstra)',
          status: 'Berlangsung',
        ),
        const TeachingScheduleItem(
          id: 'SCH-0203',
          courseCode: 'TIF501',
          courseName: 'Metodologi Penelitian & Seminar Proposal',
          classSection: 'KJ003',
          credits: 3,
          day: 'Kamis',
          time: '13:30 - 16:00 WIB',
          room: 'Ruang Teori 401',
          currentMeeting: 6,
          totalMeetings: 14,
          enrolledStudents: 36,
          attendedStudents: 35,
          bapSubmitted: false,
          bapTopic: 'Penyusunan Tinjauan Pustaka & Matriks Literatur',
          status: 'Akan Datang',
        ),
      ];
    }

    // Default DOS001
    return [
      const TeachingScheduleItem(
        id: 'SCH-0101',
        courseCode: 'TIF305',
        courseName: 'Pemrograman Mobile Berbasis Framework',
        classSection: 'CR001',
        credits: 3,
        day: 'Senin',
        time: '08:00 - 10:30 WIB',
        room: 'Lab Rekayasa Perangkat Lunak (R.601)',
        currentMeeting: 7,
        totalMeetings: 14,
        enrolledStudents: 38,
        attendedStudents: 36,
        bapSubmitted: true,
        bapTopic: 'State Management & Responsive Layout di Flutter',
        status: 'Berlangsung',
      ),
      const TeachingScheduleItem(
        id: 'SCH-0102',
        courseCode: 'TIF204',
        courseName: 'Pemrograman Berorientasi Objek (OOP)',
        classSection: 'KJ001',
        credits: 3,
        day: 'Senin',
        time: '13:00 - 15:30 WIB',
        room: 'Lab Komputer 2 (R.602)',
        currentMeeting: 7,
        totalMeetings: 14,
        enrolledStudents: 40,
        attendedStudents: 37,
        bapSubmitted: false,
        bapTopic: 'Polymorphism, Interface, & Abstract Class',
        status: 'Akan Datang',
      ),
      const TeachingScheduleItem(
        id: 'SCH-0103',
        courseCode: 'TIF401',
        courseName: 'Kecerdasan Buatan & Machine Learning',
        classSection: 'CR003',
        credits: 3,
        day: 'Rabu',
        time: '09:00 - 11:30 WIB',
        room: 'Lab Kecerdasan Komputasional (R.605)',
        currentMeeting: 6,
        totalMeetings: 14,
        enrolledStudents: 35,
        attendedStudents: 33,
        bapSubmitted: true,
        bapTopic: 'Supervised Learning & Klasifikasi Dataset',
        status: 'Akan Datang',
      ),
      const TeachingScheduleItem(
        id: 'SCH-0104',
        courseCode: 'TIF405',
        courseName: 'Rekayasa Perangkat Lunak',
        classSection: 'CR002',
        credits: 3,
        day: 'Kamis',
        time: '10:00 - 12:30 WIB',
        room: 'Ruang Teori 302',
        currentMeeting: 6,
        totalMeetings: 14,
        enrolledStudents: 35,
        attendedStudents: 32,
        bapSubmitted: false,
        bapTopic: 'Pemodelan Arsitektur Sistem dengan UML & Use Case',
        status: 'Akan Datang',
      ),
    ];
  }

  // ==========================================
  // RINGKASAN KELAS KULIAH & NILAI
  // ==========================================

  static List<TeachingClassSummary> getTeachingClasses(String nip) {
    if (nip == 'DOS002') {
      return const [
        TeachingClassSummary(
          courseCode: 'TIF302',
          courseName: 'Basis Data Lanjut',
          classSection: 'KJ001',
          credits: 3,
          totalStudents: 38,
          averageAttendance: 96.2,
          gradeInputStatus: 'Tugas 1-3 Terisi, Menunggu Nilai UTS',
          semester: 'Ganjil 2026/2027',
        ),
        TeachingClassSummary(
          courseCode: 'TIF408',
          courseName: 'Algoritma & Pemrograman Lanjut',
          classSection: 'CR002',
          credits: 3,
          totalStudents: 42,
          averageAttendance: 95.0,
          gradeInputStatus: 'Kuis & Praktikum Terisi 100%',
          semester: 'Ganjil 2026/2027',
        ),
        TeachingClassSummary(
          courseCode: 'TIF501',
          courseName: 'Metodologi Penelitian & Seminar Proposal',
          classSection: 'KJ003',
          credits: 3,
          totalStudents: 36,
          averageAttendance: 97.1,
          gradeInputStatus: 'Draf Proposal Bab 1-3 Masuk (85%)',
          semester: 'Ganjil 2026/2027',
        ),
      ];
    }

    return const [
      TeachingClassSummary(
        courseCode: 'TIF305',
        courseName: 'Pemrograman Mobile Berbasis Framework',
        classSection: 'CR001',
        credits: 3,
        totalStudents: 38,
        averageAttendance: 94.7,
        gradeInputStatus: 'Tugas Proyek 1 Selesai, Menunggu UTS',
        semester: 'Ganjil 2026/2027',
      ),
      TeachingClassSummary(
        courseCode: 'TIF204',
        courseName: 'Pemrograman Berorientasi Objek (OOP)',
        classSection: 'KJ001',
        credits: 3,
        totalStudents: 40,
        averageAttendance: 92.5,
        gradeInputStatus: 'Kuis 1 & Tugas 1 Terinput',
        semester: 'Ganjil 2026/2027',
      ),
      TeachingClassSummary(
        courseCode: 'TIF401',
        courseName: 'Kecerdasan Buatan & Machine Learning',
        classSection: 'CR003',
        credits: 3,
        totalStudents: 35,
        averageAttendance: 94.3,
        gradeInputStatus: 'Praktikum Python & Preprocessing Terisi',
        semester: 'Ganjil 2026/2027',
      ),
      TeachingClassSummary(
        courseCode: 'TIF405',
        courseName: 'Rekayasa Perangkat Lunak',
        classSection: 'CR002',
        credits: 3,
        totalStudents: 35,
        averageAttendance: 91.4,
        gradeInputStatus: 'Dokumen SRS Kelompok 1-7 Diperiksa',
        semester: 'Ganjil 2026/2027',
      ),
    ];
  }

  // ==========================================
  // PERSETUJUAN KRS MAHASISWA (APPROVAL KRS)
  // ==========================================

  static List<KrsApprovalRequest> getKrsApprovals(String nip) {
    return [
      KrsApprovalRequest(
        id: 'KRS-001',
        studentNim: '20240801001',
        studentName: 'Reifan Ardissa',
        major: 'Teknik Informatika',
        entryYear: 2024,
        semester: 5,
        gpa: 3.73,
        maxCredits: 24,
        proposedCredits: 21,
        submissionDate: '15 Agu 2026, 09:30 WIB',
        status: KrsStatus.pending,
        courses: const [
          KrsCourseItem(
            code: 'TIF305',
            name: 'Pemrograman Mobile Berbasis Framework',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Senin, 08:00 - 10:30',
            room: 'Lab RPL',
          ),
          KrsCourseItem(
            code: 'TIF401',
            name: 'Kecerdasan Buatan & Machine Learning',
            credits: 3,
            classSection: 'CR003',
            schedule: 'Rabu, 09:00 - 11:30',
            room: 'Lab Komputasi',
          ),
          KrsCourseItem(
            code: 'TIF405',
            name: 'Rekayasa Perangkat Lunak',
            credits: 3,
            classSection: 'CR002',
            schedule: 'Kamis, 10:00 - 12:30',
            room: 'R.302',
          ),
          KrsCourseItem(
            code: 'TIF302',
            name: 'Basis Data Lanjut',
            credits: 3,
            classSection: 'KJ001',
            schedule: 'Senin, 10:45 - 13:15',
            room: 'Lab Basis Data',
          ),
          KrsCourseItem(
            code: 'TIF310',
            name: 'Jaringan Komputer & Keamanan Siber',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Selasa, 13:30 - 16:00',
            room: 'Lab Jaringan',
          ),
          KrsCourseItem(
            code: 'TIF315',
            name: 'Interaksi Manusia dan Komputer (UI/UX)',
            credits: 3,
            classSection: 'KJ002',
            schedule: 'Jumat, 08:00 - 10:30',
            room: 'R.401',
          ),
          KrsCourseItem(
            code: 'UNI201',
            name: 'Kewirausahaan Berbasis Teknologi',
            credits: 3,
            classSection: 'CR005',
            schedule: 'Sabtu, 09:00 - 11:30',
            room: 'Daring / Zoom',
          ),
        ],
        advisorNotes: 'Rencana studi seimbang. Peminatan Mobile & AI relevan.',
      ),
      KrsApprovalRequest(
        id: 'KRS-002',
        studentNim: '20240803067',
        studentName: 'Salsabila Hamka',
        major: 'Sistem Informasi',
        entryYear: 2024,
        semester: 5,
        gpa: 3.82,
        maxCredits: 24,
        proposedCredits: 24,
        submissionDate: '15 Agu 2026, 11:15 WIB',
        status: KrsStatus.pending,
        courses: const [
          KrsCourseItem(
            code: 'TIF305',
            name: 'Pemrograman Mobile Berbasis Framework',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Senin, 08:00 - 10:30',
            room: 'Lab RPL',
          ),
          KrsCourseItem(
            code: 'TIF401',
            name: 'Kecerdasan Buatan & Machine Learning',
            credits: 3,
            classSection: 'CR003',
            schedule: 'Rabu, 09:00 - 11:30',
            room: 'Lab Komputasi',
          ),
          KrsCourseItem(
            code: 'TIF405',
            name: 'Rekayasa Perangkat Lunak',
            credits: 3,
            classSection: 'CR002',
            schedule: 'Kamis, 10:00 - 12:30',
            room: 'R.302',
          ),
          KrsCourseItem(
            code: 'TIF302',
            name: 'Basis Data Lanjut',
            credits: 3,
            classSection: 'KJ001',
            schedule: 'Senin, 10:45 - 13:15',
            room: 'Lab Basis Data',
          ),
          KrsCourseItem(
            code: 'TIF310',
            name: 'Jaringan Komputer & Keamanan Siber',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Selasa, 13:30 - 16:00',
            room: 'Lab Jaringan',
          ),
          KrsCourseItem(
            code: 'TIF315',
            name: 'Interaksi Manusia dan Komputer (UI/UX)',
            credits: 3,
            classSection: 'KJ002',
            schedule: 'Jumat, 08:00 - 10:30',
            room: 'R.401',
          ),
          KrsCourseItem(
            code: 'TIF320',
            name: 'Cloud Computing & DevOps',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Rabu, 13:30 - 16:00',
            room: 'Lab Server',
          ),
          KrsCourseItem(
            code: 'UNI201',
            name: 'Kewirausahaan Berbasis Teknologi',
            credits: 3,
            classSection: 'CR005',
            schedule: 'Sabtu, 09:00 - 11:30',
            room: 'Daring / Zoom',
          ),
        ],
        advisorNotes: 'Mengambil batas maksimal 24 SKS, IPK memenuhi syarat.',
      ),
      KrsApprovalRequest(
        id: 'KRS-003',
        studentNim: '20230801041',
        studentName: 'Dimas Wahyu Pratama',
        major: 'Teknik Informatika',
        entryYear: 2023,
        semester: 7,
        gpa: 3.51,
        maxCredits: 24,
        proposedCredits: 12,
        submissionDate: '14 Agu 2026, 14:20 WIB',
        status: KrsStatus.approved,
        courses: const [
          KrsCourseItem(
            code: 'TIF699',
            name: 'Tugas Akhir / Skripsi',
            credits: 6,
            classSection: 'TA01',
            schedule: 'Fleksibel Mandiri',
            room: 'Bimbingan PA',
          ),
          KrsCourseItem(
            code: 'TIF601',
            name: 'Kerja Praktik / Magang Industri',
            credits: 3,
            classSection: 'KP02',
            schedule: 'Mitra Industri',
            room: 'Lapangan',
          ),
          KrsCourseItem(
            code: 'TIF605',
            name: 'Etika Profesi & Hukum Siber',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Jumat, 14:00 - 16:30',
            room: 'R.304',
          ),
        ],
        advisorNotes: 'Disetujui. Fokus pada penyelesaian bab 4 skripsi.',
      ),
      KrsApprovalRequest(
        id: 'KRS-004',
        studentNim: '20250801018',
        studentName: 'Amanda Putri Lestari',
        major: 'Teknik Informatika',
        entryYear: 2025,
        semester: 3,
        gpa: 2.85,
        maxCredits: 20,
        proposedCredits: 22,
        submissionDate: '13 Agu 2026, 16:45 WIB',
        status: KrsStatus.revision,
        courses: const [
          KrsCourseItem(
            code: 'TIF201',
            name: 'Struktur Data & Algoritma',
            credits: 4,
            classSection: 'KJ001',
            schedule: 'Selasa, 08:00 - 11:20',
            room: 'Lab Komputer 1',
          ),
          KrsCourseItem(
            code: 'TIF204',
            name: 'Pemrograman Berorientasi Objek',
            credits: 3,
            classSection: 'CR002',
            schedule: 'Rabu, 10:00 - 12:30',
            room: 'Lab RPL',
          ),
        ],
        advisorNotes: 'SKS diajukan (22 SKS) melebihi jatah IPK (maksimal 20 SKS). Kurangi 1 mata kuliah pilihan.',
      ),
      KrsApprovalRequest(
        id: 'KRS-005',
        studentNim: '20240801089',
        studentName: 'Budi Santoso',
        major: 'Teknik Informatika',
        entryYear: 2024,
        semester: 5,
        gpa: 3.42,
        maxCredits: 24,
        proposedCredits: 20,
        submissionDate: '16 Agu 2026, 08:10 WIB',
        status: KrsStatus.pending,
        courses: const [
          KrsCourseItem(
            code: 'TIF305',
            name: 'Pemrograman Mobile Berbasis Framework',
            credits: 3,
            classSection: 'CR001',
            schedule: 'Senin, 08:00 - 10:30',
            room: 'Lab RPL',
          ),
          KrsCourseItem(
            code: 'TIF401',
            name: 'Kecerdasan Buatan & Machine Learning',
            credits: 3,
            classSection: 'CR003',
            schedule: 'Rabu, 09:00 - 11:30',
            room: 'Lab Komputasi',
          ),
          KrsCourseItem(
            code: 'TIF405',
            name: 'Rekayasa Perangkat Lunak',
            credits: 3,
            classSection: 'CR002',
            schedule: 'Kamis, 10:00 - 12:30',
            room: 'R.302',
          ),
          KrsCourseItem(
            code: 'TIF302',
            name: 'Basis Data Lanjut',
            credits: 3,
            classSection: 'KJ001',
            schedule: 'Senin, 10:45 - 13:15',
            room: 'Lab Basis Data',
          ),
        ],
        advisorNotes: 'Pilihan mata kuliah sesuai kurikulum.',
      ),
    ];
  }

  // ==========================================
  // DAFTAR MAHASISWA BIMBINGAN (ANAK WALI)
  // ==========================================

  static List<AdvisedStudent> getAdvisedStudents(String nip) {
    return const [
      AdvisedStudent(
        nim: '20240801002',
        name: 'Reifan Ardissa',
        major: 'Teknik Informatika',
        entryYear: 2024,
        currentSemester: 5,
        gpa: 3.73,
        ipsLatest: 3.85,
        passedCredits: 86,
        targetCredits: 144,
        krsStatusText: 'Menunggu ACC (21 SKS)',
        academicStatus: 'Aktif Berprestasi',
        hasWarning: false,
        lastConsultation: '12 Agu 2026',
        phone: '0812-3456-7890',
        email: 'reifan.ardissa@student.esaunggul.ac.id',
        notes: 'Mahasiswa sangat aktif. Berencana mengambil skripsi di semester 7 dengan topik Mobile AI.',
      ),
      AdvisedStudent(
        nim: '20240803067',
        name: 'Salsabila Hamka',
        major: 'Sistem Informasi',
        entryYear: 2024,
        currentSemester: 5,
        gpa: 3.82,
        ipsLatest: 3.90,
        passedCredits: 88,
        targetCredits: 144,
        krsStatusText: 'Menunggu ACC (24 SKS)',
        academicStatus: 'Aktif Berprestasi',
        hasWarning: false,
        lastConsultation: '14 Agu 2026',
        phone: '0813-9876-5432',
        email: 'salsabila.hamka@student.esaunggul.ac.id',
        notes: 'Mahasiswa sangat aktif. Berencana mengambil skripsi di semester 7 dengan topik Manajemen Proyek.',
      ),
      AdvisedStudent(
        nim: '20230801041',
        name: 'Dimas Wahyu Pratama',
        major: 'Teknik Informatika',
        entryYear: 2023,
        currentSemester: 7,
        gpa: 3.51,
        ipsLatest: 3.60,
        passedCredits: 126,
        targetCredits: 144,
        krsStatusText: 'Disetujui (12 SKS)',
        academicStatus: 'Aktif Skripsi',
        hasWarning: false,
        lastConsultation: '10 Agu 2026',
        phone: '0857-1122-3344',
        email: 'dimas.pratama@student.esaunggul.ac.id',
        notes: 'Sedang menyelesaikan penyusunan Bab 4 Skripsi. Menargetkan lulus 3.5 tahun.',
      ),
      AdvisedStudent(
        nim: '20240801089',
        name: 'Budi Santoso',
        major: 'Teknik Informatika',
        entryYear: 2024,
        currentSemester: 5,
        gpa: 3.42,
        ipsLatest: 3.35,
        passedCredits: 78,
        targetCredits: 144,
        krsStatusText: 'Menunggu ACC (20 SKS)',
        academicStatus: 'Aktif Normal',
        hasWarning: false,
        lastConsultation: '08 Agu 2026',
        phone: '0878-5566-7788',
        email: 'budi.santoso@student.esaunggul.ac.id',
        notes: 'Performa stabil. Disarankan memperbanyak portofolio proyek terapan.',
      ),
      AdvisedStudent(
        nim: '20250801018',
        name: 'Amanda Putri Lestari',
        major: 'Teknik Informatika',
        entryYear: 2025,
        currentSemester: 3,
        gpa: 2.85,
        ipsLatest: 2.70,
        passedCredits: 38,
        targetCredits: 144,
        krsStatusText: 'Perlu Revisi (22 SKS)',
        academicStatus: 'Perlu Perhatian',
        hasWarning: true,
        lastConsultation: '05 Agu 2026',
        phone: '0821-4433-2211',
        email: 'amanda.putri@student.esaunggul.ac.id',
        notes: 'IPK semester 2 mengalami penurunan. Disarankan fokus mengulang kalkulus dan algoritma.',
      ),
      AdvisedStudent(
        nim: '20220801012',
        name: 'Fikri Haikal',
        major: 'Teknik Informatika',
        entryYear: 2022,
        currentSemester: 9,
        gpa: 2.68,
        ipsLatest: 2.45,
        passedCredits: 110,
        targetCredits: 144,
        krsStatusText: 'Belum Mengajukan',
        academicStatus: 'Peringatan Masa Studi',
        hasWarning: true,
        lastConsultation: '22 Jul 2026',
        phone: '0819-3322-1100',
        email: 'fikri.haikal@student.esaunggul.ac.id',
        notes: 'Mendekati batas masa studi. Wajib segera menghadap DPA untuk percepatan proposal skripsi.',
      ),
      AdvisedStudent(
        nim: '20240801099',
        name: 'Zahra Aulia',
        major: 'Teknik Informatika',
        entryYear: 2024,
        currentSemester: 5,
        gpa: 3.65,
        ipsLatest: 3.70,
        passedCredits: 84,
        targetCredits: 144,
        krsStatusText: 'Disetujui (21 SKS)',
        academicStatus: 'Aktif Normal',
        hasWarning: false,
        lastConsultation: '11 Agu 2026',
        phone: '0812-8877-6655',
        email: 'zahra.aulia@student.esaunggul.ac.id',
        notes: 'Mengikuti program magang studi independen bersertifikat (MSIB).',
      ),
    ];
  }

  // ==========================================
  // BIMBINGAN TUGAS AKHIR / SKRIPSI
  // ==========================================

  static List<ThesisAdvisee> getThesisAdvisees(String nip) {
    // Hanya Dosen Pembimbing (DOS002) yang memiliki mahasiswa bimbingan skripsi / tugas akhir.
    // Dosen Akademik (DOS001) fokus pada pengajaran mata kuliah.
    if (nip != 'DOS002') {
      return const [];
    }

    return const [
      ThesisAdvisee(
        id: 'TA-01',
        studentNim: '20230801041',
        studentName: 'Dimas Wahyu Pratama',
        title:
            'Penerapan Arsitektur Microservices pada Sistem Informasi Akademik Terdistribusi',
        stage: 'Bab 4 - Pengujian & Analisis Sistem',
        progress: 0.80,
        lastLogbookDate: '16 Agu 2026',
        totalConsultations: 8,
        status: 'Revisi Bab 4 Diajukan',
        nextTarget: 'Verifikasi Before-After Bab 4 & Load Testing k6',
        revisions: [
          ThesisRevisionDiff(
            id: 'REV-DIMAS-B4',
            chapter: 'Bab 4 - Pengujian Beban & Analisis Microservices',
            submissionDate: '16 Agu 2026, 14:30 WIB',
            revisionRound: 2,
            studentSummary:
                'Telah menambahkan skenario load testing menggunakan k6 (100 - 1.200 Virtual Users), '
                'memperbaiki grafik perbandingan latency P99 antara monolitik vs microservices, '
                'serta menambahkan diagram distributed tracing OpenTelemetry Jaeger sesuai arahan bimbingan 14 Agustus.',
            lecturerFeedbackBefore:
                'Pada draf sebelumnya, Bab 4 masih menggunakan data dummy pengujian lokal dan belum ada simulasi '
                'beban konkurensi nyata. Tolong sertakan metrik throughput (Req/sec), latency P95/P99, '
                'serta penanganan service failure saat salah satu node microservice down.',
            highlightedChanges: [
              '[+] Skenario load testing k6 hingga 1.200 Virtual Users (VUs)',
              '[+] Analisis komparasi P99 latency: Monolitik (412 ms) vs Microservices (68 ms)',
              '[+] Implementasi Circuit Breaker (Resilience4j) dengan threshold error 50%',
              '[+] Diagram Distributed Tracing OpenTelemetry & Jaeger Span ID',
            ],
            status: 'Menunggu Review',
            beforeContent: '''BAB 4. HASIL DAN PEMBAHASAN

4.1 Pengujian Fungsionalitas Sistem (Draf Lama)
Pengujian fungsionalitas dilakukan pada lingkungan laptop pengembang (Intel Core i5, RAM 8GB) secara lokal (localhost:8080). Pengujian dilakukan manual menggunakan Postman collection dengan 10 request berurutan. Seluruh endpoint REST API merespon dengan status code 200 OK.

4.2 Pengujian Kinerja (Draf Lama - Belum Concurrency)
Pengujian kinerja dilakukan dengan mengirimkan 20 HTTP GET request berturut-turut pada endpoint /api/v1/krs/draft:
- Waktu respon rata-rata: 180 ms
- Persentase sukses: 100% (20 dari 20 request)
[CATATAN MAHASISWA PADA DRAF LAMA]:
"Maaf Pak, pengujian konkurensi banyak user belum sempat dijalankan karena konfigurasi server benchmark k6 dan Docker Swarm belum siap. Pengujian distributed tracing juga belum terpasang."

4.3 Analisis Perbandingan dengan Sistem Lama (Kualitatif Saja)
Berdasarkan impresi pengembang, sistem microservices terasa lebih cepat karena proses autentikasi dan query KRS dipisahkan ke container berbeda. Belum ada grafik beban nyata yang menunjukkan perbedaan performa antara sistem lama dan sistem baru.''',
            afterContent: '''BAB 4. HASIL DAN PEMBAHASAN

4.1 Pengujian Fungsionalitas & Distributed Tracing (Draf Baru)
Pengujian end-to-end dilakukan pada cluster Kubernetes lokal (k3s, 3 worker nodes, 1 master node). Seluruh alur request terdistribusi dimonitor menggunakan OpenTelemetry Java Agent dan Jaeger UI. Setiap transaksi pengisian KRS menghasilkan Trace ID global dengan 4 trace span terhubung:
1. API Gateway Kong (Routing & Rate Limiting, span 3ms)
2. Auth Service (JWT Verification & RBAC, span 11ms)
3. Academic Core Service (Validasi Kuota SKS & Prasyarat, span 28ms)
4. Database Postgres Replica (Read-Write Transaction, span 18ms)

4.2 Pengujian Beban & Concurrency (Load Testing k6)
Pengujian stres beban dilakukan menggunakan k6 framework dengan arsitektur 3 fase:
1. Fase Ramp-up: 0 - 300 Virtual Users (VUs) dalam 2 menit.
2. Fase Peak Load: 1.200 VUs bertahan selama 5 menit berturut-turut.
3. Fase Recovery: 1.200 - 0 VUs dalam 1 menit.

Hasil Metrik Kuantitatif Terukur:
- Total Request Terlayani: 428.190 requests
- Peak Throughput: 1.240 requests/second (RPS)
- Latency P50 (Median): 24.3 ms
- Latency P95: 51.8 ms
- Latency P99: 68.2 ms (Memenuhi target SLA kampus < 150 ms)
- Error Rate: 0.04% (Hanya 172 timeout saat transisi spike ke peak)

4.3 Analisis Komparasi Kuantitatif: Monolitik vs Microservices
Pengujian paralel dijalankan dengan beban identik 1.200 VUs:
- SIAKAD Monolitik Lama: Latency rata-rata 412 ms, error rate 8.7%, penggunaan memori heap melonjak hingga 94% memicu GC pause.
- Arsitektur Microservices Baru: Latency rata-rata 68 ms, error rate 0.04%, CPU utilitas rata-rata 61% per worker node dengan auto-scaling HPA.

4.4 Ketahanan Terhadap Kegagalan (Resilience & Circuit Breaker)
Menggunakan simulasi Chaos Engineering (Chaos Mesh) dengan mematikan pod Basis Data Relasional selama 30 detik:
- Resilience4j Circuit Breaker berpindah ke OPEN status dalam 120 ms.
- Request mahasiswa dialihkan ke cache Redis lokal secara transparan.
- Sistem tidak mengalami cascading failure pada modul perkuliahan lainnya.''',
          ),
        ],
      ),
      ThesisAdvisee(
        id: 'TA-02',
        studentNim: '20220801019',
        studentName: 'Rian Hidayat',
        title:
            'Deteksi Kerentanan Aplikasi Web Menggunakan Pendekatan Static Application Security Testing (SAST)',
        stage: 'Bab 3 - Metodologi Penelitian & Perancangan',
        progress: 0.55,
        lastLogbookDate: '15 Agu 2026',
        totalConsultations: 5,
        status: 'Revisi Bab 3 Diajukan',
        nextTarget: 'Evaluasi Alur AST Parser & Rule Taint Analysis',
        revisions: [
          ThesisRevisionDiff(
            id: 'REV-RIAN-B3',
            chapter: 'Bab 3 - Metodologi Penelitian & AST Rule Engine',
            submissionDate: '15 Agu 2026, 11:20 WIB',
            revisionRound: 1,
            studentSummary:
                'Telah menambahkan diagram alur pipeline AST Lexer & Parser, mendefinisikan 12 rule taint analysis '
                'untuk OWASP Top 10 (SQL Injection & XSS), serta memasukkan rumus Precision, Recall, dan F1-Score.',
            lecturerFeedbackBefore:
                'Bab 3 sebelumnya masih terlalu umum. Belum ada bagan arsitektur scanner yang membedakan '
                'antara sanitized user input vs raw user input. Rumus evaluasi True Positive dan False Discovery Rate '
                'wajib dicantumkan.',
            highlightedChanges: [
              '[+] Diagram Alur Pipeline Abstract Syntax Tree (AST) & Lexical Scanner',
              '[+] Tabel 12 Rule Engine SAST khusus PHP & Dart Source Code',
              '[+] Formula Kuantitatif Recall, Precision, dan F1-Score Metrik Evaluasi',
            ],
            status: 'Menunggu Review',
            beforeContent: '''BAB 3. METODOLOGI PENELITIAN (Draf Lama)

3.1 Metode Pengumpulan Data
Data kode sumber web dikumpulkan dari repositori open-source GitHub dengan lisensi MIT. Terdapat beberapa berkas PHP yang memiliki celah keamanan.

3.2 Perancangan Alat Penguji
Alat penguji dibuat menggunakan bahasa pemrograman Python. Kode program akan dibaca baris per baris menggunakan ekspresi reguler (Regex) untuk mencari kata kunci berbahaya seperti `mysql_query` atau `SELECT * FROM`.

3.3 Evaluasi Sistem
Hasil scanning akan dicatat dan dibandingkan apakah celah keamanan berhasil terdeteksi atau tidak secara visual.''',
            afterContent: '''BAB 3. METODOLOGI PENELITIAN (Draf Baru)

3.1 Alur Deteksi Statis (SAST Engine Pipeline)
Proses deteksi keamanan source code dibagi menjadi 4 tahapan sistematis:
1. Lexical Analysis & Tokenizing: Memecah kode sumber menjadi token semantik.
2. AST Construction: Membangun pohon sintaks abstrak (Abstract Syntax Tree) lengkap dengan hierarki relasi antar fungsi.
3. Control Flow Graph (CFG) & Taint Analysis: Melacak aliran data dari Source (titik masukan pengguna seperti \$_GET, \$_POST) menuju Sink (titik eksekusi sensitif seperti query database atau renderer HTML).
4. Sanitizer Checker: Memeriksa apakah terdapat fungsi sanitasi/encoding (misal: htmlspecialchars, prepared statements) sebelum data mencapai Sink.

3.2 Matriks 12 Rule Set OWASP Top 10
Didefinisikan 12 aturan spesifik, antara lain:
- RULE-SEC-01: Direct Concatenation in SQL Query without parameterization.
- RULE-SEC-02: Unescaped Echo/Print in DOM Context (Reflected XSS).
- RULE-SEC-03: Insecure Deserialization in Object Streams.

3.3 Metrik Evaluasi Kuantitatif
Evaluasi scanner diukur menggunakan Confusion Matrix standar NIST:
- Precision = TP / (TP + FP)
- Recall = TP / (TP + FN)
- F1-Score = 2 * (Precision * Recall) / (Precision + Recall)
- False Discovery Rate (FDR) = FP / (TP + FP)''',
          ),
        ],
      ),
      ThesisAdvisee(
        id: 'TA-03',
        studentNim: '20220801033',
        studentName: 'Nadia Safitri',
        title:
            'Klasifikasi Sentimen Ulasan Mahasiswa pada SIAKAD Menggunakan Algoritma IndoBERT',
        stage: 'Bab 5 - Kesimpulan & Rekomendasi (Pra-Sidang)',
        progress: 0.95,
        lastLogbookDate: '15 Agu 2026',
        totalConsultations: 11,
        status: 'Revisi Bab 5 Disetujui (ACC)',
        nextTarget: 'Pendaftaran Sidang Skripsi & Pengesahan Dosen Pembimbing',
        revisions: [
          ThesisRevisionDiff(
            id: 'REV-NADIA-B5',
            chapter: 'Bab 5 - Kesimpulan & Rekomendasi Terapan',
            submissionDate: '14 Agu 2026, 09:00 WIB',
            revisionRound: 3,
            studentSummary:
                'Telah menambahkan rekomendasi integrasi arsitektur IndoBERT ke sistem tiket keluhan mahasiswa kampus '
                'dan melampirkan lembar pengujian F1-Score 94.2%.',
            lecturerFeedbackBefore:
                'Saran dan implikasi praktis perlu lebih tajam agar hasil riset bisa langsung dipakai oleh biro IT kampus.',
            highlightedChanges: [
              '[+] Blueprint integrasi model NLP IndoBERT ke API Biro Akademik',
              '[+] Analisis mitigasi bias data bahasa gaul / slang mahasiswa',
            ],
            status: 'Disetujui (ACC)',
            lecturerDecisionNotes:
                'Revisi Bab 5 sangat baik dan rekomendasi implementasinya konkret. Naskah skripsi lengkap di-ACC untuk pendaftaran sidang sarjana.',
            beforeContent: '''BAB 5. KESIMPULAN DAN SARAN (Draf Lama)

5.1 Kesimpulan
Model IndoBERT dapat digunakan untuk mengklasifikasikan ulasan mahasiswa dengan akurasi yang cukup tinggi.

5.2 Saran
Sebaiknya kampus memperbanyak server GPU agar model dapat dilatih lebih cepat.''',
            afterContent: '''BAB 5. KESIMPULAN DAN SARAN (Draf Baru)

5.1 Kesimpulan
1. Fine-tuning model IndoBERT-base pada dataset 5.400 ulasan kepuasan mahasiswa menghasilkan akurasi 94.2%, Precision 93.8%, dan F1-Score 94.0%, mengungguli baseline SVM (78.4%) dan LSTM (84.1%).
2. Pemanfaatan tokenizer bahasa Indonesia terbukti efektif menangani singkatan akademik (seperti 'dospem', 'krs', 'bap') dengan OOV (Out of Vocabulary) rate hanya 1.8%.

5.2 Implikasi Praktis & Rekomendasi
1. Integrasi API Gateway: Layanan klasifikasi dapat dipasang sebagai webhook asynchronous pada Portal Pengaduan SIAKAD untuk auto-tagging prioritas keluhan fasilitas vs akademik.
2. Pengembangan Lanjutan: Disarankan eksplorasi model LoRA (Low-Rank Adaptation) untuk menghemat kebutuhan komputasi GPU hingga 65% saat re-training semesteran.''',
          ),
        ],
      ),
      ThesisAdvisee(
        id: 'TA-04',
        studentNim: '20220801077',
        studentName: 'Taufiqurrahman',
        title:
            'Implementasi Algoritma YOLOv8 untuk Pengawasan Kehadiran Mahasiswa Berbasis Citra',
        stage: 'Bab 2 - Landasan Teori & Kajian Pustaka',
        progress: 0.35,
        lastLogbookDate: '10 Agu 2026',
        totalConsultations: 4,
        status: 'Perlu Revisi Ulang Bab 2',
        nextTarget: 'Perbaikan Sitasi Jurnal Internasional Scopus',
        revisions: [
          ThesisRevisionDiff(
            id: 'REV-TAUFIQ-B2',
            chapter: 'Bab 2 - Kajian Pustaka & Komparasi YOLO',
            submissionDate: '10 Agu 2026, 16:00 WIB',
            revisionRound: 2,
            studentSummary:
                'Menambahkan tabel perbandingan mAP dan inference latency arsitektur YOLOv5 vs YOLOv8.',
            lecturerFeedbackBefore:
                'Kajian pustaka masih didominasi blog dan artikel non-peer-reviewed. Wajib ganti dengan minimal 5 jurnal internasional IEEE/Scopus 5 tahun terakhir.',
            highlightedChanges: [
              '[+] Tabel perbandingan arsitektur anchor-free YOLOv8',
              '[!] Masih perlu penyelarasan format sitasi standar IEEE',
            ],
            status: 'Perlu Revisi Ulang',
            lecturerDecisionNotes:
                'Draf sudah memuat tabel YOLOv8, namun sitasi referensi no 4 dan 6 masih dari Medium/blog bukan jurnal bereputasi. Mohon ganti dengan paper IEEE Access atau CVPR.',
            beforeContent: '''BAB 2. LANDASAN TEORI (Draf Lama)

2.1 Deteksi Objek
Deteksi objek adalah cabang ilmu komputer vision. Penulis mengambil referensi dari postingan website Medium tentang cara kerja bounding box.

2.2 YOLO
YOLO (You Only Look Once) adalah metode deteksi cepat. Versi yang banyak dipakai adalah YOLOv5.''',
            afterContent: '''BAB 2. LANDASAN TEORI (Draf Revisi)

2.1 Evolusi Deteksi Wajah dalam Ruang Kelas
Deteksi wajah jamak (multi-face recognition) di dalam ruang kuliah menghadapi tantangan variasi pencahayaan dan oklusi parsial (sudut pandang kamera CCTV miring).

2.2 Arsitektur Anchor-Free YOLOv8
Berbeda dengan generasi sebelumnya (YOLOv5/v7) yang mengandalkan anchor boxes pradesain, YOLOv8 mengadopsi anchor-free detection head dengan Task-Aligned Assigner yang secara signifikan mengurangi kompleksitas regresi bounding box (Jocher et al., 2023).''',
          ),
        ],
      ),
      ThesisAdvisee(
        id: 'TA-05',
        studentNim: '20220801090',
        studentName: 'Farhan Maulana',
        title:
            'Pengembangan Chatbot Konsultasi Akademik Berbasis Large Language Model Terlokalisasi',
        stage: 'Bab 4 - Implementasi & Evaluasi Model',
        progress: 0.70,
        lastLogbookDate: '12 Agu 2026',
        totalConsultations: 7,
        status: 'Aktif Bimbingan',
        nextTarget: 'Uji Akurasi Respon Menggunakan Metrik ROUGE dan BLEU',
        revisions: [],
      ),
    ];
  }
}
