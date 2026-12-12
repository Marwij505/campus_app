# D26-M1-CP1 — Kontrak schema, RPC dan integrasi

Versi kontrak 1, baseline 5 Desember, dibekukan 9 Desember 2026 WIB. **CLOSED — CONTRACT FROZEN; belum diimplementasikan atau diterapkan.** Nama objek di bawah adalah kontrak untuk CP2/CP3, bukan klaim endpoint tersedia. [SRS](d26_m1_srs.md), [DEC-01–16](d26_m1_decisions.md) dan penajaman preview roster/koreksi batch di dokumen ini normatif untuk scope demo. Hasil penutupan dan batas verifikasi ada di [handover](d26_m1_cp1_handover.md).

## 1. Sumber data dan schema additive

ID event/offering/period existing bertipe `text`; student/actor/request/session attendance bertipe UUID. Student ID selalu `public.students.user_id`, bukan NIM. Kalender, KRS, payment, assignment dan izin existing tidak diubah.

| Tabel private baru | Field/constraint minimum |
| --- | --- |
| `d26_m1_attendance_sessions` | `id uuid`, `event_id text UNIQUE` FK m2_events; offering/period snapshot FK existing; event_revision, event_snapshot allowlist; roster_count, roster_digest; status draft/final; version integer >=1; simulation=true; created/updated/finalized timestamps/actors; held_confirmation. Final memerlukan held_confirmation dan finalized_at, draft tidak. FK tidak cascade-delete histori final. |
| `d26_m1_attendance_records` | PK(session_id,student_id); FK session dan students; snapshot enrollment `(student_id,period_id,offering_id,krs_version)`; status null/H/I/S/A; permission_request_id+version untuk I; sickness_note minimal; reviewed_permission_id/version untuk penyelesaian late-izin A; updated_at/actor. Tidak ada pseudo enrollment UUID atau waktu mulai mahasiswa yang tidak bersumber. |
| `d26_m1_attendance_audit` | UUID; session; actor_id/capacity; app_session_id asal; action; reason; previous/resulting version; safe before/after delta; request_key UUID; canonical payload hash; result receipt minimal; occurred_at. UNIQUE(actor_id,request_key), UNIQUE(session_id,resulting_version). Append-only melalui transaksi; tidak ada update/delete client. |

Snapshot event hanya ID, offering/period, course/class label, meeting, starts_at/ends_at, room/mode yang sudah terpublikasi, revision dan label sesi. Tidak menyalin plan/realization/change_reason sensitif. Snapshot roster tidak menyalin profil lengkap. Sickness note dan correction reason hanya pengampu berhak/internal audit, bukan body notifikasi atau chat. Tidak ada attachment/URL/file medis baru.

Reason 3–500 karakter dihitung sesudah trim (Unicode characters, bukan byte). Input status selain allowlist ditolak. I membutuhkan FK request yang approved dengan owner/event sama; saat status lain dipilih, reference I kosong. Reviewed permission adalah acknowledgement terpisah, tidak menjadikan A sebagai I. FK/recheck lintas event/owner tidak boleh diserahkan pada UI.

Index minimum untuk CP2: sessions(event_id) unique dan (period_id,offering_id); records(student_id,session_id); audit(session_id,resulting_version), (actor_id,request_key). Index tambahan hanya berdasarkan query/EXPLAIN fixture; tidak menjanjikan SLA latency yang belum diukur. Tiga tabel cukup; pemisahan receipt menjadi tabel keempat membutuhkan decision record dengan alasan konkret.

## 2. Matriks capability dan projection

Semua request memerlukan `auth.uid()`, profile enabled dan `private.profile_session_valid()`. Identitas, capacity sah, timestamps, simulation dan actor **berasal dari server**, bukan body atau user_metadata.

| Capacity | Sumber hak | Read | Command |
| --- | --- | --- | --- |
| student | profile student; record student_id=auth.uid(); approved KRS untuk konteks jadwal | Own summary/history/detail/notice; tidak melihat draft/status draft peserta lain | Tidak ada |
| instructor | profile lecturer enabled; private.m2_permission_instructors aktif untuk offering | Worklist, draft/final roster kelas assigned dan reference izin minimum | create_draft, save_batch, refresh_draft, finalize, correct |
| advisor | profile lecturer enabled; private.m2_permission_advisors aktif untuk student+period | Summary/final detail advisee minimum dan coverage | Tidak ada |
| monitor | profile bap enabled; private.m2_permission_monitors aktif dengan program+campus offering/registration cocok | Summary/final detail administratif scope; agregasi sesudah filter scope | Tidak ada |
| staff unassigned/finance/validator saja | Tidak memenuhi assignment | Capabilities kosong; tidak ada data presensi | Tidak ada |
| anon/disabled/expired/revoked | Guard gagal | Ditolak, termasuk receipt/notice/cursor | Ditolak |

