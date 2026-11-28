> **STATUS PEMBACAAN (F-06 / 28 November 2026): LOG HISTORIS PLANNING 7.** Entri awal yang masih bertuliskan *menunggu tes*, *79 issue*, Ollama, atau *migration pending* merekam kondisi pada tanggal itu dan **bukan** status akhir. Panduan aktif sekarang adalah [Smart Chatbot SIAKAD](smart_chatbot.md) serta [SRS Revisi 5 operasional](m2_rev5_operasional_aktif.md). Implementasi F-05 memakai RPC profil M2 read-only; 23 migrasi Cloud tercatat. Jangan menjumlah tes historis tumpang tindih sebagai bukti full regression; itu tetap Planning 8.

---

# Planning 7 — checkpoint implementasi, 27 November 2026

Status: implementasi siap untuk pengujian terminal pengguna; belum dinyatakan VERIFIED/selesai seluruhnya.
Tidak mengubah `project_progress.md` sebelum pengujian terarah lulus dan Planning 7 ditutup.

## Koreksi finder menu lazy dan dua lint tersisa

- Bukti terbaru pengguna: kelompok PDF/izin/profil/fondasi **17 PASS, 2 FAIL**. Kedua
  kegagalan tetap pada layout fondasi 320/1× dan 390/2×, kini saat menemukan menu setelah
  menggulir KRS. Analyzer tinggal unnecessary_import dan sort_pub_dependencies.
- Menu layanan dan kartu KRS berada pada satu ListView lazy. ensureVisible tidak dapat
  menemukan menu yang sudah dilepas dari tree. Tes kini memakai gesture kembali ke awal
  dengan batas percobaan/assertion posisi, lalu scrollUntilVisible untuk navigasi, item
  bottom sheet dan checkbox. Semua tujuan, judul, exception layout, KRS terkunci, screenshot,
  satu pembacaan repository dan nol command tetap diperiksa. Tidak ada assertion dihapus/skip.
- Import dart:typed_data pada tes PDF dihapus karena services sudah mengekspornya;
  material_ui ditempatkan alfabetis pada pubspec printing. Tidak ada perubahan versi atau
  lockfile yang diperlukan. Tidak mengubah implementasi widget produksi, Cloud maupun Auth.
- Bridge tidak dipasang ulang: plugin printing lokal telah bermigrasi sehingga tidak lagi
  membutuhkannya. Tidak ada suppression baru. Pemeriksaan diff statik selesai; hasil akhir
  analyzer dan tes tetap menunggu pengguna. project_progress.md masih ditahan.

```powershell
flutter analyze
flutter test test/m2_ui_foundation_test.dart
flutter test test/material_pdf_compatibility_test.dart
```

## Perbaikan checkpoint Material/PDF dan navigasi KRS

- Bukti terminal pengguna: 79 diagnostic import hilang. Analyzer menyisakan **empat INFO**
  (kelas dan konstruktor bridge di dua lokasi), bukan empat compile error. Kelompok tes
  pertama 11 PASS/2 FAIL di `m2_ui_foundation_test.dart`; kelompok berikutnya 49 PASS.
  Hasil kelompok terakhir belum terlihat pada screenshot. Tidak menganggapnya sudah PASS.
- Menindaklanjuti permintaan perbaikan lebih mendalam, bridge sementara kini dilepas.
  Hosted printing 5.15.1 masih memakai Material lama. Source plugin yang sama dibundel di
  `third_party/printing` dengan dependency path eksplisit: delapan import diganti ke
  material_ui, dependency ditambahkan, publish dimatikan, metadata screenshot publikasi
  yang tidak dibundel dilepas. LICENSE/notices/config upstream dipertahankan; setiap file
  yang dimodifikasi diberi catatan. Kode native/platform, rasterizer dan perilaku PDF identik
  dengan sumber cache. Rincian pemeliharaan/rujukan upstream di `LOCAL_CHANGES.md`.
- Tidak menambah suppression, mengedit Pub cache global, mengganti widget PDF, atau
  melonggarkan keamanan lampiran. `pub get` memperbarui satu dependency: printing hosted
  ke source path versi yang sama. Bridge deprecated tidak lagi dipakai di source aplikasi.
- Penyebab dua kegagalan KRS: tes langsung mencari checkbox pada ListView lazy ketika kartu
  ringkasan memenuhi viewport HP/font 2×. Tes sekarang menggulir sampai kartu kelas muncul,
  memeriksa exception layout, checkbox tetap non-editable dan repository tetap tanpa write.
  Tidak mengubah UI/aturan/state KRS agar tes lolos.
- Tes baru `material_pdf_compatibility_test.dart` memeriksa Material/theme modern dan satu
  halaman raster melalui fake method channel, bytes di RAM; tanpa Cloud/perangkat eksternal.
  Test render PDF asli/perangkat/zoom tetap harus dilakukan pada Planning 8.
