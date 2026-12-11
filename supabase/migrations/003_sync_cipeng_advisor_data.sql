-- Migrasi 003: Penyelarasan data Dosen Pembimbing (DOS002) dengan cipeng_work
-- serta penambahan kolom detail KRS, kontak mahasiswa wali, dan tabel Before-After revisi skripsi
-- pada database Supabase milik sendiri (campus-app).

-- 1. Tambah kolom profil/KRS pada pa_advisees
alter table public.pa_advisees
  add column if not exists major text not null default 'Teknik Informatika',
  add column if not exists entry_year integer,
  add column if not exists max_credits integer not null default 24,
  add column if not exists krs_submission_date text,
  add column if not exists proposed_courses_json jsonb not null default '[]'::jsonb,
  add column if not exists last_consultation text,
  add column if not exists phone text,
  add column if not exists email text;

-- 2. Tambah kolom total konsultasi & target pada thesis_advisees
alter table public.thesis_advisees
  add column if not exists total_consultations integer not null default 0,
  add column if not exists next_target text;

-- 3. Tabel Before & After Revisi Skripsi
create table if not exists public.thesis_revisions (
  id text primary key,
  student_nim text not null references public.thesis_advisees(nim) on delete cascade,
  chapter text not null,
  submission_date text not null,
  revision_round integer not null default 1,
  student_summary text not null,
  lecturer_feedback_before text not null,
  before_content text not null,
  after_content text not null,
  highlighted_changes text[] not null default '{}',
  status text not null default 'Menunggu Review',
  lecturer_decision_notes text,
  updated_at timestamptz not null default now()
);

create index if not exists idx_thesis_revisions_nim on public.thesis_revisions(student_nim);
alter table public.thesis_revisions enable row level security;

drop policy if exists "allow_read_thesis_revisions" on public.thesis_revisions;
create policy "allow_read_thesis_revisions" on public.thesis_revisions
  for select to anon, authenticated using (true);

drop policy if exists "allow_update_thesis_revisions" on public.thesis_revisions;
create policy "allow_update_thesis_revisions" on public.thesis_revisions
  for update to anon, authenticated using (true) with check (true);

-- 4. Selaraskan Profil DOS002 dengan cipeng_work (Prof. Dr. Sri Wahyuni, M.Kom., Ph.D.)
update public.advisor_profiles
set
  nidn = '0328097502',
  name = 'Prof. Dr. Sri Wahyuni, M.Kom., Ph.D.',
  department = 'Teknik Informatika & Sistem Informasi',
  academic_rank = 'Guru Besar / Lektor Kepala',
  status = 'Aktif Mengajar & Membimbing',
  homebase = 'Ruang DPA & Kaprodi TI Lt. 3 (R.310)',
  attendance_rate = 0.958
where code = 'DOS002';

-- 5. Selaraskan Mata Kuliah DOS002 (TIF302, TIF408, TIF501)
delete from public.advisor_courses where advisor_code = 'DOS002';
insert into public.advisor_courses (advisor_code, code, title, class_code, credits, student_count, schedule_text, room, method, completed_meetings, total_meetings, grade_submitted) values
  ('DOS002', 'TIF302', 'Basis Data Lanjut', 'KJ001', 3, 38, 'Senin · 08:00 - 10:30 WIB', 'Lab Basis Data (R.604)', 'Tatap Muka', 6, 14, true),
  ('DOS002', 'TIF408', 'Algoritma & Pemrograman Lanjut', 'CR002', 3, 42, 'Selasa · 10:45 - 13:15 WIB', 'Lab Komputer 3 (R.603)', 'Tatap Muka', 6, 14, true),
  ('DOS002', 'TIF501', 'Metodologi Penelitian & Seminar Proposal', 'KJ003', 3, 36, 'Kamis · 13:30 - 16:00 WIB', 'Ruang Teori 401', 'Hybrid', 6, 14, false);

