# D26-M1-CP1 — Audit baseline dan keputusan kontrak

Tanggal audit: 5 Desember 2026 WIB; penutupan: 9 Desember 2026. Status: **CP1 CLOSED — CONTRACT FROZEN** berdasarkan instruksi final pemilik yang menerima pengecualian teknis terdokumentasi. DEC-01–16 tetap berlaku; CP2 belum dimulai. [Verifikasi §8](d26_m1_verification.md#8-closure-final--9-desember-2026) adalah hasil resmi terbaru; [handover final](d26_m1_cp1_handover.md) menjadi titik masuk chat CP2. Catatan kronologis di bawah tentang AWAITING/FAIL/penundaan ignore adalah kondisi sebelum closure, bukan status aktif. Syarat lama seluruh pemeriksaan teknis harus PASS sebelum closure telah digantikan kebijakan final pemilik; AC runtime tidak diluluskan.

## 1. Baseline aktual dan delta

Workspace: `C:\Users\Marcell\Repositories\campus_app`. Branch: `marcell-works`. HEAD: `934a96d2c62689f0b552ac42fec3281cb0dd092d`, 1 Desember 2026 13:58:13 +07:00, `All users for simulation`. Commit sebelumnya `fc359d1` (1 Desember, perbaikan emulator), baseline koreksi November `2688098` (28 November).

Working tree sebelum CP1:

```text
 M third_party/printing/android/.gradle/9.6.1/fileHashes/fileHashes.lock
?? third_party/printing/pubspec.lock
```

Kedua perubahan pengguna dipertahankan. Tidak membaca isi binary lock dan tidak menormalkan lockfile tersebut.

| ID | Temuan / bukti | Klasifikasi dan keputusan |
| --- | --- | --- |
| DELTA-01 | Tujuh SHA-256 Lampiran 3 roadmap cocok byte-for-byte dengan file lokal: progress, pubspec YAML/lock, main, academic repository, dua file campus chat. | Baseline Flutter/domain November dapat dipakai. ZIP 29 November tidak tersedia untuk perbandingan seluruh arsip; tujuh hash bukan bukti identik seluruh ZIP. |
| DELTA-02 | `git diff 2688098..HEAD`: AGP 9.1.0 menjadi 9.1.1; Kotlin tetap 2.4.0. Wrapper 9.3.1; Java target 17. | Baseline toolchain lebih baru. Tidak downgrade/upgrade. Cache printing 9.6.1 bukan bukti versi Gradle root. Build saat ini NOT EXECUTED. |
| DELTA-03 | `USERS.md` tracked sejak HEAD; `.gitignore` menghapus `/USERS.md`. Inspeksi tanpa output nilai menemukan 11 assignment password nonkosong. | **Risiko tinggi distribusi/kredensial; blocker V08.** Tidak menyalin nilai, nama akun tambahan, atau hash password. Jangan membagikan repo/ZIP yang mengandung file ini. Sesuai instruksi finalisasi 9 Desember, bukti untrack dengan salinan lokal dipertahankan, ignore efektif, penilaian paparan/rotasi bila relevan dan gate distribusi wajib sebelum PASS V08. Agen hanya menyiapkan langkah; tidak rewrite history atau mengubah akun/Cloud. Remote/publikasi/validitas password belum diverifikasi. |
| DELTA-04 | Cache `.gradle` printing dan laporan build HTML tracked. Path dependency printing mempunyai perubahan lokal awal di atas. | Kebersihan distribusi/reproduksibilitas. Pertahankan source printing; cache bukan source. Tidak membersihkan file pengguna dalam CP1. |
| DELTA-05 | Tidak ada folder fitur attendance atau tabel bernama attendance/presensi pada public/private. Chat attendance memberi fallback jujur. | Gap domain baru; tidak membuka kembali fitur November sebagai defect. Pencarian nama tabel bukan pembuktian semua kemungkinan storage. |
| DELTA-06 | `m2_events` ber-ID `text`, tidak mempunyai `slot_id`; `m2_krs_items` tidak mempunyai enrollment ID/waktu masuk yang immutable. | Gunakan event ID dan snapshot tuple enrollment. Jangan mengarang UUID event, FK enrollment tunggal atau tanggal keikutsertaan. Kontrak di §4 dan schema/RPC. |
| DELTA-07 | Status §R November lebih baru daripada sebagian paragraf ringkasan lama (izin memori, chat belum terintegrasi). | Source `AuthGate`, repository Cloud dan §R menjadi baseline aktif. Tidak menggunakan uraian historis untuk membangun ulang izin/chat. |
| DELTA-08 | Dua percobaan read-only `Strix.list_repositories(search=campus)` meminta autentikasi ulang dan tidak mengembalikan inventaris. | **Strix review tidak tersedia pada sesi ini**. Tidak memulai scan/chat/retest atau mengklaim Strix PASS. Review kontrol CP1 dilakukan statis dan melalui metadata Supabase. |

## 2. Audit source dan batas integrasi

| Area | Bukti source | Kesimpulan untuk presensi |
| --- | --- | --- |
| Startup/DI | `lib/main.dart`, `AuthGate`, `_AuthGateState`, `_permissions`, `_campusChat` | Repository Cloud diinject setelah Auth. Tambahkan AttendanceRepository dalam pola yang sama pada CP4; bukan global singleton data pengguna. |
| Sesi | `lib/data/account_operation.dart`, `SupabaseAuthService`; migrasi `20261030080557_student_profiles.sql`, `private.profile_session_valid()` | Guard user/session/generation, app_sessions revoked/expiry dan profile enabled. Masa absolut 30 menit berasal dari Auth session. Helper pemeriksaan bukan bukti uji JWT nyata. |
| Akademik/pembayaran/KRS | `lib/features/academic/academic_repository.dart`; migrasi `20261117054431_m2_academic_workflow.sql` dan F-02 | `m2_snapshot` dapat menjalankan sinkronisasi/mutasi. Jangan dipakai untuk read presensi/chat. KRS/items PK komposit, FK registration, status approved merupakan sumber roster. Tidak menambah gate finansial presensi. |
| Jadwal | `20261128054018_m2_event_visibility.sql`, `m2_schedule`, `academic_schedule.dart` | Tabel event raw ditutup; published_at <= server_now, masking realisasi dan own approved KRS. RPC jadwal existing khusus mahasiswa; jangan memakainya untuk membuat scope dosen palsu. Buat projection attendance yang guarded. |
| Assignment | `20261126132050_m2_class_permissions.sql`, F-04 `20261128150000_f4_demo_instructor_bindings.sql` | Instructor per offering, advisor per student+period, monitor per program+campus; active + profile role/enabled wajib. Label lecturer pada offering bukan otorisasi. |
| Izin | `permission_repository.dart`, `permission_page.dart`, migrasi class_permissions/evidence/event_visibility | PA → pengampu → approved; BAP monitor. Request owner+event dan status approved saja menjadi referensi I; tidak menyalin reason/attachment. Gateway `permission-file` tetap terpisah. |
| Notifikasi | `academic_notification.dart`, `m2_notifications`, `read_notification` | Typed recipient/period lookup existing dan resolver dua key F-02 dipertahankan. `m2_notifications` mempunyai FK registration dan unique(user,period,event_key), bukan tabel notifikasi izin. |
| Chat | `campus_chat_repository.dart`, `campus_chat_answers.dart`, `chat_controller.dart` | Attendance belum memuat data domain. Jalur siakadOnly deterministik; AccountOperation dan freshness dipertahankan. Staff fallback tidak menjadi pencarian mahasiswa bebas. |
| Navigasi | `dashboard_page.dart`, `academic_page.dart`, `main.dart` | Mahasiswa melalui Nilai & Presensi dan dashboard; staf melalui entry point capability baru dalam shell existing. Jangan mensyaratkan finance/validator untuk membuka kelas pengampu. |
| UI/dependency | `pubspec.yaml`, lock, `third_party/printing/LOCAL_CHANGES.md` | Dart constraint ^3.13.3, material_ui 1.11.1, supabase_flutter 2.18.3, printing lokal 5.15.1. Flutter 3.50.1 adalah baseline dokumentasi; executable terpasang/JDK aktual belum diukur. Tidak menambah dependency. |
| Tests | `test/m2_krs_state_test.dart`, `m2_notification_test.dart`, `permission_cloud_ui_test.dart`, `siakad_chat_test.dart`; `tool/m2_permission_sql_test.ts`, `f4_instructor_sql_test.ts` | Fixture SQL in-memory dan fake repository tersedia. Tidak menjadi bukti caller Cloud atau concurrency nyata. Tidak dijalankan dalam CP1. |

## 3. Supabase — inspeksi terpisah, baca-saja

Target dikonfirmasi lewat plugin `list_projects` dan konfigurasi source: **campus-app / taqmosufhapstehgeonz**, ap-southeast-1, ACTIVE_HEALTHY, PostgreSQL 17.11.0.003. Target ini adalah proyek demo existing; tidak membuat branch/fixture Cloud.

Snapshot agregat 5 Desember 2026 **17:59:55 WIB** (`2026-12-05T10:59:55.009319Z`): 10 Auth users, 10 profiles, satu mahasiswa, dua registrations, KRS 2026-1 approved **7 mata kuliah/19 SKS**, tujuh mapping pengampu aktif/tujuh pengampu berbeda, satu assignment PA aktif, satu monitor aktif. Satu invoice/satu alokasi **Rp17.500.000**, nol equivalences, nol permission requests, nol demo_now override. Tidak menampilkan data akun atau kredensial.

Untuk offering KRS approved: 98 event class published/noncancelled, 70 sudah berakhir pada waktu inspeksi; 7 UTS sudah berakhir dan 7 UAS belum. Ini jumlah jadwal, **bukan histori hadir/alpa**. Angka waktu akan berubah; verifikasi berikutnya tidak harus menghasilkan ended=70.

23 nama/versi migrasi lokal cocok ledger Cloud, dari `20261030080557_student_profiles` sampai `20261128160000_f5_chat_profile_context`. Tidak ada migrasi Desember. Digest ledger/body remote (MD5, penanda drift bukan bukti kriptografis keamanan): `855f7af000f7a4c1b2d6e8a8996f7e3d`. Nama/versi cocok **tidak** membuktikan seluruh body/schema/GRANT remote identik source; pembandingan menyeluruh tetap gerbang CP3.

Metadata kontrol yang diperiksa:

- RLS aktif pada tiga tabel assignment, `m2_events`, `m2_krs`, `m2_krs_items`, `m2_permission_requests`, `m2_notifications`.
- Anon tidak mempunyai SELECT pada delapan tabel tersebut. Authenticated tidak mempunyai INSERT/UPDATE/DELETE; SELECT raw assignments dan event juga ditolak oleh table grant.
- Fungsi public schedule/permission command/chat profile adalah INVOKER; helper private elevated yang diperiksa mempunyai search_path kosong dan anon EXECUTE=false. Helper session memakai app_sessions dan profiles, tidak memakai user_metadata sebagai sumber role.
- Seluruh pengampu aktif mempunyai profile lecturer enabled; tidak mempunyai hak staf global. PA/monitor aktif sesuai role/enabled.
- Tidak ada request mutasi, caller HTTP, role impersonation, security probe, advisor scan, atau penulisan SQL dalam CP1. Metadata administrator **bukan** PASS RLS/IDOR/runtime.

Fingerprint terbatas data KRS/items/payments/instructor assignment: `cb527fb688c087d9d07f28b54278e266` (MD5 gabungan JSON terurut). Ini checkpoint awal, bukan klaim seluruh data/UUID tidak berubah melalui pembandingan sebelum-sesudah. CP2/CP3 harus menambah manifest aman seluruh domain terlindungi sebelum mutasi yang diotorisasi.

## 4. Keputusan kontrak yang dibekukan

BR-01–BR-14 dalam [SRS](d26_m1_srs.md) berlaku penuh. Penajaman berikut menghilangkan pilihan implementasi yang ambigu.

| Keputusan | Ketentuan CP1 |
| --- | --- |
| DEC-01 Unit, slot dan waktu | Satu `m2_events.id` text = satu sesi; bukan meeting number. Label slot memakai waktu mulai–akhir WIB dan konteks event; jenis Teori/Praktikum hanya jika sumber membuktikannya. Tidak menebak relasi m2_slots dari urutan. Dua event ber-meeting sama tetap dua sesi. Create/save/refresh saat now >= starts_at; final/correct saat now >= ends_at, published_at <= now, kind=class, noncancelled. Batas tepat starts/ends inklusif. |
| DEC-02 Roster | Server mengambil approved KRS join items/offering/period. Snapshot tuple `(student_id,period_id,offering_id,krs_version)` + count/digest sorted. Null baru, tidak default H/A. Zero roster tidak boleh membuat/finalkan sesi. Save/final membandingkan digest; drift konflik, tidak auto-merge. |
| DEC-03 Refresh draft | Aksi eksplisit setelah preview diff; current version dan event revision wajib. Pertahankan status peserta yang masih sah, tambahkan peserta baru null, keluarkan yang tidak sah dari draft dengan audit delta. I yang referensinya tidak sah harus diperbaiki eksplisit, bukan diam-diam diganti. Seluruh perubahan atomic; final roster tidak di-refresh. |
| DEC-04 Final roster/histori | Snapshot roster final immutable. Perubahan KRS sesudah final tidak menghapus histori own attendance yang sudah sah. Peserta baru tidak otomatis ditambahkan ke final lama; coverage menandai eligibility historis belum diketahui. Perubahan keanggotaan final di luar scope, bukan backfill. |
| DEC-05 Final dan koreksi | Final memerlukan semua peserta eksplisit dan confirm_held=true. Correct tetap final, alasan trimmed 3–500 karakter Unicode, current version, current assignment dan event revision. S memerlukan alasan ringkas 3–500 karakter, tanpa diagnosis/berkas medis. Koreksi tidak menghapus audit. Final bukan isian editable biasa. |
| DEC-06 Izin | I memakai request approved owner+event tepat, versi referensi direkam. Approved setelah final A memunculkan needs_review per catatan; H/I/S lain tidak otomatis diubah. Review eksplisit boleh mengubah A→I atau mempertahankan A dengan alasan; simpan reviewed permission id/version agar review yang sama tidak terus muncul. Jika izin sudah approved sebelum final dan pengampu tetap memilih A, acknowledgement dan alasan eksplisit disimpan pada draft sebelum final; tidak diakui otomatis. I tetap mensyaratkan referensi approved, bukan acknowledgement saja. |
| DEC-07 Perubahan event | Event stale membuat semua record sesi perlu review; cancelled/unpublished menjadi tidak berlaku dan tidak efektif. Koreksi pada event cancelled/unpublished ditolak; histori disimpan. Setelah event kembali eligible, correct harus mengonfirmasi revision dan seluruh roster final tetap sah, bukan silent accept. Perubahan identitas offering/period/kind tidak boleh diterima lewat koreksi; perlu keputusan scope terpisah. |
| DEC-08 Privasi histori | Histori mahasiswa/monitor menggunakan snapshot yang dahulu sah. Saat unpublished jangan bocorkan current plan/realization/room/time tersembunyi; hanya flag review minimal. Presensi tidak membawa realization/attachment medis ke DTO. Pengampu yang assignment-nya dicabut kehilangan akses, termasuk replay. |
| DEC-09 Rumus | D=H+I+S+A pada final efektif per mahasiswa/periode/filter. `attendance_percent=100*H/D`; D=0 → null. Server membulatkan presentasi dua desimal, counts tetap integer exact. Draft, null, cancelled, unpublished, revision/izin perlu review dikeluarkan. Review izin hanya mengeluarkan record terdampak, bukan seluruh kelas. |
| DEC-10 Coverage | `effective_final_count / scheduled_elapsed_count` terpisah dari hadir%. scheduled_elapsed_count adalah union event published/noncancelled/ended dari offering approved saat baca dan offering snapshot final milik pembaca; satu event dihitung sekali. Jumlah ini konteks jadwal, bukan kewajiban individual sejak masuk. Untuk event tanpa snapshot roster, tampilkan eligibility unknown; jangan menyebutnya Alpa. Jika denominator nol, coverage percent null. Jelaskan count final/nonfinal/review/cancelled/ineligible secara terpisah tanpa memaksa semuanya menjumlah denominator. |
| DEC-11 Assignment | Sahkan reuse semantik assignment izin sebagai scope presensi: pengampu aktif per offering boleh command; PA aktif per student+period dan BAP aktif per program+campus hanya monitoring. Tidak mengubah baris assignment, role, UUID atau private.m2_staff. Kapasitas ganda dipilih eksplisit dan dievaluasi server per request. |
| DEC-12 Final-effective | status final; snapshot record dimiliki peserta; event identity cocok, class, terpublikasi dan tidak cancelled; revision telah direview; waktu akhir sudah lewat; I reference valid; A tidak mempunyai approved permission yang belum diakui. Waktu semester berakhir sendiri tidak menghilangkan histori. Tidak membutuhkan pembayaran baru atau role pengampu lama tetap aktif untuk membaca hasil yang sah. |
| DEC-13 Notification | `category=attendance`; key `d26m1-attendance:<session_uuid>:<student_uuid>:<version>` dalam unique existing. Final satu notice per peserta; correct hanya peserta dengan perubahan catatan/referensi/review effectiveness. Perubahan revision yang memulihkan seluruh sesi memberi notice semua record terdampak. Judul/body generik; lookup berdasarkan notification UUID dan hak terkini. |
| DEC-14 Replay | Request UUID per aktor, action/session/event/body+expected version masuk canonical payload hash. Perubahan payload membutuhkan key baru. Scope, sesi Auth dan profile diperiksa sebelum receipt; replay hanya pada app session asal yang masih sah, tidak boleh memulihkan response sesi lama setelah login baru. Konflik versi berbeda key ditolak. Receipt lama hanya ack versi transaksi lama, bukan fresh view. |
| DEC-15 Batas baca | Default/max page 50, max batch 50, min 1. Cursor stabil terikat actor/capacity/period/filter dan snapshot version. Filter/cursor diubah atau scope dicabut tidak boleh memperluas hasil. Final selalu memeriksa semua roster, termasuk halaman belum dibuka. Ringkasan dihitung server atas semua baris authorized, bukan halaman saat ini. |
| DEC-16 Arsitektur | Domain `lib/features/attendance/`, immutable DTO, repository Supabase injected dari AuthGate, controller/stateful existing. Tiga tabel private, empat public RPC terkontrol. Tidak ada backend, bucket, Edge Function, timer global, state framework atau model AI baru. |

Contoh oracle: H=3,I=1,S=0,A=0 → D=4, hadir=75%; jika enam event elapsed, coverage=4/6 (66,67%), bukan “75% kehadiran semester”. Jika satu A mendapat izin baru belum direview, A itu tidak masuk D; flag review tetap tampil. Jika semua record belum efektif, persentase null, bukan 0%.

Worklist default hanya event class published/noncancelled yang sudah started pada offering assigned. Filter review boleh mengembalikan snapshot sesi yang sebelumnya sah tetapi sekarang cancelled/unpublished dengan flag minimal dan tanpa detail event tersembunyi; tidak menawarkan command pada sesi tersebut. Event future tanpa sesi tidak ditampilkan sebagai pekerjaan presensi. Ini membedakan pekerjaan eligible dari histori yang memerlukan penjelasan.

## 5. SRS, sumber dan status bukti

- SRS asli Revisi 4 tersedia di Desktop/Progression of Academic Information FASILKOM/Novermber Milestone/`M2 November 2026 Realisation Data and Student Schedule.txt`. Bagian kondisi/scope, KRS/jadwal, akses dan NFR terkait ditinjau. Realisasi ≠ presensi, nilai/presensi resmi di luar November, waktu fixture lama tidak menggantikan keputusan server clock mutakhir.
- `Final_Comprehensive_SRS_Audit_M2_20261128.md` tersedia di Desktop; §8 memuat FR-REG/PAY/NOT/CAL/IZN/CHAT dan NFR, §1/5 memberi batas Git historis. FR-IZN-10, FR-CHAT-03/05/07/08/09 dan NFR privasi/sesi/integritas dipertahankan.
- File mandiri `Audit_SRS_M2_Revisi5_20261128.md`, `SRS_M2_Revisi4.txt` dengan nama persis roadmap, Rev1–3, dan ZIP 29 November tidak ditemukan pada lokasi referensi yang ditelusuri. Rev4 tersedia dengan nama lain; Rev5 memakai matriks audit final + docs operasional + source. **Tidak mengklaim audit kata-per-kata seluruh Rev5 mandiri.** Tidak menjadikan keberadaan Planning8_Tracker.xlsx sebagai bukti eksekusi.
- Referensi resmi Supabase yang dibaca 5 Desember: [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security.md), [functions](https://supabase.com/docs/guides/database/functions.md), [changelog](https://supabase.com/changelog.md). GRANT dan RLS sama-sama dibutuhkan; elevated helper memerlukan guard dan EXECUTE terbatas. Tidak ada kebutuhan CP1 untuk perubahan SDK Kotlin/Swift atau Storage alpha.

## 6. Risiko, blocker dan handover

| Risiko / batas | Dampak / gerbang |
| --- | --- |
| USERS.md / kredensial dalam histori | Instruksi final mengotorisasi pemulihan /USERS.md pada .gitignore; file tetap lokal dan tidak tracked pada index. History/HEAD masih memuat kredensial lama. Penilaian paparan, rotasi bila relevan dan sanitasi paket tetap wajib sebelum distribusi, DEFERRED dari closure kontrak. Tidak membaca/mencetak nilai rahasia, publish, rewrite history atau mengubah akun. |
| Strix tidak mengembalikan data setelah autentikasi | DEFERRED: percobaan sebelumnya tidak menghasilkan review; tidak mengulang autentikasi atau menjalankan scan aktif. Closure memakai review statis + metadata sesuai kebijakan final, bukan klaim Strix PASS. |
| Rev5 mandiri/ZIP penuh belum tersedia | DEFERRED: basis yang benar-benar tersedia adalah Rev4 bernama lain + matriks audit final + source. Closure menerima batas ini; jangan mengklaim perbandingan penuh Rev5/ZIP. Jika sumber baru diterima, rekonsiliasi perubahan melalui decision record. |
| Hanya satu mahasiswa, nol izin tersimpan | Fixture B, izin approved/pending/rejected, multi-scope dan dataset 51+ harus dibuat terisolasi nanti. Tidak membuat fixture atau mengubah Dante sekarang. |
| Toolchain lebih baru; runtime belum diuji | Build/analyzer/suite dan caller probes hanya dianggap PASS setelah output pengguna. Tidak wajib menjalankan tes fitur yang belum dibuat pada CP1. |
| Tidak ada waktu masuk roster/slot FK | Coverage diberi label konteks jadwal; snapshot enrollment dan event ID mencegah asumsi histori. |
| Race KRS/assignment/event terhadap final | Kontrak locking dan recheck pada schema/RPC wajib dibuktikan CP2/CP3; lock sesi attendance saja tidak cukup. |
| HTTP/dua koneksi/fixture belum tersedia | Gerbang CP3/CP8 belum siap; PGlite tidak menggantikan bukti role Auth nyata. |

CP1 telah CLOSED pada lingkup kontrak sesuai hasil final verifikasi §8. V04 enam kelompok SELECT telah dieksekusi dan cocok pada 9 Desember 2026 pukul 21:42 WIB. Pemeriksaan runtime/full-body drift dan keamanan residual tetap gerbang implementasi/distribusi, tidak dinyatakan PASS. CP2 memerlukan instruksi terpisah; tidak ada migrasi dibuat pada CP1.

**Pembaruan DELTA-03 berdasarkan E09, 9 Desember 2026:** kondisi tracked/ignore pada tabel delta adalah temuan sebelum mitigasi. Kini mitigasi lokal PASS berdasarkan screenshot pengguna; remediasi keamanan residual ditunda atas instruksi pemilik terbaru. Pengecualian ini menggantikan kewajiban remediasi residual sebagai blocker CP1 pada catatan sebelumnya; tidak mengubah kontrak presensi atau menyatakan seluruh V08 PASS. V04 dan review kontrak/batas bukti masih pending.

## 7. Manifest sumber

**Review finalisasi CP1, 5 Desember 2026:** source wiring/assignment/publication/notifikasi ditinjau kembali; inspeksi metadata Cloud pukul 18:20:39 WIB masih menunjukkan 23 migrasi, satu mahasiswa, tujuh pengampu, satu PA/monitor, nol izin dan nol tabel attendance/presensi. Ini bukti agen baca-saja, bukan hasil V01–V08 pengguna. Screenshot yang dikirim pengguna berisi roadmap CP1–CP8, bukan log verifikasi.

**Rekonsiliasi lanjutan, 9 Desember 2026:** delapan screenshot terminal pengguna yang kemudian diterima tercatat sebagai E01–E08 pada verifikasi §7. V01 PASS untuk baseline 5 Desember: 37 baris manifest dikurangi satu hash progress pra-edit yang sengaja dikecualikan menghasilkan 36 file dibandingkan, tanpa mismatch. Hitungan V02 dan scope/whitespace V07 sesuai; bagian review masih pending. V04 belum memiliki hasil SQL pengguna. V08 FAIL sampai mitigasi terbukti; gate diperketat sesuai instruksi pengguna, bukan perubahan kontrak presensi. CP1 tetap AWAITING USER VERIFICATION; CP2 belum dimulai.

Koreksi dokumentasi terbatas: kontrak `instructor_roster` kini menjelaskan preview diff/digest sebelum `refresh_draft`, agar persetujuan tidak mencakup roster yang berubah setelah preview. Koreksi batch final menegaskan late-izin peserta lain tetap needs_review; event-review tanpa perubahan status boleh memakai entries kosong. Ini menutup celah spesifikasi DEC-03/06/09 dan batch >50; tidak mengubah scope/FR/AC atau source November. Dibawa ke review V03, bukan dianggap disetujui hanya dari tulisan agen.

Dua skrip read-only di `docs/d26_m1_cp1_readonly.ps1` dan `.sql` kini dapat dijalankan agen sesuai otorisasi final. Closure menjalankan hanya V07/V08 pasca-perubahan, menggunakan ulang bukti V01/V02 yang sah, serta mengeksekusi enam SELECT Cloud. Riwayat bukti ada di verifikasi §6–7; status resmi CLOSED dan pengecualian ada di §8.

Manifest SHA-256 berikut dibuat dari berkas sebelum perubahan progress CP1. Hash adalah identitas source, bukan hasil tes. File secret/cache tidak dimasukkan.

| Path | SHA-256 |
| --- | --- |
| project_progress.md | 0c78d98fd488cd8934757467429eef462d7f42dce617df8307f26e61495cd4f7 |
| pubspec.yaml | 49c401d6dbc4213b99fc49179679b573fa6cdeb3c0c580a047b0fbccf5ee6b3f |
| pubspec.lock | 5b07bf92cad6cb6e764975a17bc1c20ebbad9fb3fab4d034e510935174d43e5a |
| lib/main.dart | 5e28bbbf522d6570537f12aace43aa846aaff21572228bd2d77f36042ed4de67 |
| lib/data/account_operation.dart | 37ceb6030762b2a09e3c4a9c5d1ba982d0e6b28ab7638b06602387558391ffcb |
| lib/features/academic/academic_repository.dart | bfe735bc7f853022433ecc3c5ee17d7ad2bc12390301ad67616df1478dd6828f |
| lib/features/academic/academic_notification.dart | 046921927fd5412bfb1a347a286a0396b3212f118f6550bbfcd4e291d2b26eba |
| lib/features/leave/permission_repository.dart | 8f5876fcd62a98949c6343398c27c40bea8228f7eb1753892323c06adb6be197 |
| lib/features/chatbot/campus_chat_answers.dart | d68b007a22494c62a107a7c39947dbf3db760e8a98cbca932668b771f1c33930 |
| lib/features/chatbot/campus_chat_repository.dart | a64d51eff55dfa46f593e842b17252aa6c31854667513b983f1f37660758d482 |
| android/settings.gradle.kts | c83de861ffa4f0ba8f833426ca3256641b4d3fb54e5ddf91b3306e4c5db4f819 |
| android/gradle/wrapper/gradle-wrapper.properties | 594a00250ef7a36609a01f3263bf5ed63963afaf9ca9f82f2cd1de0f6f056383 |
| android/app/build.gradle.kts | 87b1a22011225b5fa0bbec4a3b1f79e93d86e51e37589657f29e0bb12ed3e32f |
| third_party/printing/LOCAL_CHANGES.md | 335e2ede63bf439f254c7359ba0e237c25b54f2c02cc9e3e7e48e2bc2a8b906f |
| supabase/migrations/20261030080557_student_profiles.sql | a1f485b33f3869d224c87ef461acacba573b7cda4bf012e6a56bfa556b23abc3 |
| supabase/migrations/20261031082535_session_rpc_boundaries.sql | 59a21978ed9bd5f290976d40ac3c0d49042916c32f617d62f32830e045f6e780 |
| supabase/migrations/20261101020002_student_biodata_sections.sql | 3c7f2f12f5d248f417111fbe9cbdbcb88ffac83e223664934c0fd2d5872f15d6 |
| supabase/migrations/20261102071019_password_reset_otp.sql | 6c0f0f5b66e345a5f47a879f18846b5c025af819b4e96b8437913ca1f2523a0e |
| supabase/migrations/20261109204541_m1_biodata_profile_transaction.sql | 3176842fe5bdcfd01d7ebd1ab7ddd779a5f321818e79f942a3b186f349fe6226 |
| supabase/migrations/20261110032150_m1_biodata_conflict_http409.sql | 6a7324617da751024141d183e0b7644dcdd4142bb76833d7d3c02baabf461ec9 |
| supabase/migrations/20261110033954_m1_private_file_gateway.sql | 21f85491250c81c047d1f4ef93ff38d9be694b28bb175de78c855013b77ad619 |
| supabase/migrations/20261117054431_m2_academic_workflow.sql | 34939b6f6e38ca9d19872da1e2c1d77472fd0ad06ec1fa4dd88901c29cba9e4a |
| supabase/migrations/20261117054456_m2_demo_seed_helper.sql | cf02ecaf77ec80b8e808df14577272f8971b49098843c81c8f2a42bd6390961c |
| supabase/migrations/20261117054854_m2_query_indexes.sql | 82e0c3e99428f857a176564637067bf11405bfb490da66141854c3ccfac4492a |
| supabase/migrations/20261117105927_m2_staff_context.sql | 88e185244c0ed58f4ba441e4438b38ca3ee238a58176409402265ac1b030171a |
| supabase/migrations/20261117111936_m2_demo_staff_email_guard.sql | 15de5b8e1fcdc2a38b61865e8c86d910b3e6c5671846d1555cc5ea931ca2e7a6 |
| supabase/migrations/20261118033204_m2_staff_short_nip.sql | e4afea484e81d2973610a8fd2a3e5c09217752466e32193a18f2aec92997b714 |
| supabase/migrations/20261122081130_m2_server_clock.sql | 19151f3ccbf8d7103df8fa73a6040680fe4c9751338ced4fa147f2024d0a5502 |
| supabase/migrations/20261124161345_m2_reference_catalog.sql | 5548de0478ad1e41fdb91a741a7e870dc839ec66e4b613a888b7ca07713a958a |
| supabase/migrations/20261126132050_m2_class_permissions.sql | 82534a75e9bb0d372ee9e12046262182ae9daede20eaf9ea6c31c9ae7d93382c |
| supabase/migrations/20261127002839_m2_permission_evidence.sql | b231252c158b9ad04fa34b8f31e5f12d271aa39e99549c2e0262e96dd3bc834a |
| supabase/migrations/20261127061337_m2_bap_demo_login.sql | 2ac9a89b1c915b81a5dbb420ddc4f95d7772a97d815ef641704e6d07415b4178 |
| supabase/migrations/20261127132940_m2_permission_login_resolver.sql | ebf647ae1c7207bffc3602b7bf2165223014366a0e04a03f1478816c0b4de480 |
| supabase/migrations/20261128054018_m2_event_visibility.sql | 8b81c367ce16275f535669647b3628fdbf62b00998fe5964476443208e970dcd |
| supabase/migrations/20261128130900_m2_payment_registration_window.sql | 06f49186cc1689eda09cb872f30d8ea05fc6323d70038fd036e3be797de25b1c |
| supabase/migrations/20261128150000_f4_demo_instructor_bindings.sql | 8bed70d3884761ee4b46ffcf0c56cf84eee0594485cce8ed157f6bcaa6cbdfa2 |
| supabase/migrations/20261128160000_f5_chat_profile_context.sql | d24734b147ed90b3c8c484a07193ee3994469fc2f252b8a7ebfe9c5bf88b9b2a |


## Catatan kompatibilitas D26-M1, 11 Desember 2026 (R07)

Status: **keputusan implementasi untuk ditinjau pemilik / auditor**, bukan perubahan
retroaktif terhadap kontrak CP1 yang dibekukan. DEC-13 secara historis menuliskan
`d26m1-attendance:<session>:<recipient>:<version>`. Implementasi Cloud saat ini
menulis `d26-attendance:<session>:<version>`; keunikan penerima ditentukan oleh
constraint `UNIQUE(user_id,period_id,event_key)`, bukan embedded UUID pada key.

Pilihan kompatibilitas yang disarankan: **pertahankan producer dan resolver
notifikasi yang sudah aktif** agar riwayat notifikasi lama dan deduplikasi tidak
berubah. Setelah ditinjau pemilik, catat sebagai deviasi DEC-13 yang disetujui,
atau gunakan migrasi forward-fix khusus dan uji kompatibilitas jika disyaratkan
mengubah format. Jangan edit migration 9 dan 11 Desember yang sudah applied.

Snapshot hash patch awal di `patch_manifest.json` adalah artefak historis. Identitas
file terbaru dicatat terpisah dalam `patch_manifest_final_20261211.json`, bukan
mengganti digest historis atau menyamakan source lokal dengan Cloud tanpa bukti.

## Addendum Tahap A, kebijakan USERS.md dan notifikasi, 11 Desember 2026

**Prioritas aturan terbaru:** `USERS.md` tetap dipertahankan dan dilacak dalam Git sebagai dokumentasi pengguna simulasi akademik. Instruksi historis untuk hanya menyimpan lokal/tidak melacak `USERS.md` tidak berlaku untuk snapshot ini. `users-sanitization.md` bukan pengganti. Tidak ada klaim password sudah dihapus, dinonaktifkan, atau dirotasi; status aktif memerlukan bukti terpisah.

**Risiko yang diketahui:** jika kata sandi yang tertera dapat digunakan pada Cloud dan repository dipublikasikan, orang lain dapat mengakses akun simulasi. Keputusan dokumentasi tidak menghapus risiko itu, tidak pula menjadikan NFR privasi otomatis PASS. Evaluasi risiko ini terpisah dari bukti implementasi presensi.

**Keputusan rekayasa kompatibilitas notifikasi:** pertahankan producer/resolver namespace aktif `d26-attendance:<session>:<version>` sementara ini, sebab indeks unik `(user_id, period_id, event_key)` sudah membatasi per penerima dan perubahan namespace dapat mengganggu notifikasi historis. Tidak menjalankan migrasi ulang atau rewrite notice. **Penerimaan formal deviasi dari literal BR-12/DEC-13 tetap membutuhkan persetujuan auditor SRS**, sehingga tidak diklaim CLOSED oleh edit dokumen ini.

Pembaruan manifest menggunakan hash aktual source lokal sesudah format/perbaikan. Perubahan hash historis pada `patch_manifest.json` atau migrasi yang telah diterapkan **dilarang**. Semua evidence testing tetap dibedakan dari pembuktian Stage A (dokumentasi saja).
