# D26-M1-CP1 — Handover final untuk chat CP2

**Status resmi: CP1 CLOSED — CONTRACT FROZEN, versi kontrak 1.** Tanggal penutupan 9 Desember 2026, Asia/Jakarta. Lingkupnya baseline audit, spesifikasi dan pembekuan keputusan; bukan implementasi presensi atau penerimaan seluruh milestone. Pemilik menyetujui closure dengan pengecualian teknis terdokumentasi. CP2–CP8 **NOT STARTED** dan akan dikerjakan di chat terpisah.

## 1. Titik masuk dan aturan kelanjutan

Baca AGENTS.md, ringkasan/N/O.6 dan §S project_progress.md, lalu dokumen normatif berikut. Tidak perlu mengulang audit CP1 yang memiliki bukti sah. Periksa hanya delta checkout/Cloud yang berubah sejak baseline ini.

| Dokumen | Fungsi |
| --- | --- |
| [SRS](d26_m1_srs.md) | 14 BR, 22 FR, 9 NFR, 31 AC dan scope/exclusions |
| [Keputusan](d26_m1_decisions.md) | DEC-01–16, sumber November, audit source, manifest 37 baris |
| [Schema/RPC](d26_m1_schema_rpc.md) | Field/constraint, capability, payload, transisi, locking/replay dan projection |
| [Verifikasi §8](d26_m1_verification.md#8-closure-final--9-desember-2026) | Hasil final V01–V08, evidence dan pengecualian |
| [Verifikasi §2/§5](d26_m1_verification.md) | Fixture, oracle, katalog T01–T27 dan 31 baris RTM |
| [PowerShell](d26_m1_cp1_readonly.ps1) / [SQL](d26_m1_cp1_readonly.sql) | Kolektor bukti read-only, bukan pemberi status PASS otomatis |

Instruksi final CP1 mengizinkan agen menjalankan pemeriksaan terminal/SELECT dan memperbaiki .gitignore/dokumentasi. Itu tidak memberi izin migrasi, mutasi Cloud, deploy, active pentest, commit/push, rotasi akun atau rewrite history. Scope implementasi dan otorisasi apply harus ditetapkan di chat baru.

## 2. Baseline Git, Flutter dan Supabase

- Repository `C:\Users\Marcell\Repositories\campus_app`; branch `marcell-works`; HEAD `934a96d2c62689f0b552ac42fec3281cb0dd092d`. CP1 belum di-commit. Handover ini bergantung pada working tree beserta berkas untracked, bukan HEAD saja.
- V01 menggunakan bukti pengguna 5 Desember: 37 baris manifest, 36 hash cocok; hash progress pra-edit sengaja dilewati. Pada closure HEAD sama dan tidak ada tracked diff pada lib/android/supabase/pubspec/test/tool. Jangan menggunakan hash progress lama untuk menolak edit dokumentasi yang sah.
- Dua dirty path sebelum CP1 dipertahankan: `third_party/printing/android/.gradle/9.6.1/fileHashes/fileHashes.lock` dan `third_party/printing/pubspec.lock`. Tidak menghapus cache atau menganggapnya perubahan fitur CP1.
- Baseline Android: AGP 9.1.1, Kotlin 2.4.0, Gradle root 9.3.1, target Java17. Flutter 3.50.1 adalah catatan November, bukan versi executable yang diukur ulang pada closure. Dependency terkunci dan printing lokal dipertahankan; tidak ada upgrade.
- Supabase demo `campus-app`, ref `taqmosufhapstehgeonz`. Enam kelompok SELECT melalui plugin berhasil 9 Desember, query agregat bertimestamp **21:42:42 WIB**. V04 **PASS untuk metadata/agregat**, bukan caller security.
- Ledger 23 cocok file lokal 23: student_profiles sampai f5_chat_profile_context, tanpa migrasi Desember. Auth/profiles 10/10, students 1, registrations 2; KRS 2026-1 approved 7 items/19 credits/7 pengampu; tujuh assignment pengampu berbeda, satu PA, satu monitor; izin 0; invoice/alokasi 1/1 dengan jumlah 17500000; equivalences/clock_override/attendance_tables 0. Semua angka adalah snapshot, bukan constraint permanen jumlah akun.
- Delapan tabel target RLS aktif, anon SELECT=false, authenticated write=false; authenticated SELECT hanya pada KRS/items/notifications/permission_requests. Sepuluh signature target anon EXECUTE=false dan search_path kosong. Rincian per fungsi dan batas inspeksi ada di verifikasi §8.

## 3. Kontrak presensi final dan arsitektur

1. Satu `m2_events.id` bertipe **text**, kind=class, published/noncancelled menjadi satu sesi. Meeting number bukan kunci; label slot berdasarkan waktu dan sumber yang tersedia. Draf dibuka setelah starts_at inklusif; final/koreksi setelah ends_at inklusif dengan waktu server. Tidak menambah slot FK atau UUID event palsu.
2. Roster dari KRS **approved** pada offering+period. Snapshot tuple `(student_id,period_id,offering_id,krs_version)`, count/digest. Zero roster ditolak. Snapshot final immutable; perubahan KRS tidak menghapus histori yang dahulu sah atau menambah peserta otomatis ke final lama.
3. Null=Belum Dicatat; H/I/S/A eksplisit. Tidak ada default hadir/alpa, backfill dari jadwal/realisasi, atau presensi otomatis dari izin. S membutuhkan alasan ringkas 3–500 karakter; tidak menyalin berkas medis.
4. create_draft → save_batch/refresh_draft → finalize → correct. Final memerlukan seluruh peserta terisi dan `confirm_held=true`; correct tetap final dengan alasan 3–500, bukan reopen draft. Semua mutasi memiliki version, request key, audit dan receipt atomik; notice digabung dalam transaksi yang relevan.
5. Refresh membutuhkan preview diff, `confirm_reconcile=true` dan `expected_roster_digest`; perbandingan ulang di bawah lock. Intersection dipertahankan, peserta baru null, obsolete dikeluarkan dari draft dengan audit. Final tidak di-refresh.
6. I membutuhkan request approved owner+event yang tepat. Late approved izin pada A final menghasilkan needs_review baca-saja; pengampu memilih koreksi A→I atau mempertahankan A dengan acknowledgement ID/version+alasan. H tidak otomatis dibatalkan. Koreksi batch tidak mengakui izin peserta lain secara diam-diam.
7. Event revision stale membuat sesi perlu review; cancelled/unpublished tidak efektif. Histori snapshot tetap ada, tanpa rincian current event yang tersembunyi. Mengganti identity offering/period/kind bukan koreksi biasa. Review event tidak otomatis menyelesaikan review izin peserta lain.
8. `D=H+I+S+A` hanya final efektif; `attendance_percent=100*H/D`; D=0 menghasilkan null. Coverage berbeda dari hadir%, memakai union event elapsed published/noncancelled pada offering KRS saat baca dan snapshot final milik pembaca. Waktu enrollment historis yang tidak tersedia diberi unknown, bukan Alpa. Tidak ada gate ujian 75%.
9. Page/batch 1–50, >50 ditolak; finalisasi tetap memeriksa seluruh roster dalam satu transaksi. Correct biasanya 1–50 entries; entries kosong hanya untuk event review nyata. Cursor terikat actor/capacity/period/filter/snapshot, bukan sumber hak.
10. Flutter memakai domain attendance dengan immutable DTO, repository Supabase injected dari AuthGate, controller sesuai pola existing. AccountOperation + generation guard mencegah respons stale lintas akun/app session/periode/query. Tidak menambah framework state, backend, bucket, Edge Function, model AI atau timer global.

## 4. Role dan permission matrix

Semua akses memerlukan Auth, profile enabled dan app_session sah (masa absolut 30 menit); server menentukan identity/capacity. user_metadata, nama role UI dan input actor tidak memberi hak.

| Capacity | Scope baca | Mutasi |
| --- | --- | --- |
| Mahasiswa | Own final/history/summary/notice; draft/roster orang lain tersembunyi | Tidak ada |
| Pengampu | Offering assigned aktif pada private.m2_permission_instructors + lecturer enabled | create/save/refresh/finalize/correct dalam scope |
| PA | Advisee+period assigned aktif pada private.m2_permission_advisors | Tidak ada |
| BAP | Program+campus assigned aktif pada private.m2_permission_monitors | Tidak ada |
| Finance/validator/staff tanpa assignment | Tidak mendapatkan data presensi dari role generik | Tidak ada |
| Anon/disabled/expired/revoked | Ditolak, termasuk cursor/receipt/notice | Ditolak |

Capacity ganda dipilih eksplisit dan dicek ulang setiap request/replay. Assignment dicabut menghilangkan akses pengampu lama. DTO mahasiswa/PA/BAP tidak membawa diagnosis, attachment, full audit, internal payload hash atau receipt.

## 5. Schema, RPC dan transaksi

Tiga tabel private baru yang **belum dibuat**:

- `d26_m1_attendance_sessions`: UUID, event text UNIQUE, snapshot offering/period/event/roster, draft/final, version, actor/timestamps, held_confirmation, simulation=true server-side.
- `d26_m1_attendance_records`: PK(session_id,student_id), enrollment snapshot, null/H/I/S/A, reference/version izin dan acknowledgement, catatan minimal. Tidak cascade-delete histori final.
- `d26_m1_attendance_audit`: append-only delta, actor/capacity/app_session, reason, versions, request_key, canonical payload hash, result receipt; UNIQUE(actor_id,request_key) dan UNIQUE(session_id,resulting_version).

Empat RPC kontrak: `d26_m1_attendance_capabilities`, `d26_m1_attendance_read`, `d26_m1_attendance_command`, `d26_m1_attendance_notice`. Signature/payload lengkap di schema/RPC §3–4. Public wrapper INVOKER; elevated helper hanya private dengan guard, fully qualified names/search_path kosong dan EXECUTE terbatas. RLS aktif, raw client grants ditutup. Helper internal audit/notice bukan public API.

Transaksi: lock event/create dan actor+request_key, table SHARE KRS/items untuk mencegah phantom pada mutasi draft/final, row locks guard/profile/app_session/assignment/offering/event lalu attendance/records terurut; referensi izin ikut distabilkan. Recheck setelah menunggu lock dan sebelum replay. Payload/key berbeda konflik; replay hanya app_session asal yang masih sah. Atomik record/version/audit/receipt/notice, gagal rollback. Strategi SHARE lock konservatif berisiko contention/deadlock dengan writer M2; harus diuji, bukan dianggap aman karena dokumen ini CLOSED.

Typed errors: 42501 unauthorized; PT409 version/roster/event/key/snapshot conflict; 22023 invalid input/transition; PGRST202/42883 unavailable backend. Timeout/5xx/uncertain outcome tidak ditampilkan sukses; read fresh lalu retry key sama.

## 6. Integrasi existing dan batas November

- KRS/payment/registration/assignment/event existing hanya dependensi. `m2_snapshot` mempunyai side effects sehingga tidak dipakai untuk read presensi/chat. Tidak menambah gate pembayaran atau finance/validator.
- Izin memakai workflow/gateway existing; tidak mengambil alih approval atau menyalin reason/attachment medis.
- Notifikasi memakai `m2_notifications`, kategori attendance dan key `d26m1-attendance:<session_uuid>:<student_uuid>:<version>`. Final untuk seluruh peserta; correction hanya peserta terdampak termasuk perubahan effectiveness. Lookup typed memeriksa recipient/period/session; read_at terpisah, resolver F-02 tetap.
- Chat own-data deterministik melalui attendance read, tanpa command/snapshot/sync; staff fallback bukan pencarian mahasiswa bebas. UI/dashboard memakai repository yang sama; Nilai/KHS/IPK tetap unavailable.
- November M1 tetap ACCEPTED WITH TEST EXCEPTIONS AT006/008/044/057. M2 Planning1–7 selesai implementasi; F01–06 historis CLOSED; F07/Planning8 PENDING, M2 belum ACCEPTED. CP1 tidak menghapus utang tersebut.

## 7. Hasil verifikasi dan risiko residual

| ID | Hasil closure |
| --- | --- |
| V01 | PASS baseline; bukti hash lama sah + HEAD/source delta closure cocok |
| V02 | PASS spesifikasi: 45 baris BR/FR/NFR dan 31 RTM identik roadmap; 31 AC lengkap |
| V03 | PASS konsistensi kontrak/role/integrasi, bukan keamanan runtime |
| V04 | PASS enam SELECT Cloud; body drift penuh/JWT caller belum dibuktikan |
| V05 | PASS rancangan 27 tes/fixture; eksekusi dan provisioning belum dilakukan |
| V06 | PASS terhadap sumber tersedia; Rev5 mandiri/ZIP penuh DEFERRED |
| V07 | PASS cakupan perubahan/review dokumen dan pemeriksaan pasca-edit |
| V08 | PASS proteksi Git lokal; kredensial historis/paparan/distribusi dan Strix DEFERRED |

Tidak ada FAIL kontrak tersisa. Tidak ada klaim seluruh tes/AC PASS atau keamanan 100%. Bukti terperinci, riwayat E01–E12, hasil Cloud dan hasil pasca-edit tercatat di verifikasi §7–8. Batas keamanan historis tetap berlaku walaupun aplikasi simulasi.

Sebelum distribusi: sanitasi USERS.md, .env/secret, .git, cache/build dan model lokal dari paket; nilai paparan, rotasi/nonaktifkan kredensial terdampak bila perlu dan tangani sesi. Salinan lokal dipertahankan, staged removal bukan penghapusan HEAD/history; jangan memakai `git archive HEAD` sebagai paket bersih. Rewrite history/rotasi memerlukan otorisasi terpisah. Strix belum memberikan hasil dan tidak ada scan aktif. Tidak diperlukan screenshot pengguna tambahan untuk enam SELECT yang telah berhasil.

## 8. Prasyarat, struktur dan pengujian CP2

Mulai hanya setelah instruksi baru. Target CP2 adalah **core lokal**: additive schema/constraint/index/guard, capabilities helper dan transaksi command/audit/receipt/notification termasuk approved-izin matching. Wrapper/read Cloud lengkap mengikuti CP3. Jangan mengedit 23 migrasi applied atau langsung apply Cloud.

Struktur rencana, **belum dibuat**:

```text
supabase/migrations/<timestamp_dari_CLI>_d26_m1_attendance_core.sql
tool/d26_m1_attendance_sql_test.ts
# CP3, bukan implementasi CP2 sekarang:
supabase/migrations/<timestamp_dari_CLI>_d26_m1_attendance_reads.sql
tool/d26_m1_attendance_cloud_probe.ts
# CP4+, hanya referensi arsitektur:
lib/features/attendance/{models,repository,controller,pages}
```

Nama selain kontrak objek adalah usulan; jangan mengarang timestamp migrasi. Reuse pola `tool/m2_permission_sql_test.ts`, `tool/f4_instructor_sql_test.ts`, guard `private.profile_session_valid()` dan existing session/notification schema. Ambil fixture lokal ephemeral A/B, dua kelas/scope, pengampu/PA/BAP, roster 51+, izin approved/pending/rejected/wrong owner/event, jam terkontrol dan snapshot baseline. Jangan memodifikasi Dante untuk negative tests.

CP2 requirement: FR 001–008,016–019,022; NFR 001–003,006,008. Wajib menyiapkan T01–T10,T14,T24 sesuai RTM: fresh install/upgrade, guard role/sesi, event eligibility, roster/50+batch, status/null, atomic finalize/rollback, request replay, concurrency, koreksi/alasan/audit, izin matching, raw-table denial, data preservation. Uji batas reason 2/3/500/501; expired/revoked replay; late KRS/assignment/event/izin interleaving; no-op/event-only correction; stale digest preview. T08 memerlukan dua koneksi nyata pada tahap integrasi; single-connection PGlite tidak meluluskannya. T11–T13,T15–T23,T25–T27 tetap gate sesuai CP terkait.

Sebelum setiap apply Cloud: otorisasi eksplisit, target/ref dan baseline segar, review diff body/DDL/GRANT, fingerprint before/after data protected, recovery non-destruktif, fixture/cleanup disepakati. Jika baseline berubah, rekonsiliasi delta tanpa mengulang seluruh audit. V04 snapshot CP1 sudah PASS, tetapi bukan izin apply atau bukti keadaan Cloud tidak akan berubah.

CP2 DoD: core local tests lulus, upgrade kompatibel, schema/grant review selesai, typed errors benar dan bukti aman tersedia. Jangan menandai public UI/Cloud attendance tersedia sebelum implementasi/applied verification. Hentikan pekerjaan chat CP1 setelah handover ini.

## 9. Daftar perubahan dan identitas kontrak

Perubahan CP1 yang harus ikut handover working tree:

- `.gitignore`: pulihkan `/USERS.md` dan komentar keamanan lokal.
- `project_progress.md`: ringkasan, prioritas N dan bagian S CLOSED dengan pengecualian.
- `docs/d26_m1_srs.md`, `docs/d26_m1_decisions.md`, `docs/d26_m1_schema_rpc.md`: kontrak v1 dibekukan, scope dan batas bukti dipertahankan.
- `docs/d26_m1_verification.md`: RTM, E01–E12, hasil Cloud/pasca-edit dan register closure.
- `docs/d26_m1_cp1_readonly.ps1`: opsi Checks untuk menghindari pengulangan, pelaporan exclusion manifest dan proteksi Git lokal.
- `docs/d26_m1_cp1_readonly.sql`: enam SELECT; komentar diperbarui untuk eksekusi oleh agen yang diotorisasi.
- `docs/d26_m1_cp1_handover.md`: dokumen ini.

Staged deletion `USERS.md` adalah tindakan pengguna sebelum closure dan dipertahankan; salinan lokal tidak dihapus. Dua dirty path printing bukan perubahan CP1 dan tidak dibersihkan. Tidak ada commit yang menyimpan closure ini; jangan mengandalkan HEAD saja saat berpindah chat atau mengekspor artefak.

SHA-256 berkas kontrak normatif saat closure (perubahan berikutnya harus dijelaskan melalui decision record):

| Artefak | SHA-256 |
| --- | --- |
| `docs/d26_m1_srs.md` | `8ab2ce10a52167fd279ed9c4e3c9402a5ad83584854ef14a175f681e85c6165a` |
| `docs/d26_m1_decisions.md` | `b62d782f5ef9807d074b5a5c233be4633534069b05def6b38bd7f64028005239` |
| `docs/d26_m1_schema_rpc.md` | `533c4699ad282ec06d4db4fcb2853f0e641a0bde4e24c397c235be4678aa97cd` |