-- 6. Selaraskan Mahasiswa PA DOS002 (termasuk Fikri Haikal Smt 9 & Amanda Putri Lestari 22/20 SKS)
insert into public.pa_advisees (
  nim, advisor_code, name, major, entry_year, semester, gpa, latest_ips, taken_credits, max_credits,
  passed_credits, study_status, interest_cluster, cluster_match_score, attendance_rate, retake_count,
  krs_status, krs_submission_date, last_consultation, phone, email, note
) values
  (
    '20220801012', 'DOS002', 'Fikri Haikal', 'Teknik Informatika', 2022, 9, 2.68, 2.45, 12, 18, 110,
    'Peringatan Masa Studi · Semester 9', 'Jaringan & Keamanan Siber', 0.83, 0.69, 3,
    'pending', 'Belum Mengajukan KRS Final', '22 Jul 2026', '0819-3322-1100', 'fikri.haikal@student.esaunggul.ac.id',
    'Mendekati batas masa studi. Wajib segera menghadap DPA untuk percepatan proposal skripsi.'
  ),
  (
    '20250801018', 'DOS002', 'Amanda Putri Lestari', 'Teknik Informatika', 2025, 3, 2.85, 2.70, 22, 20, 38,
    'Perlu Perhatian · Revisi KRS', 'Rekayasa Perangkat Lunak', 0.79, 0.78, 2,
    'revision', '13 Agu 2026, 16:45 WIB', '05 Agu 2026', '0821-4433-2211', 'amanda.putri@student.esaunggul.ac.id',
    'SKS diajukan (22 SKS) melebihi jatah IPK (maksimal 20 SKS). Kurangi 1 mata kuliah pilihan.'
  ),
  (
    '20240803067', 'DOS002', 'Salsabila Hamka', 'Sistem Informasi', 2024, 5, 3.82, 3.90, 24, 24, 88,
    'Aktif Berprestasi', 'Sistem Informasi Enterprise', 0.95, 0.97, 0,
    'pending', '15 Agu 2026, 11:15 WIB', '14 Agu 2026', '0813-9876-5432', 'salsabila.hamka@student.esaunggul.ac.id',
    'Mengambil batas maksimal 24 SKS, IPK memenuhi syarat.'
  ),
  (
    '20230801041', 'DOS002', 'Dimas Wahyu Pratama', 'Teknik Informatika', 2023, 7, 3.51, 3.60, 12, 24, 126,
    'Aktif Skripsi', 'Rekayasa Perangkat Lunak', 0.92, 0.94, 0,
    'approved', '14 Agu 2026, 14:20 WIB', '10 Agu 2026', '0857-1122-3344', 'dimas.pratama@student.esaunggul.ac.id',
    'Disetujui. Fokus pada penyelesaian bab 4 skripsi.'
  ),
  (
    '20240801089', 'DOS002', 'Budi Santoso', 'Teknik Informatika', 2024, 5, 3.42, 3.35, 20, 24, 78,
    'Aktif Normal', 'Kecerdasan Buatan & Data Science', 0.85, 0.89, 0,
    'pending', '16 Agu 2026, 08:10 WIB', '08 Agu 2026', '0878-5566-7788', 'budi.santoso@student.esaunggul.ac.id',
    'Pilihan mata kuliah sesuai kurikulum.'
  ),
  (
    '20240801099', 'DOS002', 'Zahra Aulia', 'Teknik Informatika', 2024, 5, 3.65, 3.70, 21, 24, 84,
    'Aktif · Program MSIB', 'Kecerdasan Buatan & Data Science', 0.90, 0.93, 0,
    'approved', '11 Agu 2026, 10:00 WIB', '11 Agu 2026', '0812-8877-6655', 'zahra.aulia@student.esaunggul.ac.id',
    'Mengikuti program magang studi independen bersertifikat (MSIB).'
  )
on conflict (nim) do update set
  advisor_code = excluded.advisor_code,
  name = excluded.name,
  major = excluded.major,
  entry_year = excluded.entry_year,
  semester = excluded.semester,
  gpa = excluded.gpa,
  latest_ips = excluded.latest_ips,
  taken_credits = excluded.taken_credits,
  max_credits = excluded.max_credits,
  passed_credits = excluded.passed_credits,
  study_status = excluded.study_status,
  interest_cluster = excluded.interest_cluster,
  krs_status = excluded.krs_status,
  krs_submission_date = excluded.krs_submission_date,
  last_consultation = excluded.last_consultation,
  phone = excluded.phone,
  email = excluded.email,
  note = excluded.note;