- Agent hanya menjalankan pub get, formatter/parser dan perbandingan source/statik. Analyzer
  dan semua tes berikut menunggu pengguna; `project_progress.md` belum diubah.

```powershell
flutter pub get
flutter analyze
flutter test test/m2_ui_foundation_test.dart test/material_pdf_compatibility_test.dart test/permission_cloud_ui_test.dart test/leave_widget_test.dart test/profile_export_test.dart
```

Tidak perlu mengulang 117 tes lama, seluruh SQL/Auth, atau seluruh suite. Target diagnostic
bridge sekarang nol juga; jangan menyatakan analyzer bersih sebelum hasil terminal diterima.
Perubahan path plugin memerlukan build ulang pada Planning 8; native builds belum diverifikasi.

## Tahap A kompatibilitas Material — 27 November 2026

- Pengguna mengonfirmasi 18 tes SIAKAD dan 18 assertion SQL resolver PASS. Sesudah upgrade,
  SDK terpasang terverifikasi Flutter 3.50.1/Dart 3.14.0. Bukti analyzer sebelumnya memuat
  79 diagnostic import Material deprecated; bukan kegagalan SQL/chatbot.
- Mengikuti [panduan resmi Flutter](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui):
  `dart fix --dry-run --code=migrate_design_widgets`, kemudian `--apply` untuk kode yang sama.
  Dry-run menemukan 79 import + kebutuhan dependency; apply mengganti tepat 79 import
  di lib/test/tool. Perbandingan terhadap cadangan membuktikan tidak ada perubahan kode lain
  dari migrator. Tidak menjalankan general `dart fix`, analyzer, tes, atau build.
- `pubspec.yaml` menambahkan material_ui **1.11.1**. Lockfile diselesaikan melalui pub:
  hanya empat package ditambahkan dibanding kondisi awal tahap ini, yaitu material_ui,
  cupertino_ui 1.1.7, flutter_localizations SDK, intl 0.20.3. Versi dependency lama tidak
  di-upgrade lagi. Perubahan lockfile yang sudah dimiliki pengguna sebelum tahap ini dipertahankan.
- Semua import aplikasi, ThemeData/MaterialApp, route, dan widget test kini memakai Material
  package yang sama. Navigator/Widgets tetap berasal dari Flutter core. Tidak ada import
  Cupertino atau flutter_localizations langsung yang perlu dipindah; delegate bawaan tetap.
- Pemeriksaan dependency menemukan `supabase_flutter` memakai API lifecycle/core saja;
  tidak memerlukan bridge. `printing 5.15.1` masih memakai legacy Material pada PdfPreview.
  Dua subtree PDF (`permission_evidence.dart`, `leave_widgets.dart`) dibungkus bridge resmi,
  tanpa mengganti fitur preview, izin berbagi/cetak, bytes privat, atau cara mengambil lampiran.
- **Pengecualian eksplisit pengguna:** pilih bridge resmi sementara dan tampilkan diagnostic
  deprecated apa adanya. Dua lokasi bridge sengaja tetap terlihat oleh analyzer; tidak ada
  suppression/ignore atau pelonggaran lint. Target pemeriksaan berikut: 79 diagnostic import
  lama hilang, tidak ada error baru; sisa diagnostic harus hanya bridge yang diotorisasi.
  Jumlah/status analyzer aktual tetap menunggu terminal pengguna. Lepas bridge setelah
  package printing mendukung material_ui; jangan menyatakan analyzer zero-issue sebelum itu.
- Cadangan 83 file beserta SHA-256 tersimpan di `.local-ai/material-migration-20261127/`
  (diabaikan Git), tidak menyertakan USERS.md atau kredensial. `/USERS.md` ditambahkan ke
  .gitignore dan terverifikasi tidak dilacak. Tidak melakukan reset, commit, push, atau Cloud write.
- Formatter dua file bridge dan pemeriksaan whitespace diff selesai. `project_progress.md`
  tidak berubah; penerimaan visual, PDF perangkat, animasi dan build tetap Planning 8.

Checkpoint terminal pengguna setelah migrasi (bukan full suite/build):

```powershell
flutter pub get
flutter analyze
flutter test test/app_startup_test.dart test/m2_ui_foundation_test.dart test/m2_visual_test.dart test/profile_widget_test.dart test/profile_export_test.dart
flutter test test/siakad_chat_test.dart test/chatbot_widget_test.dart test/chat_launcher_test.dart test/password_reset_widget_test.dart test/change_password_widget_test.dart test/permission_cloud_ui_test.dart test/leave_widget_test.dart
flutter test test/m2_krs_state_test.dart test/m2_payment_krs_ui_test.dart test/m2_notification_test.dart test/m2_payment_countdown_test.dart test/m2_month_calendar_test.dart
```

