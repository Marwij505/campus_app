-- ============================================================================
-- seed.sql
-- Data awal (Dummy Seed) sesuai dengan data di LecturerDemoData & BapDemoData
-- ============================================================================

-- 1. Dosen (DOS001 & DOS002)
INSERT INTO public.lecturers (
  nip, nidn, name_with_title, faculty, department, functional_role,
  status, active_semester, email, room_office, role_type
) VALUES
  (
    'DOS001', '0312048001', 'Dr. Ir. Hendra Gunawan, S.Kom., M.T.',
    'Fakultas Ilmu Komputer', 'Teknik Informatika', 'Lektor Kepala',
    'Aktif Mengajar', 'Ganjil 2026/2027', 'hendra.gunawan@esaunggul.ac.id',
    'Ruang Dosen FASILKOM Lt. 2 (R.204)', 'academic'
  ),
  (
    'DOS002', '0328097502', 'Prof. Dr. Sri Wahyuni, M.Kom., Ph.D.',
    'Fakultas Ilmu Komputer', 'Teknik Informatika & Sistem Informasi', 'Guru Besar / Lektor Kepala',
    'Aktif Mengajar & Membimbing', 'Ganjil 2026/2027', 'sri.wahyuni@esaunggul.ac.id',
    'Ruang DPA & Kaprodi TI Lt. 3 (R.310)', 'both'
  )
ON CONFLICT (nip) DO NOTHING;

-- 2. Mahasiswa Wali & Bimbingan
INSERT INTO public.students (
  nim, name, major, entry_year, current_semester, gpa, ips_latest,
  passed_credits, target_credits, academic_status, advisor_nip, has_warning,
  last_consultation, phone, email, notes
) VALUES
  (
    '20240801001', 'Reifan Ardissa', 'Teknik Informatika', 2024, 5, 3.73, 3.85,
    86, 144, 'active', 'DOS002', FALSE, '12 Agu 2026', '0812-3456-7890',
    'reifan.ardissa@student.esaunggul.ac.id',
    'Mahasiswa sangat aktif. Berencana mengambil skripsi di semester 7 dengan topik Mobile AI.'
  ),
  (
    '20240803067', 'Salsabila Hamka', 'Sistem Informasi', 2024, 5, 3.82, 3.90,
    88, 144, 'active', 'DOS002', FALSE, '14 Agu 2026', '0813-9876-5432',
    'salsabila.hamka@student.esaunggul.ac.id',
    'Mahasiswa sangat aktif. Berencana mengambil skripsi di semester 7 dengan topik Manajemen Proyek.'
  ),
  (
    '20230801041', 'Dimas Wahyu Pratama', 'Teknik Informatika', 2023, 7, 3.51, 3.60,
    126, 144, 'active', 'DOS002', FALSE, '10 Agu 2026', '0857-1122-3344',
    'dimas.pratama@student.esaunggul.ac.id',
    'Sedang menyelesaikan penyusunan Bab 4 Skripsi. Menargetkan lulus 3.5 tahun.'
  ),
  (
    '20220801019', 'Rian Hidayat', 'Teknik Informatika', 2022, 9, 3.40, 3.45,
    136, 144, 'active', 'DOS002', FALSE, '10 Agu 2026', '0812-1111-2222',
    'rian.hidayat@student.esaunggul.ac.id',
    'Fokus penyusunan Bab 3 SAST Security Testing.'
  ),
  (
    '20220801033', 'Nadia Safitri', 'Teknik Informatika', 2022, 9, 3.88, 3.92,
    140, 144, 'active', 'DOS002', FALSE, '15 Agu 2026', '0813-3333-4444',
    'nadia.safitri@student.esaunggul.ac.id',
    'Siap mendaftar sidang skripsi IndoBERT.'
  ),
  (
    '20220801077', 'Taufiqurrahman', 'Teknik Informatika', 2022, 9, 3.12, 3.05,
    132, 144, 'active', 'DOS002', TRUE, '01 Agu 2026', '0815-5555-6666',
    'taufiqurrahman@student.esaunggul.ac.id',
    'Perlu perbaikan sitasi jurnal pada Bab 2.'
  ),
  (
    '20220801090', 'Farhan Maulana', 'Teknik Informatika', 2022, 9, 3.49, 3.55,
    138, 144, 'active', 'DOS002', FALSE, '12 Agu 2026', '0817-7777-8888',
    'farhan.maulana@student.esaunggul.ac.id',
    'Sedang uji akurasi chatbot LLM.'
  )
ON CONFLICT (nim) DO NOTHING;

