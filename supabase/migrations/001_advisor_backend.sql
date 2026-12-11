-- Skema & data awal Supabase khusus Role Dosen Pembimbing (PA + Pembimbing TA).
-- Jalankan berkas ini di Supabase SQL Editor untuk menyiapkan seluruh tabel,
-- indeks, kebijakan RLS, dan data awal akun DOS002 (Dr. Ir. Ratna Sari, S.T., M.T.).

create extension if not exists "pgcrypto";

-- 1. Profil Dosen Pembimbing
create table if not exists public.advisor_profiles (
  code text primary key,
  nidn text not null,
  name text not null,
  faculty text not null,
  department text not null,
  academic_rank text not null,
  status text not null default 'Aktif Mengajar',
  homebase text not null,
  lecturer_type text not null default 'academicAndThesis',
  thesis_capacity integer not null default 8,
  attendance_rate double precision not null default 0.94,
  created_at timestamptz not null default now()
);

-- 2. Mata Kuliah Diampu Dosen Pembimbing
create table if not exists public.advisor_courses (
  id uuid primary key default gen_random_uuid(),
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  code text not null,
  title text not null,
  class_code text not null,
  credits integer not null,
  student_count integer not null,
  schedule_text text not null,
  room text not null,
  method text not null default 'Tatap Muka',
  completed_meetings integer not null default 0,
  total_meetings integer not null default 14,
  grade_submitted boolean not null default false
);

-- 3. Jadwal Mengajar Dosen Pembimbing
create table if not exists public.advisor_schedules (
  id uuid primary key default gen_random_uuid(),
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  code text not null,
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  room text not null,
  lecturer text not null,
  meeting integer,
  method text
);

-- 4. Mahasiswa Bimbingan Akademik (PA) termasuk Mahasiswa Akhir (Semester 9) & Clustering Peminatan
create table if not exists public.pa_advisees (
  nim text primary key,
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  name text not null,
  semester integer not null,
  gpa double precision not null,
  latest_ips double precision,
  taken_credits integer not null,
  passed_credits integer not null default 0,
  required_credits integer not null default 144,
  study_status text not null default 'Aktif',
  interest_cluster text not null default 'Umum Informatika',
  cluster_match_score double precision,
  attendance_rate double precision,
  retake_count integer not null default 0,
  krs_status text not null default 'pending' check (krs_status in ('approved', 'pending', 'revision')),
  note text not null default '',
  updated_at timestamptz not null default now()
);

-- 5. Mata Kuliah dalam Cluster Peminatan Mahasiswa PA
create table if not exists public.pa_advisee_courses (
  id uuid primary key default gen_random_uuid(),
  student_nim text not null references public.pa_advisees(nim) on delete cascade,
  code text not null,
  title text not null,
  credits integer not null,
  grade text not null,
  is_cluster_core boolean not null default true,
  status text not null default 'Lulus'
);

-- 6. Riwayat Grafik IPK & IPS per Semester (S1 - S9+)
create table if not exists public.pa_semester_metrics (
  id uuid primary key default gen_random_uuid(),
  student_nim text not null references public.pa_advisees(nim) on delete cascade,
  semester integer not null,
  ips double precision not null,
  ipk double precision not null,
  credits integer not null,
  note text,
  unique (student_nim, semester)
);

-- 7. Notifikasi Penurunan IPS, Alasan, Permasalahan Mahasiswa, & Rekomendasi PA
create table if not exists public.pa_ips_drop_alerts (
  id uuid primary key default gen_random_uuid(),
  student_nim text not null unique references public.pa_advisees(nim) on delete cascade,
  from_semester integer not null,
  to_semester integer not null,
  previous_ips double precision not null,
  current_ips double precision not null,
  severity text not null check (severity in ('Kritis', 'Waspada')),
  summary text not null,
  causes text[] not null default '{}',
  student_issues text[] not null default '{}',
  recommendation text not null,
  created_at timestamptz not null default now()
);

-- 8. Mahasiswa Bimbingan Tugas Akhir (TA)
create table if not exists public.thesis_advisees (
  nim text primary key,
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  name text not null,
  title text not null,
  role_in_thesis text not null default 'Pembimbing 1',
  stage text not null default 'proposal' check (stage in ('proposal', 'chapter1To3', 'research', 'finalDraft', 'readyDefense')),
  progress double precision not null default 0.0,
  last_guidance_date text not null default 'Hari ini',
  pending_action text not null default '',
  updated_at timestamptz not null default now()
);

