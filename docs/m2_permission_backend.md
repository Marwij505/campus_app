> **STATUS PEMBACAAN (F-06 / 28 November 2026): CATATAN IMPLEMENTASI HISTORIS.** Baca [panduan Izin Online Cloud aktif](izin_online.md) dan [panduan operasional SRS Revisi 5](m2_rev5_operasional_aktif.md) sebelum menjalankan tes. Entri bertanggal lebih awal yang menyebut `112233`, BAP memutuskan, pengampu hanya CSF101, atau migrasi 16/17/19 adalah **checkpoint pada waktunya**, bukan keadaan Cloud sekarang. Per 28 November, login BAP aktif adalah **`bap-demo-1`**; **7 pengampu** sudah terpetakan, serta 23 migrasi sampai F-05. Pengujian langsung aplikasi tetap Planning 8. Riwayat di bawah tidak dihapus.

---

# Planning 6 — Surat Izin Online Cloud

## Resolver pengampu terselesaikan — 27 November 2026

- Migrasi Cloud **`20261127132940_m2_permission_login_resolver.sql`** sudah diterapkan.
  File CLI `20261127062406` diganti nama sesuai versi Cloud, hash isi identik; tanpa repair.
  Percobaan deployment sebelumnya tertahan review otomatis karena kuota (tidak dieksekusi);
  deployment dilanjutkan setelah pengguna meminta melanjutkan dan alat kembali tersedia.
- `private.m2_resolve_login` mengenali staf berdasarkan izin staf lama atau penugasan PA,
  pengampu, BAP yang aktif dan sesuai role, selaras dengan `m2_staff_identity`. Pengguna
  disabled/tanpa penugasan tidak memperoleh jalur login baru. Tidak menambah hak staf Andika.
- Alias `bap-demo-1` tidak bisa tertutupi oleh NIM mahasiswa dan mensyaratkan role BAP serta
  email delivery false. Pemetaan identitas tetap milik Yanto; UUID/password tidak disentuh.
- Validasi minimum sebelum deployment: rehearsal transaksi DDL dengan rollback berhasil,
  pemetaan empat akun serta hak eksekusi diperiksa. Sesudah deployment: Andika 0314119001,
  Herman 0221028503, Yanto bap-demo-1, dan Dante 20240801001 resolve ke Auth masing-masing;
  login lama 112233 tidak dikenali. Andika tetap memiliki nol izin pada `private.m2_staff`.
- Resolver public/private tidak executable anon/authenticated; service_role gateway tetap
  diizinkan. RLS dan gateway/password/session validation tidak berubah. Fingerprint 22 tabel
  profil, akademik, keuangan, izin dan pemetaan privat identik sebelum/sesudah deployment
  (`9f0f4862a5b324ec86b2d40c191b70e0`). Tidak ada data operasional ditulis.
- Tes terminal baru untuk pengguna: `tool/m2_login_resolver_sql_test.ts` (18 assertion,
  PGlite in-memory, tidak terhubung Cloud); belum dijalankan agen. Pengujian login HTTP nyata
  dan workflow multi-akun masih Planning 8. Temuan blocker resolver di bagian historis
  berikut sudah terselesaikan secara implementasi/SQL Cloud, bukan bukti login UI.

## Koreksi checkpoint login — 27 November 2026

- Atas instruksi pengguna, ID login Yanto berubah dari `112233` ke **`bap-demo-1`**.
  UUID akun, password, peran, email dummy guard, dan seluruh relasi tetap.
  Migrasi `20261127061337_m2_bap_demo_login.sql` aktif; rename file CLI ke versi Cloud
  mempertahankan hash isi. Tidak memakai migration repair atau menjalankan ulang seed.
- `login-with-nim` kini v4 ACTIVE, source Cloud identik dengan lokal. Satu pengecualian
  alias pada validasi input; autentikasi password, rate limit, resolver, dan sesi tidak diubah.
  Flutter menerima alias hanya pada profil BAP; pilihan pemulihan Mode Demo ikut diperbarui.
  Seed staf hanya diselaraskan di source untuk penggunaan berikutnya, tidak dieksekusi.
