-- Migrasi 004: Fitur Pantauan Masa Studi (Smt 9-14) & Percepatan Kelulusan
-- Mendukung pelacakan mahasiswa melewati Semester 9 hingga 14 sampai status Lulus / Yudisium.

alter table public.pa_advisees
  add column if not exists max_semesters integer not null default 14,
  add column if not exists is_graduated boolean not null default false;

insert into public.pa_advisees (
  nim, advisor_code, name, major, entry_year, semester, gpa, latest_ips, taken_credits, max_credits,
  passed_credits, max_semesters, is_graduated, study_status, interest_cluster, cluster_match_score,
  attendance_rate, retake_count, krs_status, krs_submission_date, last_consultation, phone, email, note
) values
  (
    '20200801045', 'DOS002', 'Rendy Pratama Putra', 'Teknik Informatika', 2020, 13, 2.54, 2.20, 6, 16,
    138, 14, false, 'Kritis Batas DO · Semester 13/14', 'Rekayasa Perangkat Lunak', 0.80,
    0.65, 1, 'pending', '16 Agu 2026, 15:00 WIB', '18 Jul 2026', '0812-7700-9911',
    'rendy.pratama@student.esaunggul.ac.id',
    'Sisa 1 semester lagi sebelum batas studi (14 smt). Hanya tersisa Skripsi 6 SKS.'
  ),
  (
    '20210801028', 'DOS002', 'Gilang Saputra', 'Teknik Informatika', 2021, 11, 2.88, 2.80, 9, 18,
    132, 14, false, 'Waspada Masa Studi · Semester 11/14', 'Sistem Informasi Enterprise', 0.85,
    0.80, 1, 'approved', '12 Agu 2026, 13:10 WIB', '09 Agu 2026', '0856-8899-1122',
    'gilang.saputra@student.esaunggul.ac.id',
    'Sisa 12 SKS (Skripsi + 2 MK pilihan). Target lulus Semester 11/12.'
  )
on conflict (nim) do update set
  semester = excluded.semester,
  study_status = excluded.study_status,
  is_graduated = excluded.is_graduated,
  note = excluded.note;

insert into public.pa_ips_drop_alerts (
  student_nim, from_semester, to_semester, previous_ips, current_ips,
  severity, summary, causes, student_issues, recommendation
) values (
  '20200801045', 12, 13, 2.65, 2.20, 'Kritis',
  'Kritis Batas DO (Semester 13/14) dengan penurunan IPS 0.45 poin. Hanya tersisa 6 SKS Skripsi.',
  array[
    'Bekerja penuh waktu di luar kota sehingga bimbingan skripsi terputus 2 bulan.',
    'Revisi Bab 4 belum dikumpulkan sejak semester 12.'
  ],
  array['Berisiko Drop Out (DO) jika tidak lulus paling lambat Semester 14.'],
  'Koordinasi segera dengan Kaprodi & BAP, buat kontrak percepatan sidang online bulanan.'
) on conflict (student_nim) do update set
  summary = excluded.summary,
  recommendation = excluded.recommendation;