-- 3. Bimbingan Skripsi & Revisi Before-After
INSERT INTO public.thesis_advisees (
  id, student_nim, advisor_nip, title, stage, progress,
  last_logbook_date, total_consultations, status, next_target
) VALUES
  (
    'TA-01', '20230801041', 'DOS002',
    'Penerapan Arsitektur Microservices pada Sistem Informasi Akademik Terdistribusi',
    'Bab 4 - Pengujian & Analisis Sistem', 0.80,
    '16 Agu 2026', 8, 'Revisi Bab 4 Diajukan',
    'Verifikasi Before-After Bab 4 & Load Testing k6'
  ),
  (
    'TA-02', '20220801019', 'DOS002',
    'Deteksi Kerentanan Aplikasi Web Menggunakan Pendekatan Static Application Security Testing (SAST)',
    'Bab 3 - Metodologi Penelitian & Perancangan', 0.55,
    '15 Agu 2026', 5, 'Revisi Bab 3 Diajukan',
    'Evaluasi Alur AST Parser & Rule Taint Analysis'
  ),
  (
    'TA-03', '20220801033', 'DOS002',
    'Klasifikasi Sentimen Ulasan Mahasiswa pada SIAKAD Menggunakan Algoritma IndoBERT',
    'Bab 5 - Kesimpulan & Rekomendasi (Pra-Sidang)', 0.95,
    '15 Agu 2026', 11, 'Revisi Bab 5 Disetujui (ACC)',
    'Pendaftaran Sidang Skripsi & Pengesahan Dosen Pembimbing'
  )
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.thesis_revision_diffs (
  id, thesis_id, chapter, submission_date, revision_round,
  student_summary, lecturer_feedback_before, before_content, after_content,
  highlighted_changes, status, lecturer_decision_notes
) VALUES
  (
    'REV-DIMAS-B4', 'TA-01',
    'Bab 4 - Pengujian Beban & Analisis Microservices',
    '16 Agu 2026, 14:30 WIB', 2,
    'Telah menambahkan skenario load testing menggunakan k6 (100 - 1.200 Virtual Users) dan memperbaiki grafik latency P99.',
    'Bab 4 masih menggunakan data dummy lokal. Tolong sertakan metrik throughput (Req/sec), latency P95/P99, serta Circuit Breaker.',
    'BAB 4. HASIL DAN PEMBAHASAN (Draf Lama)\nPengujian dilakukan lokal pada localhost:8080 dengan 20 HTTP GET request berurutan.',
    'BAB 4. HASIL DAN PEMBAHASAN (Draf Baru)\nPengujian stres beban menggunakan k6 (1.200 VUs): Peak Throughput 1.240 RPS, P99 Latency 68.2 ms, Error Rate 0.04%.',
    ARRAY['[+] Skenario load testing k6 hingga 1.200 Virtual Users', '[+] Analisis komparasi P99 latency: Monolitik vs Microservices'],
    'Menunggu Review', NULL
  ),
  (
    'REV-NADIA-B5', 'TA-03',
    'Bab 5 - Kesimpulan & Rekomendasi Terapan',
    '14 Agu 2026, 09:00 WIB', 3,
    'Menambahkan rekomendasi integrasi IndoBERT ke sistem tiket keluhan mahasiswa dan melampirkan F1-Score 94.2%.',
    'Saran dan implikasi praktis perlu lebih tajam agar hasil riset bisa langsung dipakai biro IT kampus.',
    'BAB 5. KESIMPULAN DAN SARAN (Draf Lama)\nModel IndoBERT dapat mengklasifikasikan ulasan dengan akurasi cukup tinggi.',
    'BAB 5. KESIMPULAN DAN SARAN (Draf Baru)\nFine-tuning IndoBERT-base menghasilkan akurasi 94.2% dan F1-Score 94.0% serta blueprint webhook SIAKAD.',
    ARRAY['[+] Blueprint integrasi model NLP IndoBERT ke API Biro Akademik'],
    'Disetujui (ACC)', 'Revisi Bab 5 sangat baik dan konkret. Naskah di-ACC untuk pendaftaran sidang.'
  )
ON CONFLICT (id) DO NOTHING;

-- 4. Master Mata Kuliah & Periode KRS BAP
INSERT INTO public.course_masters (code, name, credits, semester, program_study, prerequisite, type) VALUES
  ('TI101', 'Pengantar Ilmu Komputer', 3, 1, 'Teknik Informatika', NULL, 'Wajib'),
  ('TI201', 'Algoritma & Pemrograman', 4, 2, 'Teknik Informatika', 'TI101', 'Wajib'),
  ('TI301', 'Struktur Data', 4, 3, 'Teknik Informatika', 'TI201', 'Wajib'),
  ('SI101', 'Pengantar Sistem Informasi', 3, 1, 'Sistem Informasi', NULL, 'Wajib'),
  ('SI201', 'Basis Data', 4, 2, 'Sistem Informasi', 'SI101', 'Wajib')
ON CONFLICT (code) DO NOTHING;

INSERT INTO public.bap_krs_periods (semester, open_date, close_date, revision_open, revision_close, is_active) VALUES
  ('2026/2027 Ganjil', '01 Agu 2026', '20 Agu 2026', '21 Agu 2026', '28 Agu 2026', TRUE)
ON CONFLICT (semester) DO NOTHING;