- Validasi minimum: migrasi direhearsal dengan rollback sebelum diterapkan; 21 tabel
  terlindungi mempunyai fingerprint identik sebelum/sesudah. Resolver ID lama menghasilkan
  null, ID baru mengarah ke akun yang sama, email delivery tetap false. Pengguna authenticated
  tetap tidak bisa memanggil resolver privat atau menulis tabel identitas langsung.
- Temuan terbuka: resolver NIDN **Andika 0314119001 menghasilkan null**. Penugasan pengampu
  tersedia, tetapi resolver masih mensyaratkan `private.m2_staff`, sementara Andika memang
  hanya diberi hak pengampu. Ini blocker login yang belum diperbaiki oleh patch alias Yanto;
  tidak boleh menyatakan login seluruh aktor atau workflow end-to-end telah lulus.
- Pengujian terminal berikut oleh pengguna: `flutter analyze`,
  `flutter test test/supabase_auth_test.dart test/password_reset_widget_test.dart`,
  `deno check supabase/functions/login-with-nim/index.ts`.
  Login nyata dan workflow multi-akun tetap menunggu Planning 8, setelah blocker diselesaikan.

## Status akhir implementasi — 27 November 2026

**Planning 6 selesai secara implementasi; penerimaan end-to-end perangkat/multi-akun menunggu Planning 8.**
Pengguna melaporkan seluruh checkpoint 6.3 PASS: Flutter Analyze bersih, 27 widget tests,
87 SQL assertions, dan 7 Deno gateway tests. Agen tidak mengulang pengujian terminal tersebut.

Cloud Development terverifikasi: `campus-app` / `taqmosufhapstehgeonz`, ACTIVE_HEALTHY.
Seluruh 16 migrasi sebelum deployment cocok; migrasi lampiran berhasil diterapkan dengan versi Cloud
`20261127002839_m2_permission_evidence`. File lokal diganti nama dari versi CLI `20261126233907`,
SHA-256 isi sebelum/sesudah rename identik. Kini 17 migrasi lokal/Cloud selaras; tanpa migration repair.
Gateway `permission-file` v1 ACTIVE, source terambil dari Cloud cocok persis dengan kedua file lokal yang diuji.
Deployment hanya mengirim `index.ts`/`handler.ts`; tidak menyertakan test atau secret. Fungsi M1
`private-file` v1, `password-reset` v2, dan `login-with-nim` v3 tetap pada versi sebelumnya.

Verifikasi minimum Cloud yang dilakukan agen setelah deployment:

- `m2_permission_files`: RLS aktif, SELECT authenticated melalui policy, tanpa hak tulis langsung atau SELECT anon.
  RPC file hanya executable authenticated; wrapper public SECURITY INVOKER, fungsi internal memeriksa sesi/pemilik/versi.
- Bucket `permission-evidence` privat, maksimum 524288 byte, PDF/JPEG/PNG saja; policy RESTRICTIVE
  menolak akses Storage langsung anon/authenticated. Trigger penghalang submit dengan lampiran tertunda aktif.
- Inbox Cloud mengaktifkan `attachments_supported`; metadata mengikuti RLS pengajuan. Query baca dengan role
  authenticated tanpa sesi menghasilkan 0 lampiran dan akses pengajuan false, diakhiri rollback.
- Dua probe HTTP tanpa kredensial/data nyata: tanpa token dan token invalid sama-sama HTTP 401, Cache-Control no-store.
  Ini membuktikan penolakan akses gateway; bukan bukti upload/download memakai sesi sah.
- Fingerprint **17 tabel** sebelum/sesudah identik, termasuk profil, akademik, transaksi, jadwal, serta tabel workflow izin.
  KRS Dante tetap approved periode 2026-1, 7 mata kuliah/19 SKS. Tidak membuat pengajuan atau objek lampiran pengujian di Cloud.