insert into public.pa_ips_drop_alerts (
  student_nim, from_semester, to_semester, previous_ips, current_ips,
  severity, summary, causes, student_issues, recommendation
) values
  (
    '20220801012', 8, 9, 2.92, 2.45, 'Kritis',
    'IPS turun 0.47 poin pada Semester 9 (dari 2.92 menjadi 2.45) dengan sisa 34 SKS belum lulus.',
    array[
      'Belum mengajukan KRS final dan tertunda pada 3 mata kuliah wajib mengulang.',
      'Kehadiran perkuliahan turun menjadi 69% akibat kendala kerja dan manajemen waktu.',
      'Proposal skripsi belum disahkan sehingga progres tugas akhir tertahan.'
    ],
    array[
      'Mendekati batas masa studi dengan 110/144 SKS lulus.',
      'Jeda konsultasi DPA sejak 22 Jul 2026.'
    ],
    'Panggil mahasiswa untuk perwalian khusus minggu ini, susun peta percepatan 34 SKS tersisa, dan tetapkan target seminar proposal bulan ini.'
  ),
  (
    '20250801018', 2, 3, 3.05, 2.70, 'Waspada',
    'IPS turun 0.35 poin pada Semester 3 (3.05 -> 2.70) dan KRS melebihi batas SKS maksimal (22/20 SKS).',
    array[
      'Kesulitan pada mata kuliah dasar Kalkulus dan Algoritma.',
      'Mengambil beban 22 SKS melebihi jatah IPK maksimal 20 SKS.'
    ],
    array['Perlu pengurangan 1 mata kuliah pilihan sebelum ACC KRS.'],
    'Minta revisi KRS agar maksimal 20 SKS dan fokus pada perbaikan Kalkulus & Struktur Data.'
  )
on conflict (student_nim) do update set
  previous_ips = excluded.previous_ips,
  current_ips = excluded.current_ips,
  severity = excluded.severity,
  summary = excluded.summary,
  causes = excluded.causes,
  student_issues = excluded.student_issues,
  recommendation = excluded.recommendation;

-- 7. Selaraskan Mahasiswa Bimbingan TA DOS002 + Revisi Before-After
insert into public.thesis_advisees (
  nim, advisor_code, name, title, role_in_thesis, stage, progress, last_guidance_date, pending_action, total_consultations, next_target
) values
  ('20230801041', 'DOS002', 'Dimas Wahyu Pratama', 'Penerapan Arsitektur Microservices pada Sistem Informasi Akademik Terdistribusi', 'Pembimbing 1', 'finalDraft', 0.80, '16 Agu 2026', 'Revisi Bab 4 Diajukan', 8, 'Verifikasi Before-After Bab 4 & Load Testing k6'),
  ('20220801019', 'DOS002', 'Rian Hidayat', 'Deteksi Kerentanan Aplikasi Web Menggunakan Pendekatan Static Application Security Testing (SAST)', 'Pembimbing 1', 'research', 0.55, '15 Agu 2026', 'Revisi Bab 3 Diajukan', 5, 'Evaluasi Alur AST Parser & Rule Taint Analysis'),
  ('20220801033', 'DOS002', 'Nadia Safitri', 'Klasifikasi Sentimen Ulasan Mahasiswa pada SIAKAD Menggunakan Algoritma IndoBERT', 'Pembimbing 1', 'readyDefense', 0.95, '15 Agu 2026', 'ACC Pendaftaran Sidang', 11, 'Pendaftaran Sidang Skripsi & Pengesahan Dosen Pembimbing'),
  ('20220801077', 'DOS002', 'Taufiqurrahman', 'Implementasi Algoritma YOLOv8 untuk Pengawasan Kehadiran Mahasiswa Berbasis Citra', 'Pembimbing 2', 'chapter1To3', 0.35, '10 Agu 2026', 'Perlu Revisi Ulang Bab 2', 4, 'Perbaikan Sitasi Jurnal Internasional Scopus'),
  ('20220801090', 'DOS002', 'Farhan Maulana', 'Pengembangan Chatbot Konsultasi Akademik Berbasis Large Language Model Terlokalisasi', 'Pembimbing 1', 'finalDraft', 0.70, '12 Agu 2026', 'Review Evaluasi ROUGE & BLEU', 7, 'Uji Akurasi Respon Menggunakan Metrik ROUGE dan BLEU')
