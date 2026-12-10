-- ============================================================================
-- 002_rls_policies.sql
-- Mengaktifkan Row Level Security (RLS) pada semua tabel utama.
-- Catatan: Kebijakan di bawah ini mengizinkan akses penuh untuk tahap
-- pengembangan/prototipe (anon & authenticated). Untuk produksi, perketat
-- kebijakan berdasarkan auth.uid() / klaim peran pengguna.
-- ============================================================================

ALTER TABLE public.lecturers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teaching_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.krs_approval_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.krs_course_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.thesis_advisees ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.thesis_revision_diffs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.course_masters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bap_class_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bap_krs_periods ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bap_krs_override_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bap_makeup_class_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bap_exam_schedules ENABLE ROW LEVEL SECURITY;

-- Kebijakan akses pengembangan (Read/Write untuk demo akun DOS001, DOS002, BAP001)
DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'lecturers',
    'students',
    'teaching_schedules',
    'krs_approval_requests',
    'krs_course_items',
    'thesis_advisees',
    'thesis_revision_diffs',
    'course_masters',
    'bap_class_schedules',
    'bap_krs_periods',
    'bap_krs_override_requests',
    'bap_makeup_class_requests',
    'bap_exam_schedules'
  ]
  LOOP
    EXECUTE format(
      'DROP POLICY IF EXISTS "Allow dev full access on %s" ON public.%I;',
      tbl, tbl
    );
    EXECUTE format(
      'CREATE POLICY "Allow dev full access on %s" ON public.%I FOR ALL USING (true) WITH CHECK (true);',
      tbl, tbl
    );
  END LOOP;
END $$;
