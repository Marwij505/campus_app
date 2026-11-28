# F-02 R-01 — Detail Notifikasi Registrasi/Pembayaran (Patch Flutter)

**Tanggal:** 28 November 2026. **Status:** patch disusun; verifikasi lokal Flutter dan audit SRS independen masih harus dilakukan sebelum menandai F-02 CLOSED. Jangan mengubah `project_progress.md` sebelum hasil verifikasi diterima.

## Dasar temuan

Final SRS Re-audit menandai F-02 **PARTIAL** karena backend `20261128130900_m2_payment_registration_window.sql` menerbitkan dua notifikasi yang belum dikenali resolver Flutter:

- `f02-window-review`: satu bulan penuh tidak muat sebelum penutupan registrasi/KRS; tidak membuat tenggat pribadi atau cuti otomatis baru, arahkan ke petugas akademik.
- `f02-legacy-review`: tenggat pribadi lama melampaui penutupan akademik; tenggat lama dipertahankan, tidak memperpanjang KRS, arahkan ke petugas akademik.

Sebelumnya tombol **Buka detail** menampilkan fallback **Detail tidak tersedia** walaupun notifikasi sah. Riwayat judul/body notifikasi, alert, dan aturan backend tetap tersedia dan tidak diperluas.

## Perubahan yang dilakukan

1. `lib/features/academic/academic_notification.dart`: resolver eksplisit dua event key, sesudah guard `id` notifikasi dan `period_id`. Detail memakai snapshot terbaru: label periode, status/semester/jalur registrasi, jendela registrasi, jendela KRS, tenggat pribadi, pembayaran pertama, dan tindakan yang tepat. Status setelah pembayaran terverifikasi, cuti pending/disetujui, serta konflik tenggat ditampilkan dari keadaan saat ini; tidak mempercayai body historis sebagai kebenaran terkini.
2. `test/m2_notification_test.dart`: tes resolver kedua event, kondisi beralih setelah notifikasi, penolakan periode atau notifikasi yang tidak dimiliki snapshot, serta tes widget pada lebar ponsel 390 px dan desktop/web 1200 px. Tes menjaga alur `read_notification` tetap melalui repository dan periode milik penerima.
3. Dokumen ini menjadi catatan audit terarah; tidak ada SQL, Cloud, RPC, penugasan dosen, atau data akademik diubah.

**Web dan Android:** komponen `AcademicPage` dan resolver yang sama dipakai pada kedua target Flutter. Tes widget pada dua viewport menilai UI bersama; penerimaan di browser Chrome dan Android asli/emulator **bukan** otomatis PASS dan tetap wajib dilakukan pada Planning 8.

## Perintah pengujian di root `campus_app`

```powershell
flutter analyze
flutter test test/m2_notification_test.dart
flutter test test/m2_academic_test.dart
flutter test test/m2_payment_countdown_test.dart test/m2_krs_state_test.dart
```

Bila tes UI baru gagal, salin **baris error dan nama tes**, perbaiki sebelum menandai patch CLOSED. Pengujian otomatis tidak dijalankan di lingkungan penyusunan patch karena Flutter SDK tidak tersedia. Jangan gunakan `flutter test` tanpa argumen sebagai pengganti tes terarah sebelum tahap Planning 8 jika ingin hemat waktu.

## Pemeriksaan manual yang akan masuk Planning 8

- **Web (Chrome)** dan **Android (emulator/perangkat)**: mahasiswa sah, periode benar, notifikasi muncul dalam Pusat Notifikasi, pilih **Buka detail**, periksa periode/batas/tindakan, tandai dibaca tetap konsisten setelah refresh/login ulang.
- Kasus `f02-window-review`: tidak menciptakan tenggat personal baru dan tidak menjanjikan cuti otomatis.
- Kasus `f02-legacy-review`: tenggat lama tidak diganti/dipendekkan, KRS tidak diperpanjang otomatis.
- Setelah pembayaran/registrasi berubah, tampilkan **status terbaru**, bukan badan notifikasi lama.
- Notifikasi periode atau pemilik lain tidak membuka data, dan penolakan sesi tetap berlaku.

Jangan mengubah data asli Dante untuk merekayasa kasus batas tanggal. Gunakan fixture isolasi atau akun uji yang diotorisasi. Hasil test, commit/hash baseline, dan status audit tetap perlu dicatat secara terpisah.

## F-03 dan paket distribusi

Perangkat lunak ini adalah **simulasi akademik** (bukan SIAKAD produksi atau pembayaran nyata). Namun, pengecualian implementasi F-03 tidak menghapus kewajiban menjaga password. Arsip audit aman harus mengecualikan `USERS.md`, `.env*`, private key, dump lokal, `.local-ai`, cache/build serta kredensial. Arsip ZIP sanitasi hasil pekerjaan harus diperiksa kembali sebelum dibagikan ke SRS reviewer. `USERS.md` boleh tetap ada secara **lokal** dan terabaikan oleh Git, bukan di dalam ZIP/commit.
