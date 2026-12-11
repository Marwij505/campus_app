-- Migrasi Lanjutan Supabase: Kolaborasi Lintas Role
-- Menghubungkan Dosen Pembimbing (DOS002), Dosen Akademik (DOS001),
-- Mahasiswa (20240801001, 20240801002, dll.), dan Petugas BAP (BAP001)
-- dalam satu database Supabase yang saling terintegrasi.
-- Jalankan setelah supabase/migrations/001_advisor_backend.sql.

-- 1. Data Profil Mahasiswa Tambahan (terhubung dengan pa_advisees.nim & advisor_profiles.code)
create table if not exists public.student_profiles (
  nim text primary key references public.pa_advisees(nim) on delete cascade,
  faculty text not null default 'Fakultas Ilmu Komputer',
  major text not null default 'Teknik Informatika',
  entry_year integer not null default 2024,
  predicate text,
  a_grades integer not null default 0,
  graded_courses integer not null default 0,
  outstanding_bill_count integer not null default 0,
  updated_at timestamptz not null default now()
);

-- 2. Jadwal Kuliah Mahasiswa
create table if not exists public.student_schedules (
  id uuid primary key default gen_random_uuid(),
  student_nim text not null references public.pa_advisees(nim) on delete cascade,
  code text not null,
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  room text not null,
  lecturer text not null,
  meeting integer,
  method text
);

-- 3. Layanan Konseling Kampus
create table if not exists public.campus_counseling (
  id uuid primary key default gen_random_uuid(),
  day text not null,
  time text not null,
  counselor text not null,
  kind text not null,
  method text not null,
  is_open boolean not null default true
);

-- 4. Izin Online Lintas Role (Mahasiswa -> BAP -> Dosen Akademik & Dosen Pembimbing)
create table if not exists public.leave_requests (
  id text primary key,
  student_nim text not null,
  student_name text not null,
  leave_type text not null,
  start_date text not null,
  end_date text not null,
  reason text not null,
  recipient_codes text[] not null default '{}',
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'revision')),
  note text not null default '',
  reviewer text,
  reviewed_at timestamptz,
  submitted_at timestamptz not null default now(),
  version integer not null default 1,
  courses_json jsonb not null default '[]'::jsonb,
  events_json jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

create index if not exists idx_student_schedules_nim on public.student_schedules(student_nim);
create index if not exists idx_leave_requests_student on public.leave_requests(student_nim);
create index if not exists idx_leave_requests_status on public.leave_requests(status);

-- Row Level Security (RLS)
alter table public.student_profiles enable row level security;
alter table public.student_schedules enable row level security;
alter table public.campus_counseling enable row level security;
alter table public.leave_requests enable row level security;

do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'student_profiles', 'student_schedules', 'campus_counseling', 'leave_requests'
  ] loop
    execute format('drop policy if exists "allow_read_%s" on public.%I', tbl, tbl);
    execute format('create policy "allow_read_%s" on public.%I for select using (true)', tbl, tbl);
  end loop;
end $$;

drop policy if exists "allow_write_leave_requests" on public.leave_requests;
create policy "allow_write_leave_requests" on public.leave_requests
  for all using (true) with check (true);

-- =============================================================================
-- SEED DATA KOLABORASI: DOSEN AKADEMIK (DOS001), MAHASISWA, & IZIN ONLINE BAP
-- =============================================================================

insert into public.advisor_profiles (
  code, nidn, name, faculty, department, academic_rank, status, homebase, lecturer_type, thesis_capacity, attendance_rate
) values (
  'DOS001', '0315018501', 'Dr. Budi Santoso, M.Kom.',
  'Fakultas Ilmu Komputer', 'Teknik Informatika', 'Lektor',
  'Aktif Mengajar', 'S1 Teknik Informatika', 'academic', 0, 0.91
) on conflict (code) do nothing;

insert into public.pa_advisees (
  nim, advisor_code, name, semester, gpa, latest_ips, taken_credits, passed_credits,
  study_status, interest_cluster, cluster_match_score, attendance_rate, retake_count, krs_status, note
) values
  (
    '20240801001', 'DOS001', 'Reifan Ardissa', 5, 3.73, 3.81, 21, 86,
    'Aktif · Berprestasi', 'Rekayasa Perangkat Lunak',
    0.94, 0.96, 0, 'approved', 'KRS semester ganjil telah disetujui.'
  ),
  (
    '20240801002', 'DOS001', 'Nadia Putri Maharani', 5, 3.64, 3.68, 22, 84,
    'Aktif Normal', 'Kecerdasan Buatan & Data Science',
    0.90, 0.92, 0, 'pending', 'Menunggu validasi mata kuliah pilihan.'
  ),
  (
    '20220801007', 'DOS001', 'Raka Pratama Wijaya', 9, 3.04, 2.48, 10, 134,
    'Mahasiswa Akhir · Semester 9 (Perlu Pendampingan)', 'Jaringan & Keamanan Siber',
    0.89, 0.68, 2, 'pending', 'Mahasiswa akhir Smt 9; mengulang Keamanan Jaringan Lanjut & Skripsi.'
  )
on conflict (nim) do nothing;

insert into public.student_profiles (
  nim, faculty, major, entry_year, predicate, a_grades, graded_courses, outstanding_bill_count
) values
  ('20240801001', 'Fakultas Ilmu Komputer', 'Teknik Informatika', 2024, 'Dengan Pujian', 24, 30, 0),
  ('20240801002', 'Fakultas Ilmu Komputer', 'Teknik Informatika', 2024, 'Sangat Memuaskan', 21, 30, 1)
on conflict (nim) do nothing;

insert into public.pa_semester_metrics (student_nim, semester, ips, ipk, credits) values
  ('20240801001', 1, 3.65, 3.65, 20),
  ('20240801001', 2, 3.70, 3.68, 21),
  ('20240801001', 3, 3.74, 3.70, 22),
  ('20240801001', 4, 3.76, 3.71, 23),
  ('20240801001', 5, 3.81, 3.73, 21)
on conflict (student_nim, semester) do nothing;

insert into public.campus_counseling (day, time, counselor, kind, method, is_open) values
  ('Kamis', '10:00 - 12:00', 'Maryana Widiastuti, S.Psi.', 'Konseling Akademik', 'Offline', true),
  ('Senin', '13:00 - 15:00', 'Dra. Safitri M., M.Si.', 'Konseling Karir & Studi', 'Offline', true),
  ('Sabtu', '09:00 - 11:00', 'Levianti, S.Psi., M.Si.', 'Konseling Online', 'Online', true)
on conflict do nothing;

insert into public.leave_requests (
  id, student_nim, student_name, leave_type, start_date, end_date, reason,
  recipient_codes, status, note, reviewer, reviewed_at, version
) values (
  'IZN-2026-0001', '20240801001', 'Reifan Ardissa', 'Sakit', '2026-10-12', '2026-10-13',
  'Rawat jalan demam tinggi dengan surat keterangan dokter.',
  array['DOS001', 'DOS002'], 'approved',
  'Disetujui BAP. Surat izin resmi diteruskan ke DOS001 & DOS002.',
  'BAP001', now(), 1
) on conflict (id) do nothing;