on conflict (nim) do update set
  name = excluded.name,
  title = excluded.title,
  stage = excluded.stage,
  progress = excluded.progress,
  last_guidance_date = excluded.last_guidance_date,
  pending_action = excluded.pending_action,
  total_consultations = excluded.total_consultations,
  next_target = excluded.next_target;

insert into public.thesis_revisions (
  id, student_nim, chapter, submission_date, revision_round, student_summary,
  lecturer_feedback_before, before_content, after_content, highlighted_changes, status, lecturer_decision_notes
) values
  (
    'REV-DIMAS-B4', '20230801041', 'Bab 4 - Pengujian Beban & Analisis Microservices', '16 Agu 2026, 14:30 WIB', 2,
    'Menambahkan skenario load testing k6 (100 - 1.200 VUs), perbandingan latency P99 monolitik vs microservices, serta distributed tracing OpenTelemetry Jaeger.',
    'Bab 4 sebelumnya masih pakai data dummy lokal tanpa simulasi konkurensi nyata.',
    'BAB 4 (Draf Lama): Pengujian lokal Postman 20 request, rata-rata 180 ms, belum ada concurrency dan tracing.',
    'BAB 4 (Draf Baru): Cluster Kubernetes k3s + k6 1.200 VUs (428.190 req, P99 68.2 ms vs monolitik 412 ms, error 0.04%) + Resilience4j Circuit Breaker.',
    array['[+] Load testing k6 hingga 1.200 VUs', '[+] P99 latency 68 ms vs 412 ms', '[+] Circuit Breaker Resilience4j'],
    'Menunggu Review', null
  ),
  (
    'REV-RIAN-B3', '20220801019', 'Bab 3 - Metodologi Penelitian & AST Rule Engine', '15 Agu 2026, 11:20 WIB', 1,
    'Menambahkan diagram pipeline AST Lexer & Parser, 12 rule taint analysis OWASP Top 10, dan rumus Precision/Recall/F1-Score.',
    'Bab 3 sebelumnya masih terlalu umum, belum ada bagan AST scanner dan rumus evaluasi.',
    'BAB 3 (Draf Lama): Scanner Python memakai Regex baris per baris, evaluasi visual.',
    'BAB 3 (Draf Baru): Pipeline 4 tahap (Lexer -> AST -> CFG/Taint Analysis -> Sanitizer Checker) + 12 Rule OWASP + Confusion Matrix NIST.',
    array['[+] Pipeline AST & Taint Analysis', '[+] 12 Rule Engine OWASP', '[+] Metrik Precision, Recall, F1-Score'],
    'Menunggu Review', null
  ),
  (
    'REV-NADIA-B5', '20220801033', 'Bab 5 - Kesimpulan & Rekomendasi Terapan', '14 Agu 2026, 09:00 WIB', 3,
    'Menambahkan blueprint integrasi IndoBERT ke sistem tiket keluhan kampus dan F1-Score 94.2%.',
    'Saran dan implikasi praktis perlu lebih tajam untuk biro IT kampus.',
    'BAB 5 (Draf Lama): IndoBERT akurasi tinggi, sarankan tambah server GPU.',
    'BAB 5 (Draf Baru): IndoBERT-base 5.400 ulasan (akurasi 94.2%, F1 94.0%, OOV 1.8%), rekomendasi webhook asynchronous & LoRA efisiensi GPU 65%.',
    array['[+] Blueprint integrasi API Biro Akademik', '[+] Mitigasi bias bahasa gaul'],
    'Disetujui (ACC)', 'Naskah skripsi lengkap di-ACC untuk pendaftaran sidang sarjana.'
  )
on conflict (id) do update set
  status = excluded.status,
  after_content = excluded.after_content;