- Herman/PA, Yanto/BAP dan Andika/pengampu tetap memakai pemetaan yang sudah diotorisasi. Andika aktif hanya untuk
  `2026-1-regular-CSF101` (DEMO-R); mata kuliah tanpa penugasan pengampu sah tetap ditolak saat submit, tidak direkayasa.
  Pengiriman pemulihan email ketiga akun dummy tetap false; UI Mode Demo tidak memanggil Auth/email.
- Security advisor tidak menunjukkan temuan tabel public tanpa RLS. Sepuluh INFO private RLS tanpa policy adalah
  akses deny-by-default yang disengaja. WARN lama [leaked-password protection nonaktif](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection)
  tetap terbuka, tidak diubah sebagai bagian deployment ini.

Tidak ada perubahan logika Flutter/SQL setelah rangkaian tes terakhir; perubahan lokal finalisasi hanya nama file migrasi
dan dokumen ini. `project_progress.md` tetap ber-SHA256 `D53D6BB37FF219BB41CA92335896AD6C353986CDBC0EE85D5FB339921E09616B`.
Tidak commit/push, tidak mulai Planning 7, tidak menjalankan full testing/build.

Menunggu Planning 8: login Dante → simpan draf/unggah bukti/Ajukan → Herman (0221028503) putuskan PA →
Andika (0314119001) putuskan pengampu; Yanto (112233) hanya memantau. Uji penolakan pada tiap tahap, alasan/audit/notifikasi
dan status baca setelah login ulang, konflik dua sesi/pengajuan ganda, larangan akses dosen/mahasiswa lain,
file picker/preview Android-Web, unggahan terputus/retry/pembatalan, ukuran/format terlarang, immutabilitas bukti final,
logout/expiry saat akses berkas, dan Mode Demo tanpa email/perubahan password. Full regression/build/responsivitas juga Planning 8.
Retensi/pembersihan objek privat sisa unggahan gagal belum otomatis; tidak memengaruhi akses atau keputusan izin.

## Riwayat checkpoint 6.1

Checkpoint lanjutan 26 November 2026: **backend 6.1 aktif di Cloud; integrasi UI 6.2 menunggu tes terminal pengguna**.
Screenshot pengguna membuktikan 56 assertion SQL PASS, 1 tes lulus/0 gagal untuk `m2_permission_sql_test.ts`.
Agen tidak mengulang tes. Sebelum/sesudah migrasi, 14 fingerprint tabel lama identik; enam tabel izin memakai RLS,
tanpa SELECT anon atau INSERT/UPDATE/DELETE authenticated. PA dan BAP masing-masing satu penugasan.
Data Dante, jadwal, pembayaran, dan `project_progress.md` tidak diubah. Planning 7/8 belum dikerjakan.
Sesudah provisioning Andika, 14 fingerprint data lama tetap cocok (baris profil Andika yang baru dikecualikan dari pembandingan profil lama).
Security advisor tidak menemukan WARN baru akibat modul ini; tiga INFO tabel private tanpa policy adalah deny-by-default yang disengaja.
WARN Auth lama tentang [leaked-password protection](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection) tetap, tidak diubah dalam lingkup ini.

## Audit terbatas dan keputusan

- `LeaveRepository` masih memori proses, kelas/penerima manual, dan BAP memutuskan. Belum diganti pada tahap ini.
- Cloud `campus-app` / `taqmosufhapstehgeonz` memiliki Dante student, Herman lecturer (0221028503), Yanto bap (112233).
- Tujuh kelas KRS Dante sah/19 SKS memakai nama Dosen Simulasi; belum ada akun atau relasi pengampu.
- `m2_leave_requests` adalah cuti akademik; tidak digunakan untuk surat izin pertemuan.
- Metadata profil M1 dan session guard tetap dipakai. Relasi PA, pengampu, serta BAP berada di tabel private tanpa akses tulis klien.
- Identitas login staf izin memakai RPC identitas lama yang diperluas untuk penugasan izin aktif; tidak memberi izin academic/finance/validator/reconcile.

## Kontrak tahap pertama

