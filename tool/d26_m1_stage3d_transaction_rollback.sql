
-- ============================================================
-- CAMPUS APP - D26 M1 - STEP 3D
-- STRICT TRANSACTION VERIFICATION (REVISION 2)
-- ============================================================
-- Jalankan SELURUH kode di Supabase SQL Editor.
-- Semua perubahan pengujian dibatalkan dengan ROLLBACK.
-- Bukan pengujian JWT asli atau konkurensi dua koneksi.
-- ============================================================

BEGIN;

SET LOCAL statement_timeout = '90s';

DO $smoke$
DECLARE
    v_actor UUID;
    v_app UUID;
    v_event TEXT;
    v_revision INTEGER;
    v_roster_count INTEGER;
    v_app_expiry TIMESTAMPTZ;

    v_receipt JSONB;
    v_sid UUID;
    v_version INTEGER;
    v_entries JSONB;
    v_batch_payload JSONB;

    v_student UUID;
    v_request UUID;
    v_fail_code TEXT;

    v_notice_count INTEGER;
    v_audit_count INTEGER;

BEGIN
    -- ========================================================
    -- A. FIND ELIGIBLE TEST FIXTURE
    -- ========================================================

    SELECT
        i.instructor_id,
        a.session_id,
        e.id,
        e.revision,
        jsonb_array_length(
            private.d26_m1_attendance_roster(
                o.period_id, o.id
            )
        ),
        a.expires_at
    INTO
        v_actor,
        v_app,
        v_event,
        v_revision,
        v_roster_count,
        v_app_expiry
    FROM public.m2_events e
    JOIN public.m2_offerings o
        ON o.id = e.offering_id
    JOIN private.m2_permission_instructors i
        ON i.offering_id = e.offering_id
       AND i.active
    JOIN public.profiles p
        ON p.id = i.instructor_id
       AND p.role = 'lecturer'
       AND p.is_enabled
    JOIN private.app_sessions a
        ON a.user_id = i.instructor_id
       AND a.revoked_at IS NULL
    JOIN auth.sessions au
        ON au.id = a.session_id
       AND au.user_id = a.user_id
       AND (
           au.not_after IS NULL
           OR au.not_after > clock_timestamp()
       )
    WHERE
        o.period_id = '2026-1'
        AND e.kind = 'class'
        AND NOT e.cancelled
        AND e.published_at IS NOT NULL
        AND e.ends_at < now()
        AND jsonb_array_length(
            private.d26_m1_attendance_roster(
                o.period_id, o.id
            )
        ) BETWEEN 1 AND 50
        AND NOT EXISTS (
            SELECT 1
            FROM private.d26_m1_attendance_sessions s
            WHERE s.event_id = e.id
        )
    ORDER BY
        (a.expires_at > clock_timestamp()
            + INTERVAL '60 seconds') DESC,
        a.expires_at DESC,
        e.starts_at DESC
    LIMIT 1;

    IF v_actor IS NULL THEN
        RAISE EXCEPTION
            'STEP 3D BLOCKED: No eligible fixture.';
    END IF;

    -- ========================================================
    -- B. TEMPORARY TEST SESSION
    -- ========================================================
    -- Session yang belum dicabut dapat diperpanjang sementara.
    -- Perubahan ini berada dalam transaksi ROLLBACK.
    -- Tidak menghasilkan sesi login permanen.

    IF v_app_expiry <=
       clock_timestamp() + INTERVAL '60 seconds'
    THEN
        UPDATE private.app_sessions
        SET expires_at =
            clock_timestamp() + INTERVAL '15 minutes'
        WHERE session_id = v_app
          AND user_id = v_actor
          AND revoked_at IS NULL;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'STEP 3D FAILED: Cannot prepare test session.';
        END IF;

        RAISE NOTICE
            'PASS temporary session fixture';
    ELSE
        RAISE NOTICE
            'PASS existing active session fixture';
    END IF;

    PERFORM set_config(
        'request.jwt.claim.sub',
        v_actor::TEXT,
        TRUE
    );

    PERFORM set_config(
        'request.jwt.claims',
        jsonb_build_object(
            'sub', v_actor,
            'role', 'authenticated',
            'session_id', v_app
        )::TEXT,
        TRUE
    );

    RAISE NOTICE
        'PASS fixture selection; roster size: %',
        v_roster_count;

    -- ========================================================
    -- C. CREATE DRAFT
    -- ========================================================

    v_receipt :=
        public.d26_m1_attendance_command(
            'create_draft',
            jsonb_build_object(
                'capacity', 'instructor',
                'event_id', v_event,
                'expected_event_revision', v_revision,
                'expected_version', 0,
                'request_key', gen_random_uuid()
            )
        );

    v_sid := (v_receipt->>'session_id')::UUID;

    v_version :=
        (v_receipt->>'resulting_version')::INTEGER;

    IF v_sid IS NULL
       OR (
           SELECT count(*)
           FROM private.d26_m1_attendance_records
           WHERE session_id = v_sid
       ) <> v_roster_count
    THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Draft roster mismatch.';
    END IF;

    RAISE NOTICE 'PASS create_draft';

    -- ========================================================
    -- D. SAVE ALL STUDENTS AS PRESENT
    -- ========================================================

    SELECT jsonb_agg(
        jsonb_build_object(
            'student_id', student_id,
            'status', 'H'
        )
        ORDER BY student_id
    )
    INTO v_entries
    FROM private.d26_m1_attendance_records
    WHERE session_id = v_sid;

    v_request := gen_random_uuid();

    v_batch_payload := jsonb_build_object(
        'capacity', 'instructor',
        'session_id', v_sid,
        'entries', v_entries,
        'expected_event_revision', v_revision,
        'expected_version', v_version,
        'request_key', v_request
    );

    v_receipt :=
        public.d26_m1_attendance_command(
            'save_batch',
            v_batch_payload
        );

    v_version :=
        (v_receipt->>'resulting_version')::INTEGER;

    IF (
        SELECT count(*)
        FROM private.d26_m1_attendance_records
        WHERE session_id = v_sid
          AND status = 'H'
    ) <> v_roster_count
    THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Save batch mismatch.';
    END IF;

    RAISE NOTICE 'PASS save_batch';

    -- ========================================================
    -- E. IDEMPOTENCY REPLAY
    -- ========================================================

    v_receipt :=
        public.d26_m1_attendance_command(
            'save_batch',
            v_batch_payload
        );

    IF v_receipt->>'replayed'
       IS DISTINCT FROM 'true'
       OR (
           v_receipt->>'resulting_version'
       )::INTEGER <> v_version
    THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Idempotency replay.';
    END IF;

    RAISE NOTICE 'PASS idempotency replay';

    -- ========================================================
    -- F. REJECT REUSED KEY WITH DIFFERENT PAYLOAD
    -- ========================================================

    v_fail_code := NULL;

    BEGIN
        PERFORM public.d26_m1_attendance_command(
            'save_batch',
            jsonb_set(
                v_batch_payload,
                '{entries}',
                '[]'::JSONB
            )
        );
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_fail_code = RETURNED_SQLSTATE;
    END;

    IF v_fail_code IS DISTINCT FROM 'PT409' THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Request key collision, SQLSTATE %',
            v_fail_code;
    END IF;

    RAISE NOTICE 'PASS request key collision rejection';

    -- ========================================================
    -- G. FINALIZE SESSION
    -- ========================================================

    v_receipt :=
        public.d26_m1_attendance_command(
            'finalize',
            jsonb_build_object(
                'capacity', 'instructor',
                'session_id', v_sid,
                'confirm_held', TRUE,
                'expected_event_revision', v_revision,
                'expected_version', v_version,
                'request_key', gen_random_uuid()
            )
        );

    v_version :=
        (v_receipt->>'resulting_version')::INTEGER;

    IF (
        SELECT state
        FROM private.d26_m1_attendance_sessions
        WHERE id = v_sid
    ) IS DISTINCT FROM 'final'
    THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Finalization.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM private.d26_m1_attendance_records
        WHERE session_id = v_sid
          AND status IS NULL
    ) THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Null status after finalization.';
    END IF;

    RAISE NOTICE 'PASS finalize';

    -- ========================================================
    -- H. VERIFY NOTIFICATIONS
    -- ========================================================

    SELECT count(*)
    INTO v_notice_count
    FROM public.m2_notifications
    WHERE event_key =
        'd26-attendance:' ||
        v_sid::TEXT || ':' ||
        v_version::TEXT;

    IF v_notice_count <> v_roster_count THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Notifications %, expected %',
            v_notice_count,
            v_roster_count;
    END IF;

    RAISE NOTICE 'PASS finalization notifications';

    -- ========================================================
    -- I. REJECT NULL CORRECTION (A01)
    -- ========================================================

    SELECT student_id
    INTO v_student
    FROM private.d26_m1_attendance_records
    WHERE session_id = v_sid
    ORDER BY student_id
    LIMIT 1;

    v_fail_code := NULL;

    BEGIN
        PERFORM public.d26_m1_attendance_command(
            'correct',
            jsonb_build_object(
                'capacity', 'instructor',
                'session_id', v_sid,
                'reason', 'Uji penolakan status kosong',
                'entries', jsonb_build_array(
                    jsonb_build_object(
                        'student_id', v_student,
                        'status', NULL
                    )
                ),
                'expected_event_revision', v_revision,
                'expected_version', v_version,
                'request_key', gen_random_uuid()
            )
        );
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_fail_code = RETURNED_SQLSTATE;
    END;

    IF v_fail_code IS DISTINCT FROM '22023' THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Null correction, SQLSTATE %',
            v_fail_code;
    END IF;

    RAISE NOTICE 'PASS A01 final-null rejection';

    -- ========================================================
    -- J. VALID CORRECTION (H TO S)
    -- ========================================================

    v_receipt :=
        public.d26_m1_attendance_command(
            'correct',
            jsonb_build_object(
                'capacity', 'instructor',
                'session_id', v_sid,
                'reason', 'Koreksi teknis simulasi',
                'entries', jsonb_build_array(
                    jsonb_build_object(
                        'student_id', v_student,
                        'status', 'S',
                        'sickness_note',
                        'Catatan medis TEST_3D_NEVER_PERSIST'
                    )
                ),
                'expected_event_revision', v_revision,
                'expected_version', v_version,
                'request_key', gen_random_uuid()
            )
        );

    v_version :=
        (v_receipt->>'resulting_version')::INTEGER;

    IF (
        SELECT status
        FROM private.d26_m1_attendance_records
        WHERE session_id = v_sid
          AND student_id = v_student
    ) IS DISTINCT FROM 'S'
    THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Valid correction.';
    END IF;

    RAISE NOTICE 'PASS valid correction';

    -- ========================================================
    -- K. VERIFY AUDIT COUNT AND DELTA (A05)
    -- ========================================================

    SELECT count(*)
    INTO v_audit_count
    FROM private.d26_m1_attendance_audit
    WHERE session_id = v_sid;

    IF v_audit_count <> 4 THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Audit count %, expected 4',
            v_audit_count;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM private.d26_m1_attendance_audit a
        CROSS JOIN LATERAL
            jsonb_array_elements(
                COALESCE(
                    a.safe_delta->'records',
                    '[]'::JSONB
                )
            ) AS d(item)
        WHERE a.session_id = v_sid
          AND a.action = 'correct'
          AND d.item->'before'->>'status' = 'H'
          AND d.item->'after'->>'status' = 'S'
    ) THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Audit before/after missing.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM private.d26_m1_attendance_audit
        WHERE session_id = v_sid
          AND safe_delta::TEXT
              LIKE '%TEST_3D_NEVER_PERSIST%'
    ) THEN
        RAISE EXCEPTION
            'STEP 3D FAILED: Medical note leaked.';
    END IF;

    RAISE NOTICE 'PASS A05 audit before/after and redaction';

    -- ========================================================
    -- L. TEST SUMMARY
    -- ========================================================

    RAISE NOTICE
        'STEP 3D CORE TRANSACTION CHECKS: ALL PASSED';

EXCEPTION WHEN OTHERS THEN
    RAISE EXCEPTION
        'STEP 3D FAILED: SQLSTATE %; %',
        SQLSTATE,
        SQLERRM;
END
$smoke$;

-- ============================================================
-- M. ROLLBACK ALL TEST CHANGES
-- ============================================================

ROLLBACK;

-- ============================================================
-- N. VERIFY DATABASE REMAINS CLEAN
-- ============================================================

SELECT
    'STEP 3D SQL COMPLETED' AS result,
    (
        SELECT count(*)
        FROM private.d26_m1_attendance_sessions
    ) AS sessions_after,
    (
        SELECT count(*)
        FROM private.d26_m1_attendance_records
    ) AS records_after,
    (
        SELECT count(*)
        FROM private.d26_m1_attendance_audit
    ) AS audits_after;
