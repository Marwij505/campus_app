-- ============================================================================
-- 001_initial_schema.sql
-- Skema Database PostgreSQL (Supabase) untuk SIAKAD FASILKOM (Branch cipeng_work)
-- Mencakup modul:
--   1. Profil Dosen & Mahasiswa
--   2. Jadwal Mengajar Dosen & Rekap Kelas
--   3. Perwalian & Validasi KRS Mahasiswa
--   4. Bimbingan Skripsi & Komparasi Revisi (Before vs After)
--   5. Biro Administrasi Perkuliahan (BAP): Kurikulum, Jadwal, KRS Override,
--      Presensi & Kelas Pengganti, serta Jadwal Ujian
-- ============================================================================

-- Aktifkan ekstensi UUID jika belum aktif
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1. PROFIL PENGGUNA (DOSEN, ADMIN BAP, & MAHASISWA)
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.lecturers (
  nip TEXT PRIMARY KEY,
  nidn TEXT NOT NULL,
  name_with_title TEXT NOT NULL,
  faculty TEXT NOT NULL,
  department TEXT NOT NULL,
  functional_role TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'Aktif Mengajar',
  active_semester TEXT NOT NULL DEFAULT 'Ganjil 2026/2027',
  email TEXT NOT NULL UNIQUE,
  room_office TEXT NOT NULL,
  role_type TEXT NOT NULL CHECK (role_type IN ('academic', 'advisor', 'both')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.students (
  nim TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  major TEXT NOT NULL,
  entry_year INTEGER NOT NULL,
  current_semester INTEGER NOT NULL,
  gpa NUMERIC(3, 2) NOT NULL DEFAULT 0.00,
  ips_latest NUMERIC(3, 2) NOT NULL DEFAULT 0.00,
  passed_credits INTEGER NOT NULL DEFAULT 0,
  target_credits INTEGER NOT NULL DEFAULT 144,
  academic_status TEXT NOT NULL DEFAULT 'active'
    CHECK (academic_status IN ('active', 'leave', 'inactive', 'transfer', 'resigned', 'graduated')),
  advisor_nip TEXT REFERENCES public.lecturers(nip) ON DELETE SET NULL,
  has_warning BOOLEAN NOT NULL DEFAULT FALSE,
  last_consultation TEXT,
  phone TEXT,
  email TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 2. JADWAL MENGAJAR DOSEN & REKAP KELAS
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.teaching_schedules (
  id TEXT PRIMARY KEY,
  lecturer_nip TEXT NOT NULL REFERENCES public.lecturers(nip) ON DELETE CASCADE,
  course_code TEXT NOT NULL,
  course_name TEXT NOT NULL,
  class_section TEXT NOT NULL,
  credits INTEGER NOT NULL,
  day TEXT NOT NULL,
  time TEXT NOT NULL,
  room TEXT NOT NULL,
  current_meeting INTEGER NOT NULL DEFAULT 1,
  total_meetings INTEGER NOT NULL DEFAULT 14,
  enrolled_students INTEGER NOT NULL DEFAULT 0,
  attended_students INTEGER NOT NULL DEFAULT 0,
  bap_submitted BOOLEAN NOT NULL DEFAULT FALSE,
  bap_topic TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'Akan Datang',
  semester TEXT NOT NULL DEFAULT 'Ganjil 2026/2027',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 3. VALIDASI KRS MAHASISWA (DPA)
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.krs_approval_requests (
  id TEXT PRIMARY KEY,
  student_nim TEXT NOT NULL REFERENCES public.students(nim) ON DELETE CASCADE,
  advisor_nip TEXT NOT NULL REFERENCES public.lecturers(nip) ON DELETE CASCADE,
  semester INTEGER NOT NULL,
  max_credits INTEGER NOT NULL,
  proposed_credits INTEGER NOT NULL,
  submission_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'revision')),
  advisor_notes TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.krs_course_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  krs_request_id TEXT NOT NULL REFERENCES public.krs_approval_requests(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  credits INTEGER NOT NULL,
  class_section TEXT NOT NULL,
  schedule TEXT NOT NULL,
  room TEXT NOT NULL
);

-- ----------------------------------------------------------------------------
-- 4. BIMBINGAN SKRIPSI & KOMPARASI REVISI (BEFORE VS AFTER)
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.thesis_advisees (
  id TEXT PRIMARY KEY,
  student_nim TEXT NOT NULL REFERENCES public.students(nim) ON DELETE CASCADE,
  advisor_nip TEXT NOT NULL REFERENCES public.lecturers(nip) ON DELETE CASCADE,
  title TEXT NOT NULL,
  stage TEXT NOT NULL,
  progress NUMERIC(3, 2) NOT NULL DEFAULT 0.00,
  last_logbook_date TEXT NOT NULL,
  total_consultations INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'Aktif Bimbingan',
  next_target TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.thesis_revision_diffs (
  id TEXT PRIMARY KEY,
  thesis_id TEXT NOT NULL REFERENCES public.thesis_advisees(id) ON DELETE CASCADE,
  chapter TEXT NOT NULL,
  submission_date TEXT NOT NULL,
  revision_round INTEGER NOT NULL DEFAULT 1,
  student_summary TEXT NOT NULL,
  lecturer_feedback_before TEXT NOT NULL,
  before_content TEXT NOT NULL,
  after_content TEXT NOT NULL,
  highlighted_changes TEXT[] NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'Menunggu Review'
    CHECK (status IN ('Menunggu Review', 'Disetujui (ACC)', 'Perlu Revisi Ulang')),
  lecturer_decision_notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 5. MODUL BAP (BIRO ADMINISTRASI PERKULIAHAN)
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.course_masters (
  code TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  credits INTEGER NOT NULL,
  semester INTEGER NOT NULL,
  program_study TEXT NOT NULL,
  prerequisite TEXT,
  type TEXT NOT NULL DEFAULT 'Wajib' CHECK (type IN ('Wajib', 'Pilihan'))
);

CREATE TABLE IF NOT EXISTS public.bap_class_schedules (
  id TEXT PRIMARY KEY,
  course_code TEXT NOT NULL REFERENCES public.course_masters(code) ON DELETE CASCADE,
  course_name TEXT NOT NULL,
  class_section TEXT NOT NULL,
  lecturer_name TEXT NOT NULL,
  day TEXT NOT NULL,
  time TEXT NOT NULL,
  room TEXT NOT NULL,
  credits INTEGER NOT NULL,
  enrolled_count INTEGER NOT NULL DEFAULT 0,
  capacity INTEGER NOT NULL DEFAULT 40,
  is_conflict BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS public.bap_krs_periods (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  semester TEXT NOT NULL UNIQUE,
  open_date TEXT NOT NULL,
  close_date TEXT NOT NULL,
  revision_open TEXT NOT NULL,
  revision_close TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS public.bap_krs_override_requests (
  id TEXT PRIMARY KEY,
  student_nim TEXT NOT NULL,
  student_name TEXT NOT NULL,
  major TEXT NOT NULL,
  semester INTEGER NOT NULL,
  reason TEXT NOT NULL CHECK (reason IN ('transfer', 'systemError', 'late', 'correction')),
  submitted_at TEXT NOT NULL,
  is_resolved BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS public.bap_makeup_class_requests (
  id TEXT PRIMARY KEY,
  lecturer_name TEXT NOT NULL,
  course_name TEXT NOT NULL,
  class_section TEXT NOT NULL,
  original_date TEXT NOT NULL,
  proposed_date TEXT NOT NULL,
  room TEXT NOT NULL,
  is_approved BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS public.bap_exam_schedules (
  id TEXT PRIMARY KEY,
  course_code TEXT NOT NULL,
  course_name TEXT NOT NULL,
  class_section TEXT NOT NULL,
  exam_type TEXT NOT NULL CHECK (exam_type IN ('uts', 'uas')),
  exam_date TEXT NOT NULL,
  exam_time TEXT NOT NULL,
  room TEXT NOT NULL,
  capacity INTEGER NOT NULL,
  registered_count INTEGER NOT NULL DEFAULT 0,
  grade_input_open BOOLEAN NOT NULL DEFAULT FALSE
);