-- 9. Log Catatan Bimbingan TA
create table if not exists public.thesis_guidance_logs (
  id uuid primary key default gen_random_uuid(),
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  student_nim text not null references public.thesis_advisees(nim) on delete cascade,
  note text not null,
  created_at timestamptz not null default now()
);

-- 10. Jadwal Bimbingan, Seminar Proposal, & Sidang TA
create table if not exists public.thesis_schedules (
  id uuid primary key default gen_random_uuid(),
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  student_name text not null,
  nim text not null,
  type text not null,
  topic text not null,
  date_label text not null,
  time_label text not null,
  location text not null
);

-- 11. Pengumuman, Berita, & Panduan/Rubrik Khusus Dosen Pembimbing
create table if not exists public.advisor_notices (
  id uuid primary key default gen_random_uuid(),
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  kind text not null check (kind in ('announcement', 'news')),
  title text not null,
  published_at timestamptz not null default now(),
  body text not null
);

create table if not exists public.advisor_guides (
  id uuid primary key default gen_random_uuid(),
  advisor_code text not null references public.advisor_profiles(code) on delete cascade,
  title text not null,
  content text not null
);

-- Indeks untuk query cepat per dosen pembimbing
create index if not exists idx_advisor_courses_code on public.advisor_courses(advisor_code);
create index if not exists idx_pa_advisees_code on public.pa_advisees(advisor_code);
create index if not exists idx_pa_courses_nim on public.pa_advisee_courses(student_nim);
create index if not exists idx_pa_metrics_nim on public.pa_semester_metrics(student_nim);
create index if not exists idx_thesis_advisees_code on public.thesis_advisees(advisor_code);
create index if not exists idx_thesis_logs_advisor on public.thesis_guidance_logs(advisor_code, student_nim);

-- Row Level Security (RLS)
alter table public.advisor_profiles enable row level security;
alter table public.advisor_courses enable row level security;
alter table public.advisor_schedules enable row level security;
alter table public.pa_advisees enable row level security;
alter table public.pa_advisee_courses enable row level security;
alter table public.pa_semester_metrics enable row level security;
alter table public.pa_ips_drop_alerts enable row level security;
alter table public.thesis_advisees enable row level security;
alter table public.thesis_guidance_logs enable row level security;
alter table public.thesis_schedules enable row level security;
alter table public.advisor_notices enable row level security;
alter table public.advisor_guides enable row level security;

-- Kebijakan akses demo/prototipe untuk peran anon & authenticated (perketat dengan auth.uid() untuk produksi)
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'advisor_profiles', 'advisor_courses', 'advisor_schedules',
    'pa_advisees', 'pa_advisee_courses', 'pa_semester_metrics',
    'pa_ips_drop_alerts', 'thesis_advisees', 'thesis_guidance_logs',
    'thesis_schedules', 'advisor_notices', 'advisor_guides'
  ] loop
    execute format('drop policy if exists "allow_read_%s" on public.%I', tbl, tbl);
    execute format('create policy "allow_read_%s" on public.%I for select using (true)', tbl, tbl);
  end loop;
end $$;

drop policy if exists "allow_update_pa_advisees" on public.pa_advisees;
create policy "allow_update_pa_advisees" on public.pa_advisees for update using (true) with check (true);

drop policy if exists "allow_update_thesis_advisees" on public.thesis_advisees;
create policy "allow_update_thesis_advisees" on public.thesis_advisees for update using (true) with check (true);

drop policy if exists "allow_insert_thesis_logs" on public.thesis_guidance_logs;
create policy "allow_insert_thesis_logs" on public.thesis_guidance_logs for insert with check (true);

-- =============================================================================
-- DATA AWAL (SEED) KHUSUS DOSEN PEMBIMBING (DOS002)
-- =============================================================================

insert into public.advisor_profiles (
  code, nidn, name, faculty, department, academic_rank, status, homebase, lecturer_type, thesis_capacity, attendance_rate
) values (
  'DOS002', '0312058702', 'Dr. Ir. Ratna Sari, S.T., M.T.',
  'Fakultas Ilmu Komputer', 'Teknik Informatika', 'Lektor Kepala',
  'Aktif Mengajar', 'S1 Teknik Informatika', 'academicAndThesis', 8, 0.94
) on conflict (code) do nothing;

