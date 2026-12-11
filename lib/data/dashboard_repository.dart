// Jembatan antara halaman beranda mahasiswa dan sumber datanya.
// Menyediakan EmptyDashboardRepository (untuk pengujian kondisi kosong) dan
// DemoDashboardRepository (data dummy lengkap untuk 20240801001 & 20240801002).

import 'dashboard_models.dart';
import 'student_profile.dart';

/// Kontrak untuk mengambil data. UI tidak perlu mengetahui database apa yang dipakai.
abstract class DashboardRepository {
  Future<DashboardData> load(String nim);
}

/// Penyedia data kosong (tetap dipertahankan untuk skenario uji kondisi kosong).
class EmptyDashboardRepository implements DashboardRepository {
  const EmptyDashboardRepository();
  @override
  Future<DashboardData> load(String nim) async => const DashboardData();
}

/// Data dummy lengkap untuk akun demo mahasiswa (`20240801001` & `20240801002`)
/// agar seluruh fitur beranda, grafik akademik, jadwal, dan ChatBot AI dapat diuji.
class DemoDashboardRepository implements DashboardRepository {
  const DemoDashboardRepository({this.now});

  final DateTime Function()? now;

  @override
  Future<DashboardData> load(String nim) async {
    final base = (now ?? DateTime.now)().toLocal();
    final today = DateTime(base.year, base.month, base.day);
    if (nim == '20240801002') {
      return _nadia(today);
    }
    return _reifan(today, nim: nim);
  }