SQL resolver 18 PASS, backend izin/gateway, serta tes autentikasi non-UI sebelumnya tidak
diulang: tidak ada perubahan source SQL, Auth, RLS atau repository bisnis pada migrasi ini.
Jangan memakai flag nonfatal/suppression agar analyzer tampak bersih. Periksa diagnostic
secara eksplisit dan kirim hasil terminal sebelum finalisasi dokumentasi utama.

## Checkpoint final implementasi — 27 November 2026

- Bukti pengguna setelah perbaikan compiler: analyzer bersih, 15 tes SIAKAD dan 28 tes
  autentikasi/pemulihan PASS, Deno check gateway login berhasil. Setelah upgrade SDK,
  pengguna melaporkan 61 tes chatbot PASS (15 + 46), missing dependency nihil dan satu
  perbaikan `dart fix`. Ini bukti sebelum tes final baru di bawah, bukan hasil agen.
- Pilihan interaktif memakai `ChatMessage.choices`/tombol yang sudah ada: jadwal hari ini,
  minggu, bulan, UTS/UAS; tagihan/cicilan/riwayat; KRS; presensi/realisasi; izin;
  kurikulum/ekivalensi; registrasi; profil/KHS. Prompt lengkap menjaga konteks tombol lama.
  Setiap klik melewati guard, pemeriksaan sesi dan pembacaan repository terbaru; tanpa cache
  jawaban akademik atau perintah tulis. KHS/IPK dan presensi resmi tetap tidak tersedia.
- Filter bulan memakai batas awal bulan berikutnya menurut WIB, termasuk pergantian tahun.
  UTS/UAS merupakan gabungan kedua jenis ujian. Follow-up hari mengganti filter bulan/minggu.
  Riwayat transaksi diurutkan berdasarkan waktu backend; profil memuat kampus/PA/email kampus
  yang tersedia. Tidak mengambil token, lampiran privat, atau informasi akun lain.
- Resolver Andika aktif melalui migrasi Cloud `20261127132940_m2_permission_login_resolver`;
  rincian keamanan dan bukti integritas ada di `m2_permission_backend.md`.
- Tes SIAKAD ditambah tiga kasus (total 18) serta klik tombol bulanan pada layout
  320/820/1280. SQL resolver baru berisi 18 assertion dengan fixture PGlite terisolasi.
  Keduanya **belum dijalankan** oleh agen. Formatter/parser Dart dan `git diff --check` selesai.
- 79 diagnostic deprecated import Material setelah upgrade Flutter dicatat sebagai pekerjaan
  kompatibilitas terpisah. Tidak melakukan migrasi massal, menonaktifkan lint, atau mengklaim
  analyzer saat ini bersih sebelum menerima hasil terbaru.

Perintah final terarah (pengguna menjalankan, tidak mengulang kelompok 117 PASS):

```powershell
flutter analyze
flutter test test/siakad_chat_test.dart
deno test --cached-only --allow-read --allow-env --allow-sys tool/m2_login_resolver_sql_test.ts
```

Tes autentikasi/pemulihan 28 PASS dan Deno check login tetap berlaku: source terkait tidak
berubah pada checkpoint ini. Perubahan resolver diuji oleh SQL terarah baru. Setelah hasil
final PASS, barulah perbarui `project_progress.md` untuk Planning 6–7 dan checklist Planning 8.
Planning 8 belum dimulai; login nyata, RLS lintas akun lewat API, workflow izin lengkap,
lampiran perangkat, UI, seluruh fitur akademik dan full regression/build tetap belum final.

## Perbaikan hasil terminal pengguna — 27 November 2026

- Bukti pengguna: kelompok kompatibilitas 117 tes PASS; kelompok widget/launcher 11 PASS,
  sedangkan `siakad_chat_test.dart` gagal kompilasi. Analyzer melaporkan empat pemanggilan
  JsonCodec, satu import tidak terpakai, dan satu initializing-formal lint.
- Fixture sekarang memanggil `super.json(...)` dengan import `jsonDecode` selektif;
  import `Json` tidak terpakai dihapus. Controller memakai `this.campus` dan salinan lokal
  non-null saat membaca data; pemeriksaan kepemilikan/sesi tetap dipertahankan.
- Belum menjalankan ulang analyzer/tes. Pengguna menjalankan `flutter analyze` dan
  `flutter test test/siakad_chat_test.dart`; 117 tes yang sudah lulus tidak perlu diulang
  untuk perbaikan ini. Perubahan alias Yanto terpisah dicatat di `m2_permission_backend.md`.

## Perbandingan David yang telah selesai