insert into public.pa_advisees (
  nim, advisor_code, name, semester, gpa, latest_ips, taken_credits, passed_credits,
  study_status, interest_cluster, cluster_match_score, attendance_rate, retake_count, krs_status, note
) values
  (
    '20220801004', 'DOS002', 'Bayu Setiawan', 9, 3.12, 2.55, 9, 135,
    'Mahasiswa Akhir · Semester 9 (Perlu Pendampingan)', 'Kecerdasan Buatan & Data Science',
    0.87, 0.71, 1, 'pending', 'Mahasiswa akhir Smt 9; fokus perbaikan Pembelajaran Mesin Lanjut & TA.'
  ),
  (
    '20220801023', 'DOS002', 'Dinda Kartika Putri', 9, 3.44, 3.05, 8, 138,
    'Mahasiswa Akhir · Semester 9 (Tahap Sidang)', 'Rekayasa Perangkat Lunak',
    0.92, 0.82, 0, 'approved', 'Sisa Skripsi & 1 MK pilihan; sempat izin sakit 2 minggu saat UTS.'
  ),
  (
    '20230801012', 'DOS002', 'Fajar Ramadhan', 7, 3.79, 3.84, 16, 128,
    'Aktif · Siap Sidang', 'Jaringan & Keamanan Siber',
    0.94, 0.95, 0, 'approved', 'Mengambil Tugas Akhir & 3 mata kuliah pilihan.'
  )
on conflict (nim) do nothing;

insert into public.pa_ips_drop_alerts (
  student_nim, from_semester, to_semester, previous_ips, current_ips,
  severity, summary, causes, student_issues, recommendation
) values
  (
    '20220801004', 8, 9, 3.48, 2.55, 'Kritis',
    'IPS turun tajam 0.93 poin pada Semester 9 (dari 3.48 menjadi 2.55). Perlu intervensi Dosen PA segera.',
    array[
      'Kesulitan akuisisi dan pelabelan dataset eksperimen TA sehingga menyita waktu belajar MK lain.',
      'Mengambil beberapa proyek freelance penuh waktu menjelang UAS.',
      'Nilai mata kuliah peminatan Pembelajaran Mesin Lanjut turun ke C-.'
    ],
    array[
      'Kehilangan fokus jadwal bimbingan rutin (sempat jeda 3 minggu).',
      'Risiko keterlambatan pendaftaran sidang skripsi semester 9.'
    ],
    'Lakukan konseling PA tatap muka, sederhanakan ruang lingkup dataset TA bersama pembimbing, dan pantau progres bimbingan setiap 7 hari.'
  ),
  (
    '20220801023', 8, 9, 3.70, 3.05, 'Waspada',
    'IPS turun 0.65 poin di Semester 9 (dari 3.70 menjadi 3.05) akibat kendala kesehatan saat UTS.',
    array[
      'Izin sakit selama 2 minggu tepat pada periode UTS sehingga mengikuti ujian susulan.',
      'Kelelahan menyusun laporan akhir bersamaan dengan pemulihan kesehatan.'
    ],
    array[
      'Perlu penyesuaian tenggat pengumpulan revisi dokumen sidang akhir.'
    ],
    'Pastikan surat izin sakit dari BAP telah diverifikasi dosen pengampu dan bantu penjadwalan sidang gelombang II.'
  )
on conflict (student_nim) do nothing;

insert into public.thesis_advisees (
  nim, advisor_code, name, title, role_in_thesis, stage, progress, last_guidance_date, pending_action
) values
  (
    '20230801012', 'DOS002', 'Fajar Ramadhan',
    'Implementasi Deteksi Anomali Lalu Lintas Jaringan Kampus Berbasis Random Forest',
    'Pembimbing 1', 'readyDefense', 0.92, '2 hari lalu', 'ACC Pendaftaran Sidang'
  ),
  (
    '20230801055', 'DOS002', 'Putri Handayani',
    'Optimasi Penjadwalan Ruang Kuliah Menggunakan Algoritma Genetika',
    'Pembimbing 1', 'finalDraft', 0.78, '4 hari lalu', 'Review Bab 4'
  ),
  (
    '20230801084', 'DOS002', 'Muhammad Ilham',
    'Rancang Bangun Aplikasi Monitoring Bimbingan TA Terintegrasi Notifikasi',
    'Pembimbing 1', 'proposal', 0.22, 'Hari ini', 'ACC Seminar Proposal'
  )
on conflict (nim) do nothing;