Migrasi `20261126132050_m2_class_permissions.sql` menambah enam tabel (tiga relasi private, pengajuan, audit, notifikasi).
Nama file lokal diselaraskan dengan versi yang dibuat layanan migrasi Cloud; tidak melakukan migration repair atau mengubah SQL yang diuji.

`m2_permission_inbox()` mengembalikan waktu server, pilihan pertemuan KRS approved, pengajuan sesuai akses, audit, dan notifikasi pribadi.
Pilihan pertemuan hanya event class 1–14 yang tidak dibatalkan; tanggal/jam/kelas berasal dari backend.
`attachments_supported=false` secara eksplisit sampai tahap lampiran selesai.

`m2_permission_command(p_action, p_data)`:

| Action | Payload | Hasil/hak |
|---|---|---|
| create | request_key UUID, event_id, reason | Draft mahasiswa; retry payload sama mengembalikan ID yang sama |
| submit | id, version | Pemeriksaan ulang KRS, revisi jadwal, PA/pengampu/BAP; masuk pending_pa |
| decide_pa | id, version, decision approve/reject, reason | Hanya PA ditugaskan; approve ke pending_instructor, reject terminal |
| decide_instructor | id, version, decision approve/reject, reason | Pengampu membaca sejak masuk; baru memutuskan setelah PA setuju |
| read_notification | id | Hanya notifikasi sendiri; read_at persisten |

Keputusan memakai row lock dan versi. Assignment dikunci selama penggunaan, constraint menolak pengajuan aktif/approved ganda pada pertemuan sama.
Status final tidak dapat diubah melalui RPC; audit dan notifikasi tersimpan dalam transaksi yang sama.
RLS selalu memeriksa sesi serta penugasan aktif; BAP memantau prodi/kampus yang ditugaskan tanpa hak keputusan.
Snapshot nama/NIM/kode/kelas/jadwal berasal dari backend. Perubahan jadwal sesudah draft mengharuskan draft baru.
Draft belum memiliki editor/penghapusan; API untuk lampiran dan penyempurnaan draft adalah tahap berikutnya.
Tidak ada perubahan presensi atau realisasi saat izin disetujui.

## Checkpoint pengujian terminal oleh pengguna

Jalankan dari root repository:

```powershell
deno test --cached-only --allow-read --allow-env --allow-sys tool/m2_permission_sql_test.ts
```

Menggunakan PGlite yang sudah menjadi dependency pengujian proyek. Hanya database sementara dalam memori; bukan server Supabase lokal.
Tidak ada URL Cloud, token, password, atau akses jaringan pada runner. Jika dependency cache tidak ditemukan, kirim error dahulu.
Fixture meniru Auth/Storage dan memakai migrasi aktual M1–M2 sebagai dependensi; tidak menjalankan suite lama.
Mencakup urutan PA–pengampu, BAP read-only, isolasi akun, sesi kedaluwarsa, konflik versi, idempotensi, audit/notifikasi, dan fingerprint tabel lama.
Uji konkurensi dua koneksi nyata, HTTP Auth, private Storage, dan UI tetap belum dilakukan; masuk validasi lanjutan/Planning 8.
Hasil tahap ini sudah ditinjau dan migrasi diterapkan. Tes tersebut tidak perlu diulang tanpa perubahan backend terkait.

## Checkpoint 6.2 — UI Cloud

Repository baru memanggil RPC izin menggunakan sesi Supabase asli, memeriksa identitas sebelum/sesudah await, dan tidak fallback ke memori bila Cloud gagal.
`LeavePage` pada sesi nyata membuka layar Cloud; workflow lama tetap untuk fixture/previews. Dashboard memakai rute izin yang sama.
Panel akademik petugas memiliki tombol Surat Izin Online tanpa mengubah panel pembayaran/KRS.
Form memilih kelas/pertemuan dari backend, menyimpan draft dengan request key stabil, lalu mahasiswa mengonfirmasi Ajukan ke PA.
Isian dikunci selama hasil penyimpanan belum pasti; retry memakai payload/kunci sama. Penutupan form memberi peringatan.
PA/pengampu memiliki tombol keputusan berdasarkan tahap serta penerima; alasan wajib. BAP hanya melihat.
Notifikasi membuka pengajuan terkait dan menyimpan status baca melalui RPC. Refresh/resume mengambil ulang snapshot server/WIB.
RPC tetap merupakan pengaman utama; visibilitas tombol bukan otorisasi. Upload lampiran dan Mode Demo dilanjutkan pada checkpoint 6.3 di bawah.