Capacity ganda dipilih eksplisit. Advisor/monitor tidak dapat memakai mode instructor hanya karena role lecturer/bap. Perubahan assignment efektif pada request berikutnya, termasuk pagination dan retry. Pengampu lama tidak boleh menerima receipt setelah assignment dicabut. Student tidak bisa memasukkan target student lain; advisor/monitor target student adalah filter yang harus diverifikasi, bukan grant.

Student DTO: event/session identity, snapshot course/class/meeting/slot label, status final, review/validity flags, final/update time, period, simulation, counts, coverage dan snapshot_at. Tidak memuat roster kelas, student lain, request reason/file, full audit, receipt, actor session ID atau payload hash.

Instructor DTO menambah roster minimal (student UUID/NIM/nama), status, version, allowed_actions, permission reference ID/status/version dan approved timestamp; tidak menambah isi berkas/alasan izin secara otomatis. PA/BAP hanya identitas mahasiswa dalam scope, final/status/effectiveness, counts dan audit metadata action/time/version minimum; tanpa draft per-peserta, reason medis atau receipt. Semua query memakai explicit field allowlist, bukan `to_jsonb(whole_row)` untuk client.

## 3. Public RPC contract v1

Empat RPC mengembalikan JSON terstruktur. Tidak membuat overload. Wrapper public `SECURITY INVOKER`, private helper elevated hanya jika diperlukan untuk membaca tabel yang ditutup; fully qualified names, search_path kosong, explicit guard. REVOKE EXECUTE dari PUBLIC/anon; grant hanya authenticated pada entry point/helper yang dibutuhkan. Helper internal pencatat audit/notify tidak boleh dipanggil authenticated langsung. Private tables RLS enabled dan tidak ada raw client grants. Tidak menambah public view bypass-RLS.

| RPC dan parameter | Hasil / batas |
| --- | --- |
| `d26_m1_attendance_capabilities(p_period text, p_cursor jsonb default null, p_limit integer default 50)` | actor capacities + paged scoped classes/advisees atau program/campus sesuai capacity, allowed actions, server_now, next_cursor. Role tidak menerima daftar mahasiswa global. |
| `d26_m1_attendance_read(p_mode text, p_period text, p_filters jsonb default '{}', p_cursor jsonb default null, p_limit integer default 50)` | Mode allowlist `own_summary`, `own_history`, `own_detail`, `instructor_worklist`, `instructor_roster`, `advisor_summary`, `advisor_detail`, `monitor_summary`, `monitor_detail`. Filter allowlist offering_id, session_id, student_id (monitor/advisor saja), status/review. Detail memakai session_id; owner tetap dari Auth untuk student. |
| `d26_m1_attendance_command(p_action text, p_data jsonb)` | Aksi allowlist di §4. Common input request_key, capacity=instructor, event_id untuk create atau session_id untuk aksi lain, expected_version (0=create), expected_event_revision. Tidak menerima timestamp/actor/owner bebas. |
| `d26_m1_attendance_notice(p_notification_id uuid)` | Cari notification recipient=auth.uid, category attendance, period/session sesuai key server. Kembalikan fresh authorized own detail atau unavailable yang tidak membocorkan data. Tidak menerima URL/target arbitrary, tidak menulis read_at. |

Read envelope: `contract_version=1`, `server_now` UTC ISO-8601, `period_id`, `capacity`, `simulation=true`, `data`, `next_cursor`, `snapshot_version` bila terkait sesi. Summary memuat integer H/I/S/A, effective_final_count, attendance_percent nullable, scheduled_elapsed_count, coverage_percent nullable, not_final_count, needs_review_count, cancelled/ineligible_count, historical_eligibility_unknown dan penjelasan coverage. Response invalid/missing field ditangani error, tidak diubah menjadi nol/kosong palsu.

Command receipt: `contract_version=1`, `ok=true`, `action`, `session_id`, `resulting_version`, `request_key`, `replayed`, `server_now`. Receipt tidak membawa full roster. Untuk mengetahui keadaan terbaru setelah retry, lakukan read; receipt replay adalah hasil transaksi asal. Tidak menambahkan RPC status mutasi yang diam-diam menulis.

Pagination: page 1–50; batch 1–50; >50 ditolak jelas, bukan dipotong diam-diam. Keyset roster `(student_id)`, worklist/history `(starts_at,event_id)`, monitor `(student_id,offering_id)` dengan tie-breaker lengkap. Cursor harus terikat actor/capacity/period/filter/snapshot dan divalidasi server; tidak menjadi sumber otorisasi. Server-side signature/hash atau validasi isi yang setara tidak boleh mengandalkan rahasia di Flutter. Jika data berubah antarhalaman, return snapshot conflict dan restart pagination agar tidak skip/duplicate. Summary seluruh scope konsisten pada snapshot server satu request.