  DashboardData _reifan(DateTime today, {required String nim}) => DashboardData(
    student: StudentProfile(
      nim: nim,
      role: UserRole.student,
      name: 'Reifan Ardissa',
      faculty: 'Fakultas Ilmu Komputer',
      major: 'Teknik Informatika',
      status: 'Aktif',
      entryYear: 2024,
      semester: 5,
      advisor: 'Dr. Budi Santoso, M.Kom.',
      gpa: 3.73,
      latestGpa: 3.81,
      passedCredits: 86,
    ),
    progress: const StudyProgress(
      currentSemester: 5,
      maxSemesters: 14,
      passedCredits: 86,
      requiredCredits: 144,
      gpa: 3.73,
      aGrades: 24,
      gradedCourses: 30,
      predicate: 'Dengan Pujian',
      completedSemesters: 4,
      plannedSemesters: 8,
    ),
    outstandingBillCount: 0,
    classes: [
      ClassSchedule(
        code: 'IF3201',
        title: 'Pemrograman Berbasis Mobile',
        startsAt: today.add(const Duration(hours: 13)),
        endsAt: today.add(const Duration(hours: 15, minutes: 30)),
        room: 'Ruang R-304',
        lecturer: 'Dr. Budi Santoso, M.Kom.',
        meeting: 10,
        method: 'Tatap Muka',
      ),
      ClassSchedule(
        code: 'IF3105',
        title: 'Rekayasa Perangkat Lunak',
        startsAt: today.add(const Duration(hours: 9)),
        endsAt: today.add(const Duration(hours: 11, minutes: 30)),
        room: 'Ruang R-402',
        lecturer: 'Dr. Ir. Ratna Sari, S.T., M.T.',
        meeting: 11,
        method: 'Tatap Muka',
      ),
      ClassSchedule(
        code: 'IF3302',
        title: 'Manajemen Proyek TI',
        startsAt: today.add(const Duration(days: 1, hours: 10)),
        endsAt: today.add(const Duration(days: 1, hours: 12, minutes: 30)),
        room: 'Ruang R-305',
        lecturer: 'Dr. Ir. Ratna Sari, S.T., M.T.',
        meeting: 10,
        method: 'Hybrid',
      ),
    ],
    semesters: const [
      SemesterResult(
        semester: 1,
        gpa: 3.55,
        ips: 3.55,
        credits: 20,
        cumulativeCredits: 20,
      ),
      SemesterResult(
        semester: 2,
        gpa: 3.62,
        ips: 3.69,
        credits: 22,
        cumulativeCredits: 42,
      ),
      SemesterResult(
        semester: 3,
        gpa: 3.68,
        ips: 3.78,
        credits: 22,
        cumulativeCredits: 64,
      ),
      SemesterResult(
        semester: 4,
        gpa: 3.73,
        ips: 3.81,
        credits: 22,
        cumulativeCredits: 86,
      ),
    ],
    courseStatus: const {'Lulus': 30, 'Sedang Diambil': 7, 'Sisa Wajib': 12},
    gradeComposition: const {'A': 24, 'A-': 4, 'B+': 2},
    counseling: const [
      CounselingSession(
        day: 'Selasa',
        counselor: 'Maryana Widiastuti, S.Psi.',
        kind: 'Konseling Akademik',
        time: '10:00 - 12:00',
        method: 'Offline · R-Konseling 1',
        isOpen: true,
      ),
      CounselingSession(
        day: 'Kamis',
        counselor: 'Dra. Safitri M., M.Si.',
        kind: 'Konseling Karier & Studi',
        time: '13:30 - 15:30',
        method: 'Online · Google Meet',
        isOpen: true,
      ),
    ],
    announcements: [
      CampusNotice(
        title: 'Jadwal Pendaftaran Susulan UTS Semester Ganjil',
        publishedAt: today.subtract(const Duration(days: 1)),
        body:
            'Mahasiswa yang berhalangan hadir UTS dengan surat izin resmi yang disetujui BAP dapat mendaftar ujian susulan paling lambat Rabu pekan depan.',
      ),
      CampusNotice(
        title: 'Pembukaan Pendaftaran KKP & Magang Industri 2026',
        publishedAt: today.subtract(const Duration(days: 3)),
        body:
            'Mahasiswa semester 5 ke atas dapat mengajukan surat pengantar KKP melalui menu Program Akademik di SIAKAD.',
      ),
    ],
    news: [
      CampusNotice(
        title: 'Fasilkom Gelar Hackathon Kampus Berdampak 2026',
        publishedAt: today.subtract(const Duration(days: 2)),
        body:
            'Pendaftaran tim mahasiswa dibuka untuk kategori Aplikasi Mobile, AI Lokal, dan Keamanan Siber.',
      ),
      CampusNotice(
        title: 'Beasiswa Prestasi Akademik Semester Ganjil Dibuka',
        publishedAt: today.subtract(const Duration(days: 5)),
        body:
            'Mahasiswa aktif dengan IPK minimal 3.50 dapat melengkapi berkas pengajuan beasiswa pada portal kemahasiswaan.',
      ),
    ],
    guides: const [
      CampusGuide(
        title: 'Panduan Pengisian KRS & Perwalian PA',
        content:
            '1. Pastikan status registrasi semester aktif.\n'
            '2. Pilih mata kuliah sesuai paket semester dan prasyarat.\n'
            '3. Ajukan validasi kepada Dosen PA (Dr. Budi Santoso, M.Kom.) melalui SIAKAD.',
      ),
      CampusGuide(
        title: 'Prosedur Pengajuan Izin Online ke BAP',
        content:
            '1. Buka menu Izin Online di beranda SIAKAD.\n'
            '2. Lengkapi rentang tanggal, alasan, bukti pendukung (PDF/JPG/PNG), dan kode dosen pengampu.\n'
            '3. Tunggu pemeriksaan BAP lalu unduh hasil PDF keputusan resmi.',
      ),
    ],
  );