Perintah untuk pengguna (belum dijalankan agen):

```powershell
flutter analyze
flutter test test/permission_cloud_ui_test.dart test/leave_widget_test.dart test/leave_workflow_test.dart
```

Tes baru mencakup layout 320/820/1280, notifikasi detail, alasan/versi keputusan, BAP tanpa tombol keputusan,
pengampu menunggu PA, error Cloud tanpa fallback, respons terlambat setelah sesi berubah, dan retry draf.
Semua memakai fixture; bukan bukti login/workflow perangkat nyata. Kirim hasil terminal sebelum tahap berikutnya.
Full suite/build dan pengujian aplikasi lintas akun tetap Planning 8.

Berkas source 6.2: `lib/features/leave/permission_repository.dart`, `permission_form.dart`, `permission_page.dart`;
penghubung `lib/features/leave/leave_page.dart`, `lib/features/dashboard/dashboard_page.dart`,
`lib/features/academic/academic_page.dart`, `lib/main.dart`; tes `test/permission_cloud_ui_test.dart`.
Binder direvisi untuk email terbaru dan migrasi lokal hanya diganti nama mengikuti versi Cloud.
Pemeriksaan agen terbatas pada source/format, privilege/RLS Cloud, identitas penugasan, serta fingerprint;
tidak menjalankan Flutter analyze/test, Deno test, build, maupun browser testing pada lanjutan ini.

## Akun Andika dan lampiran: batas berikutnya

Pengguna mengizinkan **Andika Prasetyo, S.Kom., M.Kom.**, NIDN **0314119001**, role lecturer, TI, **CSF101 / DEMO-R**.
Alamat direvisi pengguna menjadi **andika.prasetyo@gmail.com**, tetap akun dummy/demo.
Pengguna sudah membuat akun Auth melalui Dashboard Admin. Agen memverifikasi satu akun terkonfirmasi, profil belum ada,
NIDN belum dipakai, serta tepat satu offering CSF101 DEMO-R sebelum menjalankan binder.
`tool/m2_permission_bind_instructor.sql` sudah diterapkan: profil lecturer, NIDN 0314119001,
penugasan aktif hanya `2026-1-regular-CSF101`, `email_delivery_enabled=false`, nol izin tambahan dalam `private.m2_staff`.
Tidak ada password dibaca, dibuat di source, atau diubah agen; password tetap dikelola administrator.
Binder insert-only dan idempotent: menolak konflik profil/ID/penugasan, tidak mengubah jadwal atau memberi izin keuangan/akademik umum.
`email_delivery_enabled=false` memakai guard OTP M1 yang sudah ada untuk mencegah email dummy; fungsi reset pengguna nyata tidak diubah.

**Mode Demo Forgot Password** tersedia pada source 6.3: simulasi eksplisit, tanpa pengiriman email, tanpa OTP sungguhan,
tanpa mengganti password Auth. Perubahan password sungguhan hanya lewat administrator. Belum teruji terminal/perangkat.

Lampiran opsional disiapkan pada source 6.3 memakai bucket privat serta gateway dengan pemeriksaan Auth/sesi, otorisasi pengajuan,
batas MIME/ukuran, dan pembekuan attachment saat submit. Cloud masih 6.1, belum membuka bucket atau policy Storage baru.
UI mahasiswa/PA/BAP/pengampu dan navigasi notifikasi sudah disambungkan pada source 6.2, menunggu verifikasi terminal dan perangkat.