## 4. Command dan state transition

| Action | Precondition / payload khusus | Transisi |
| --- | --- | --- |
| create_draft | Event class published/noncancelled, started, instructor assigned; expected_version=0, event revision tepat; roster nonkosong server | absent → draft v1, semua status null. Event sudah mempunyai sesi: replay key sama aman; key lain conflict, baca sesi existing. |
| save_batch | Draft, expected version, roster/event masih cocok; 1–50 entries unik `{student_id,status,permission_request_id?,sickness_note?,reviewed_permission_id?,reviewed_permission_version?,review_reason?}` dari snapshot; setiap I recheck. A dengan izin approved yang dipertahankan memerlukan acknowledgement dan review_reason 3–500 | draft vN → draft vN+1; patch hanya entry eksplisit, tidak replace seluruh roster. Audit/receipt atomik, tanpa notice mahasiswa. |
| refresh_draft | Draft + preview roster/event diff sudah ditinjau; expected version/revision dan `confirm_reconcile=true`; current digest server | Draft vN → vN+1; preserve intersection, add null, remove obsolete dengan audit. Version mismatch menolak tanpa partial merge. |
| finalize | Draft versi terkini; event ended; confirm_held=true; semua roster server eksplisit; I valid; setiap A dengan izin approved saat pemeriksaan sudah diakui eksplisit; digest sama | Draft → final vN+1; snapshot final terkunci; audit+receipt+notice semua peserta satu transaksi. |
| correct | Final, reason 3–500, event eligible/ended, expected version/revision; entries max50; optionally confirm_event_review=true; explicit reviewed_permission_id/version jika meninjau A | Final vN → final vN+1; no draft reopen. Perubahan status/reference/review harus nyata; no-op tanpa perubahan/review ditolak. Seluruh invariant final diperiksa ulang. Notice hanya peserta terdampak. |

Correct >50 record dilakukan melalui beberapa command atomik berurutan dan versi baru setiap kali; UI menyatakan batch parsial yang telah tersimpan, bukan satu koreksi global. Finalisasi awal tetap satu transaksi seluruh roster. Event review yang memulihkan efektivitas sesi memvalidasi seluruh roster final server-side, tidak hanya entries dalam batch.

Penajaman verifikasi CP1 (tanpa FR baru): mode `instructor_roster` juga menyediakan preview baca-saja `snapshot_roster_digest`, `current_roster_digest`, serta diff peserta ditambah/dikeluarkan dalam pagination ber-scope. `refresh_draft` wajib mengirim `expected_roster_digest` dari preview; server membandingkannya lagi di bawah lock. Jika berubah sejak preview, return PT409 dan tampilkan preview baru. `confirm_reconcile=true` saja bukan persetujuan atas roster yang belum dilihat.

Pada `correct`, perubahan record dibatasi 1–50 entries. Pengecualian: entries kosong hanya sah untuk `confirm_event_review=true` yang benar-benar mengakui perubahan revision. Status final, roster immutable dan constraint struktural tetap valid untuk seluruh sesi, tetapi late-izin yang belum direview pada peserta lain **tetap** needs_review dan dikeluarkan dari agregatnya; tidak memblokir koreksi batch peserta yang sedang ditinjau. Event review tidak otomatis mengakui late-izin record lain. Ini mempertahankan DEC-06/09 dan memungkinkan koreksi roster >50 secara bertahap.

## 5. Atomisitas, konflik dan replay

Lock sesi baru saja tidak cukup untuk menghadapi perubahan KRS/assignment/event. CP2 harus memakai urutan konsisten berikut dan membuktikannya pada dua koneksi di CP3:

1. Validasi shape/bounds, actor dan app session sebelum membuka data scope. Ambil advisory transaction lock event untuk create race dan actor+request_key untuk receipt race dalam urutan tetap.
2. Untuk create/refresh/save/finalize yang memeriksa roster, ambil **table SHARE locks pada m2_krs dan m2_krs_items** sebelum membaca digest. Ini menahan phantom enrollment dan DML KRS yang tidak mengikuti lock attendance. Lock hanya selama transaksi pendek; tidak ditahan selama pengguna mengedit. Correct final tidak mengubah roster dan memakai snapshot final.
3. Ambil row locks yang sesuai pada profile/app_session aktor, assignment aktif, offering dan event; lalu session attendance FOR UPDATE dan records terurut. Baca ulang eligibility setelah lock, bukan hanya sebelum menunggu. Referensi approved permission yang dipakai/diakui ikut distabilkan dengan row lock.
4. Validasi ulang Auth/session/assignment sebelum replay. Request hash canonical mencakup action, target, seluruh payload bisnis dan expected versions (array entries diurut student_id; duplicate ditolak). Same actor+key dan payload beda → conflict; app_session asal berbeda → ditolak. Same key/body sah mengembalikan receipt tanpa write baru walau version kini sudah maju.
5. Jika bukan replay, bandingkan session/event/roster/permission version. Semua perubahan record, version, audit, receipt dan notification commit bersama; failure membatalkan semuanya. Tidak ada update record lalu HTTP call terpisah untuk notice.
6. Recheck sesi/hak sebelum return. Lock timeout, deadlock atau serialization retry tidak boleh berubah menjadi success. Retry memakai key sama setelah read; state input dipertahankan bila hasil uncertain.

Table SHARE lock adalah pilihan konservatif baseline demo yang menghindari perubahan writer KRS November. Ini dapat menahan transaksi KRS lintas kelas secara singkat dan berpotensi deadlock dengan transaksi existing; server harus membatasi lock wait, gagal aman/rollback, dan menguji interleaving dengan writer M2. Penggantian strategi lock harus membuktikan perlindungan phantom yang setara tanpa memperluas scope. Advisory lock pada offering **saja** tidak cukup karena writer M2 belum berpartisipasi.

Approval izin yang commit setelah final menjadi input projection needs_review pada read berikutnya; final tidak menulis keputusan izin. Tidak memakai trigger/cron otomatis untuk mengubah status presensi. Session/event lock dan optimistic version menangani save/final/correct bersamaan; tidak ada last-write-wins.

Typed errors: `42501` unauthorized/session/assignment; `PT409` version/event/roster/request-key/snapshot conflict; `22023` input/transition invalid (subcode allowlist); `PGRST202`/`42883` backend missing → fitur unavailable, tidak fallback mock. UUID/constraint errors dinormalisasi tanpa SQL internals. Timeout/5xx/lock outcome uncertain → “hasil belum dapat dikonfirmasi”, fresh read dan retry key yang sama. Tidak bocorkan keberadaan ID di luar scope melalui pesan error berbeda.

## 6. Integrasi tanpa mengubah fitur November

- **Izin:** approved owner+event reference saja; permission reason/attachment tetap di workflow/gateway existing. Acknowledgement late-izin menyimpan ID/version bukan salinan alasan medis. Cancel/unpublish tidak menghapus keputusan izin.
- **Notifikasi:** insert `m2_notifications` menggunakan unique key DEC-13, recipient dari roster snapshot dan period registration yang sah. Attendance notice resolver dipanggil sebelum generic legacy detail; dua key F-02 tetap memakai resolver existing. Mark-read adalah tindakan explicit existing `read_notification`, terpisah dari read attendance. Wrapper `m2_command` mempunyai semantik domain M2 sendiri; jangan memanggilnya dari read/summary/chat. Bukti zero-delta read tidak menyertakan tindakan mark-read pengguna.
- **Flutter:** model/repository/controller/pages dalam domain attendance. AccountOperation sebelum/sesudah await; controller generation keyed user+Auth session+period+offering/session+query. Session rotation/user sama tetap menggugurkan response lama bila app session berubah. Same-session token refresh tidak membatalkan hasil yang sah. Draft local hilang/dikosongkan saat logout, guard keluar memberi pilihan eksplisit; tidak persist ke shared cache antar akun.
- **Dashboard/navigasi:** summary dan detail dari repository yang sama; independent request failure tidak menghapus KRS/pembayaran. Tab Nilai tetap unavailable. Staff route tersedia berdasarkan capability attendance tanpa harus mendapatkan global academic/finance/validator.
- **Chat:** CampusTopic.attendance membaca own_summary/own_history/detail sesuai filter periode/kelas. Deterministik; sumber simulasi, WIB, coverage, unknown/review ditampilkan. Refresh/lanjutan memuat ulang data; tidak memakai m2_snapshot/m2_command/m2_sync. Tolak mutation/akun lain; staff diarahkan ke panel ber-scope, bukan query bebas.
- **Release/recovery:** 23 migrasi historis immutable. CP2 membuat migrasi additive setelah gate CP1; CP3 apply hanya setelah persetujuan diff dan pengguna mengeksekusi. Recovery forward-fix atau client stabil dengan data/audit tetap tersimpan; tidak drop/reset/seed ulang Dante. Fresh install/upgrade/privilege/body comparison serta Auth caller probes tetap wajib nanti.