ZIP `campus_app_review_David-work-branch.zip` hanya dibaca sebagai referensi, tanpa merge atau penggantian source.
`student_intents.dart` dan `student_topics.dart` identik dengan M2. Policy David menambah penolakan topik di luar SIAKAD,
override instruksi, institusi lain, dan tugas umum. Konsep guard ini diadaptasi pada jalur jawaban baru.
Controller David tidak memiliki integrasi profil M2; controller M2 dipertahankan dan diperluas.
Tambahan filter keluaran Ollama David tidak digunakan: jalur aktif tidak memanggil model sama sekali.
Tidak menjalankan konfigurasi sistem, Firewall, instalasi/model Ollama, atau skrip ZIP.

## Implementasi

- `campus_chat_repository.dart`: SELECT ber-RLS dengan filter pemilik, session guard sebelum/sesudah await;
  RPC whitelist pada source: `profile_session_status`, `m2_staff_identity`, `m2_permission_inbox`, `m2_reference_catalog`.
  Tidak memanggil `m2_snapshot` karena RPC tersebut merekonsiliasi status. Tidak memiliki operasi tulis.
  Tidak menggunakan service-role key, avatar/bukti privat, API eksternal, atau cache snapshot lintas pertanyaan.
- `campus_chat_answers.dart`: intent/guard dan jawaban deterministik dari record yang tersedia.
  KRS/jadwal memakai kelas tersimpan; pembayaran dihitung dari alokasi, bukan jumlah transaksi belum diverifikasi.
  Jadwal memakai jam server/WIB, batas publikasi, status pembatalan, serta realisasi tercatat.
  Katalog mempertahankan sifat wajib/pilihan/kelompok agama dan keterbatasan referensi.
  Ekivalensi individual dipisahkan dari aturan referensi. KHS/IPK dan presensi resmi dinyatakan belum tersedia.
  Prosedur terbatas pada alur aplikasi yang diketahui; tidak mengklaim persyaratan resmi kampus yang belum tersedia.
- `chat_controller.dart`: default SIAKAD-only, loading/error/retry, pembatalan respons lama, dan pembersihan riwayat sesi.
  Mode AI umum lama hanya tersedia melalui opt-in `legacyAssistance: true` untuk fixture kompatibilitas;
  tidak ada rute produksi yang mengaktifkannya. Guard diproses sebelum pengambilan data profil.
- `chat_page.dart`, `chat_widgets.dart`, `chat_policy.dart`: pertahankan pixel/header/komponen;
  hilangkan kontrol koneksi Ollama/tutor umum pada mode aktif. Chat tidak membuka draf lokal untuk mengaku mengirim permohonan.
- `main.dart`, `dashboard_page.dart`, `academic_page.dart`: inject repository sesi Supabase ke dashboard dan pintasan petugas.
  Petugas membaca profil sendiri, katalog referensi, dan inbox izin sesuai penugasan, bukan mencari akademik mahasiswa lain.
  Penutupan chat petugas melepas listener/controller; pergantian akun menutup rute privat.

## Pemeriksaan dan batas bukti

Format Dart dan pemeriksaan diff/statik saja; agen tidak menjalankan analyze/test/build.
Metadata RPC aktif Cloud diperiksa baca-saja: sumber fungsi yang digunakan konsisten dengan jalur baca,
tidak terdapat `m2_sync` atau statement tulis pada source fungsi tersebut. Pemeriksaan metadata ini bukan uji runtime end-to-end.
Tidak ada migrasi, deploy, perubahan data Cloud, commit, atau push pada Planning 7 ini.

`test/siakad_chat_test.dart` menambah fixture HTTP SDK Supabase untuk filter pemilik, whitelist API baca,
jam WIB, pencabutan sesi, akses staf, semester katalog, dan skenario controller/UI (cakupan, retry, pergantian akun,
nilai/presensi tidak tersedia, realisasi, pembayaran, ekivalensi, serta layout 320/820/1280).
Tes chatbot/profil/izin historis yang memang menguji tutor lama diberi opt-in legacy eksplisit;
tes tersebut tidak menjadi bukti perilaku SIAKAD-only. Tes widget/launcher disesuaikan ke label/error mode aktif.

Jalankan manual dari root repository:

```powershell
flutter analyze
flutter test test/siakad_chat_test.dart test/chatbot_widget_test.dart test/chat_launcher_test.dart
flutter test test/chatbot_logic_test.dart test/chat_quality_test.dart test/student_intents_test.dart test/chat_connection_test.dart test/profile_test.dart test/leave_workflow_test.dart
```

Tunggu hasil terminal, perbaiki hanya masalah terbukti. Setelah lulus dan implementasi selesai, perbarui bagian relevan
`project_progress.md` untuk Planning 6 dan 7, pertahankan pengecualian M1. Jangan mulai Planning 8 otomatis.
Planning 8 tetap mencakup sesi Cloud nyata, screenshot/responsivitas perangkat, isolasi multi-akun, regresi/full suite/build.