Referensi keamanan: [RLS Supabase](https://supabase.com/docs/guides/database/postgres/row-level-security),
[fungsi database dan privilege](https://supabase.com/docs/guides/database/functions).

## Checkpoint 6.3 — lampiran privat dan Mode Demo (27 November 2026)

**Status: implementasi source siap diperiksa pengguna; belum di-deploy dan belum diklaim lulus tes.**
Tidak menjalankan analyze, test, build, atau pengujian aplikasi. `project_progress.md` tetap tidak diubah.
6.1 tetap aktif di Cloud; bukti 56 assertion SQL / 1 tes lulus dari pengguna tetap berlaku untuk checkpoint 6.1.

- Migrasi additive `20261127002839_m2_permission_evidence.sql` (nama akhir sesudah deployment) menambah metadata lampiran ber-RLS, bucket privat
  `permission-evidence`, RPC reserve/finish/cancel, dan guard submit. Maksimal 3 lampiran aktif, 512 KB/berkas,
  PDF/JPEG/PNG, maksimal 12 reservasi per draf. Semua mutasi memakai row lock, versi, dan audit; retry identik idempoten.
- Bucket hanya diakses gateway `permission-file`: Auth.getUser, RPC/RLS sesi dan penugasan, pemeriksaan magic bytes,
  ekstensi, ukuran, SHA-256, upload tanpa overwrite. Download memeriksa akses ulang setelah mengambil byte;
  tidak menerbitkan signed/public URL. Service role hanya di Edge Function. M1 `private-file` tidak diubah.
- Lampiran tertunda menghalangi submit. Pembatalan menyembunyikan metadata; tidak menghapus objek/bukti historis.
  Objek sisa unggahan gagal tetap privat; belum ada garbage collector. Lampiran pengajuan terkirim tidak dapat dimutasi.
- Flutter mengunggah setelah draf disimpan, mempertahankan kunci/payload retry dalam dialog, menyediakan baca/batal sesuai hak.
  UI memakai flag backend `attachments_supported`; sebelum migrasi aktif, fitur lampiran ditandai belum tersedia.
- Dialog Mode Demo pada Forgot Password hanya untuk Herman, Yanto, Andika; tidak memiliki AuthService/client.
  Alur OTP pengguna nyata tetap sama. Blokir pengiriman dummy tetap memakai guard backend yang sudah aktif.

Berkas tahap ini: `permission_repository.dart`, `permission_page.dart`, `permission_form.dart`, `permission_evidence.dart`
di `lib/features/leave/`; `lib/features/auth/forgot_password_page.dart`; migrasi di atas; `supabase/config.toml`;
`supabase/functions/permission-file/{index,handler,handler_test}.ts`; `tool/m2_permission_sql_test.ts`;
`test/permission_cloud_ui_test.dart`; `test/password_reset_widget_test.dart`; dokumen checkpoint ini.

Pemeriksaan statis: format Dart menulis perubahan; proses melaporkan akses telemetry di luar sandbox ditolak setelah formatting.
`git diff --check` tidak menemukan error whitespace. Bukan bukti kompilasi atau tes lulus.

Jalankan dari root repository, kirim hasil terminal:

```powershell
flutter analyze
flutter test test/permission_cloud_ui_test.dart test/password_reset_widget_test.dart test/leave_widget_test.dart test/leave_workflow_test.dart
deno check supabase/functions/permission-file/index.ts
deno test --cached-only --allow-read --allow-env --allow-sys tool/m2_permission_sql_test.ts
deno test supabase/functions/permission-file/handler_test.ts
```

SQL memakai PGlite/in-memory dan menambah skenario lampiran pada fixture 6.1, bukan menulis Cloud.
Tes gateway memakai dependency palsu, bukan Storage/Auth nyata. Setelah hasil terminal ditinjau, langkah berikutnya
adalah validasi keamanan minimum + deploy migrasi/gateway, lalu verifikasi Cloud yang relevan.
Pengujian perangkat, file picker/preview, jaringan putus/retry, refresh, isolasi akun dan workflow Dante → Herman → Andika,
pemantauan Yanto, serta simulasi reset tetap Planning 8. Tidak ada klaim bahwa Planning 6 selesai seluruhnya.