  DashboardData _nadia(DateTime today) => DashboardData(
    student: const StudentProfile(
      nim: '20240801002',
      role: UserRole.student,
      name: 'Nadia Putri Maharani',
      faculty: 'Fakultas Ilmu Komputer',
      major: 'Teknik Informatika',
      status: 'Aktif',
      entryYear: 2024,
      semester: 5,
      advisor: 'Dr. Budi Santoso, M.Kom.',
      gpa: 3.64,
      latestGpa: 3.70,
      passedCredits: 84,
    ),
    progress: const StudyProgress(
      currentSemester: 5,
      maxSemesters: 14,
      passedCredits: 84,
      requiredCredits: 144,
      gpa: 3.64,
      aGrades: 20,
      gradedCourses: 29,
      predicate: 'Sangat Memuaskan',
      completedSemesters: 4,
      plannedSemesters: 8,
    ),
    outstandingBillCount: 1,
    classes: [
      ClassSchedule(
        code: 'IF2104',
        title: 'Struktur Data & Algoritma',
        startsAt: today.add(const Duration(hours: 8)),
        endsAt: today.add(const Duration(hours: 10, minutes: 30)),
        room: 'Lab Komputer 2',
        lecturer: 'Dr. Budi Santoso, M.Kom.',
        meeting: 10,
        method: 'Tatap Muka',
      ),
      ClassSchedule(
        code: 'IF4101',
        title: 'Metodologi Penelitian Informatika',
        startsAt: today.add(const Duration(hours: 13, minutes: 30)),
        endsAt: today.add(const Duration(hours: 15, minutes: 10)),
        room: 'Ruang Seminar B',
        lecturer: 'Dr. Ir. Ratna Sari, S.T., M.T.',
        meeting: 10,
        method: 'Hybrid',
      ),
    ],
    semesters: const [
      SemesterResult(
        semester: 1,
        gpa: 3.48,
        ips: 3.48,
        credits: 20,
        cumulativeCredits: 20,
      ),
      SemesterResult(
        semester: 2,
        gpa: 3.55,
        ips: 3.61,
        credits: 22,
        cumulativeCredits: 42,
      ),
      SemesterResult(
        semester: 3,
        gpa: 3.60,
        ips: 3.68,
        credits: 20,
        cumulativeCredits: 62,
      ),
      SemesterResult(
        semester: 4,
        gpa: 3.64,
        ips: 3.70,
        credits: 22,
        cumulativeCredits: 84,
      ),
    ],
    courseStatus: const {'Lulus': 29, 'Sedang Diambil': 7, 'Sisa Wajib': 13},
    gradeComposition: const {'A': 20, 'A-': 5, 'B+': 3, 'B': 1},
    counseling: const [
      CounselingSession(
        day: 'Rabu',
        counselor: 'Levianti, S.Psi., M.Si.',
        kind: 'Konseling Mahasiswa',
        time: '09:00 - 11:30',
        method: 'Online · Zoom',
        isOpen: true,
      ),
    ],
    announcements: [
      CampusNotice(
        title: 'Batas Pembayaran Cicilan UKT Tahap 2',
        publishedAt: today.subtract(const Duration(days: 1)),
        body:
            'Mohon periksa menu Tagihan dan selesaikan pembayaran cicilan UKT sebelum jadwal UAS dimulai.',
      ),
      CampusNotice(
        title: 'Validasi KRS Mata Kuliah Pilihan Semester 5',
        publishedAt: today.subtract(const Duration(days: 2)),
        body:
            'Mahasiswa yang mengambil mata kuliah pilihan diimbau segera berkonsultasi dengan Dosen PA.',
      ),
    ],
    news: [
      CampusNotice(
        title: 'Workshop UI/UX & Flutter Fasilkom 2026',
        publishedAt: today.subtract(const Duration(days: 4)),
        body:
            'Himpunan Mahasiswa Informatika mengadakan pelatihan desain antarmuka ramah pengguna untuk mahasiswa aktif.',
      ),
    ],
    guides: const [
      CampusGuide(
        title: 'Panduan Pembayaran Tagihan UKT',
        content:
            '1. Buka menu Tagihan untuk melihat nomor virtual account.\n'
            '2. Lakukan pembayaran sebelum jatuh tempo.\n'
            '3. Simpan bukti transfer apabila diperlukan verifikasi keuangan.',
      ),
    ],
  );
}
