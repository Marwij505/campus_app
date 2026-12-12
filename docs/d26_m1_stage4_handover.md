# D26-M1 SRS R01-R07, Paket Koreksi Lanjutan

Tanggal: 11 Desember 2026. Basis: arsip review 13:26:57 (487 file audit; ZIP
fisik memuat folder). Branch yang dimaksud `marcell-works`; riwayat Git aktual
belum dapat diverifikasi dari ZIP. **Semua file disusun secara offline.**

## Tujuan / apa yang berubah

- **R01**: comparator `event_revision` stored-vs-current. Snapshot draft yang
  kehilangan field wajib memicu kesalahan kontrak; tidak silently dianggap fresh.
- **R02**: RPC error PT409/42501/22023/PGRST202 adalah penolakan pasti;
  error 5xx/transport/tak dikenal dan respons kontrak tak lengkap adalah
  **uncertain**, sehingga frozen request_key/payload tidak dibuang.
- **R03**: read-only cursor modes `instructor_added`, `instructor_removed`,
  `advisor_targets`, `monitor_targets`. Header roster mengirim **counts**, bukan
  agregat unbounded. UI menampilkan nama/NIM diff sebelum refresh, dan memuat
  seluruh target final yang authorized per halaman (maksimal 50 per request).
- **R04**: worklist server menegakkan filter `status`/`review`; selector UI
  menyediakan new/draft/final/review. Chat attendance mengenali riwayat/detail,
  memilih dari sesi milik user yang sudah diautorisasi dan menolak ambiguity.
- **R05**: tambahan test unit / widget, preflight dan matriks pengujian
  concurrency serta fixture tersisa. **Bukan bukti runtime semuanya PASS.**
- **R06**: `USERS.md` dipertahankan sebagai dokumentasi akun demo sesuai keputusan pemilik. **Tidak dilakukan sanitasi password maupun perubahan akun** oleh Tahap A. Status keaktifan kredensial dan paparan publik belum diverifikasi. Keputusan ini adalah pengecualian dokumentasi berbasis simulasi, bukan pembuktian bahwa kredensial aman.
- **R07**: manifest hash snapshot final baru, dokumentasi namespace kompatibilitas,
  bukan mengubah notifikasi historis.

## Penerapan secara aman

1. Pastikan branch `marcell-works` dan backup source tersedia; ekstrak ZIP ke
   akar `campus_app`, lalu **merge folder dan replace hanya file yang ada di ZIP**.
   Jangan menyalin `docs/` ke folder yang salah.
2. **Jangan langsung deploy Cloud.** Periksa migration forward-fix
   `20261211153000_d26_m1_attendance_paged_scope_forward_fix.sql` terlebih dahulu.
   Migration applied sebelumnya **tidak diedit**.
3. Jalankan `dart format` terhadap hanya file Dart dalam ZIP, lalu
   `flutter analyze`; perbaiki semua issue sebelum lanjut.
4. Jalankan regression tests yang baru, lalu `flutter test` dan tiga build
   hanya setelah source patch final stabil. 407/407 sebelumnya adalah bukti
   **snapshot lama**, bukan hasil otomatis patch ini.
5. Setelah review SQL dan backup Cloud tersedia, jalankan CLI `db push --dry-run
   --remote` dari root proyek, pastikan **hanya migrasi ini** yang pending;
   apply `db push --remote` dengan persetujuan eksplisit pemilik.
6. Uji dengan JWT nyata untuk setiap kapasitas, diff 51+, target 51+, case
   review=true, dan chat history/detail. Lakukan fixture transaksi pada
   **proyek uji terpisah** atau rollback yang terbukti aman, bukan seed permanen.
7. Tutup gate R05 melalui dua koneksi independen dan matriks fixture (lihat
   `docs/d26_m1_stage4_test_matrix.md`). Pengujian manual aplikasi tetap
   DEFERRED; automated widgets tetap wajib.

## Status bukti saat paket awal disusun (HISTORIS; diperbarui pada addendum Tahap A)

SOURCE PATCH: DISEDIAKAN (BELUM DIJALANKAN DI MESIN USER).
FLUTTER ANALYZE / FULL TEST / BUILDS UNTUK PATCH: NOT VERIFIED.
CLOUD MIGRATION BARU: PENDING, NOT DEPLOYED.
CLOUD SIGNED AUTH/FILTER/51+/CONCURRENCY: NOT VERIFIED.
SRS FINAL ACCEPTANCE: PENDING RE-AUDIT.

**Tidak mengubah project_progress.md**, karena belum ada hasil pengujian patch
ini yang sah. Jangan menandai seluruh 7 temuan `CLOSED` sebelum bukti terpenuhi.

## Addendum Tahap A, klarifikasi R06 dan hasil Stage 4

- `USERS.md` **harus tetap ada dan dapat dilacak dalam Git**. Menambahkan `USERS.md` ke `.gitignore` dan menghapusnya dari repository **bukan** keputusan saat ini.
- File `users-sanitization.md` yang kosong bukan pengganti `USERS.md`.
- Password demonstrasi tidak diganti oleh paket ini. Karena environment merupakan simulasi akademik, pemilik memutuskan tetap mendokumentasikan akun demo, dengan risiko akses aktif/publik tetap dicatat sebagai belum diverifikasi.
- Pemberitahuan Stage 4 sebelumnya mengenai "password sudah placeholder" **dibatalkan sebagai klaim yang salah**. Tidak boleh lagi dijadikan bukti NFR-002/AC-024 PASS.
- Hasil Flutter Analyze 0 issues, 418/418 automated tests, 11/11 targeted tests, dan tiga build: **dilaporkan PASS oleh pemilik pada source Stage 4**. Skrip Tahap A tidak menjalankan ulang pengujian.
- Supabase 27 migrasi dan 13 body fungsi sesuai audit read-only SRS. Skrip Tahap A tidak melakukan query atau migrasi.
- `patch_manifest_final_20261211.json` direkonsiliasi dengan **byte file aktual saat skrip dijalankan**, bukan dengan asumsi ZIP sebelum format. Hash baru tidak mengesahkan tes atau keamanan kredensial.
- Syarat teknis F02 (dua koneksi independen, pagination 51+, dan fixture khusus) tetap **NOT VERIFIED**. Manual aplikasi tetap **DEFERRED**.
