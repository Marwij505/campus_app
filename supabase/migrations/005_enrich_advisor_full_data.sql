-- Migrasi 005: Lengkapi seluruh data fitur Role Dosen Pembimbing (DOS002)
-- termasuk mahasiswa Lulusan (Bagus Ramadhan), rincian MK KRS, revisi Before-After ke-4 & ke-5,
-- serta jadwal bimbingan lengkap.

insert into public.pa_advisees (
  nim, advisor_code, name, major, entry_year, semester, gpa, latest_ips, taken_credits, max_credits,
  passed_credits, max_semesters, is_graduated, study_status, interest_cluster, cluster_match_score,
  attendance_rate, retake_count, krs_status, krs_submission_date, last_consultation, phone, email, note
) values (
  '20210801003', 'DOS002', 'Bagus Ramadhan', 'Teknik Informatika', 2021, 9, 3.58, 3.85, 6, 24,
  144, 14, true, 'Lulus / Yudisium · Sangat Memuaskan', 'Rekayasa Perangkat Lunak', 0.93,
  0.96, 0, 'approved', 'Selesai Yudisium Agu 2026', '14 Agu 2026', '0813-2244-6688',
  'bagus.ramadhan@student.esaunggul.ac.id',
  'Berhasil lulus pada Semester 9 berkat percepatan bimbingan PA; otomatis keluar dari Pantauan Masa Studi.'
) on conflict (nim) do update set
  is_graduated = true,
  passed_credits = 144,
  study_status = excluded.study_status,
  note = excluded.note;

update public.pa_advisees
set proposed_courses_json = '[
  {"code":"TIF201","name":"Struktur Data & Algoritma","credits":4,"classSection":"KJ001","schedule":"Selasa, 08:00 - 11:20","room":"Lab Komputer 1"},
  {"code":"TIF204","name":"Pemrograman Berorientasi Objek","credits":3,"classSection":"CR002","schedule":"Rabu, 10:00 - 12:30","room":"Lab RPL"}
]'::jsonb
where nim = '20250801018';

update public.pa_advisees
set proposed_courses_json = '[
  {"code":"TIF305","name":"Pemrograman Mobile Berbasis Framework","credits":3,"classSection":"CR001","schedule":"Senin, 08:00 - 10:30","room":"Lab RPL"},
  {"code":"TIF401","name":"Kecerdasan Buatan & Machine Learning","credits":3,"classSection":"CR003","schedule":"Rabu, 09:00 - 11:30","room":"Lab Komputasi"},
  {"code":"TIF320","name":"Cloud Computing & DevOps","credits":3,"classSection":"CR001","schedule":"Rabu, 13:30 - 16:00","room":"Lab Server"},
  {"code":"TIF302","name":"Basis Data Lanjut","credits":3,"classSection":"KJ001","schedule":"Senin, 10:45 - 13:15","room":"Lab Basis Data"}
]'::jsonb
where nim = '20240803067';

update public.pa_advisees
set proposed_courses_json = '[
  {"code":"TIF699","name":"Tugas Akhir / Skripsi","credits":6,"classSection":"TA01","schedule":"Fleksibel Mandiri","room":"Bimbingan PA & Kaprodi"}
]'::jsonb
where nim = '20200801045';

insert into public.thesis_revisions (
  id, student_nim, chapter, submission_date, revision_round, student_summary,
  lecturer_feedback_before, before_content, after_content, highlighted_changes, status, lecturer_decision_notes
) values
  (
    'REV-TAUFIQ-B2', '20220801077', 'Bab 2 - Kajian Pustaka & Komparasi YOLO', '10 Agu 2026, 16:00 WIB', 2,
    'Menambahkan tabel perbandingan mAP dan inference latency YOLOv5 vs YOLOv8.',
    'Kajian pustaka masih didominasi blog non-peer-reviewed. Wajib ganti minimal 5 jurnal IEEE/Scopus.',
    'BAB 2 (Draf Lama): Referensi dari postingan Medium tentang bounding box dan YOLOv5.',
    'BAB 2 (Draf Revisi): YOLOv8 mengadopsi anchor-free detection head dengan Task-Aligned Assigner (Jocher et al., 2023).',
    array['[+] Tabel perbandingan anchor-free YOLOv8', '[!] Penyelarasan sitasi standar IEEE'],
    'Perlu Revisi Ulang', 'Referensi no 4 dan 6 masih dari Medium/blog. Mohon ganti dengan paper IEEE Access atau CVPR.'
  ),
  (
    'REV-FARHAN-B4', '20220801090', 'Bab 4 - Evaluasi ROUGE, BLEU & Latensi LLM Lokal', '16 Agu 2026, 10:15 WIB', 1,
    'Menambahkan benchmark 50 pertanyaan SIAKAD dengan skor ROUGE-L 0.84, BLEU-4 0.79, dan perbandingan latensi hybrid deterministic vs pure LLM.',
    'Bab 4 sebelumnya belum mencantumkan metrik kuantitatif evaluasi chatbot dan penanganan halusinasi data akademik.',
    'BAB 4 (Draf Lama): Chatbot diuji kualitatif dengan 5 pertanyaan; model kecil terkadang menukar nama mahasiswa.',
    'BAB 4 (Draf Baru): Pengujian 50 skenario SIAKAD dengan arsitektur hybrid mencapai akurasi faktual 100%, ROUGE-L 0.84, BLEU-4 0.79, dan respon < 50 ms untuk kueri data terstruktur.',
    array['[+] Benchmark 50 kueri SIAKAD (ROUGE-L 0.84, BLEU-4 0.79)', '[+] Arsitektur hybrid turunkan error data dari 18% ke 0%', '[+] Latensi turun dari 14.2 detik ke 0.4 detik'],
    'Menunggu Review', null
  )
on conflict (id) do update set
  status = excluded.status,
  after_content = excluded.after_content;

insert into public.thesis_schedules (advisor_code, student_name, nim, type, topic, date_label, time_label, location) values
  ('DOS002', 'Taufiqurrahman', '20220801077', 'Bimbingan TA', 'Perbaikan Sitasi Jurnal IEEE/Scopus Bab 2 YOLOv8', 'Kamis', '10:30 - 11:15', 'Ruang DPA Lt. 3 (R.310)'),
  ('DOS002', 'Farhan Maulana', '20220801090', 'Bimbingan TA', 'Evaluasi Akurasi Chatbot LLM Lokal (ROUGE & BLEU)', 'Jumat', '13:30 - 14:15', 'Online (Google Meet)')
on conflict do nothing;
