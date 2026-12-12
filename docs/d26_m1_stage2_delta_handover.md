# D26-M1 Tahap 2 | Patch delta A03, A04, A06, A07, A08, A09, A11

Tanggal paket: 11 Desember 2026. Target: `campus_app` yang **sudah menerima seluruh file Tahap 1**. Paket ini berisi file baru/berubah, bukan source proyek lengkap. Tidak membuat commit, push, atau mengubah Supabase Cloud.

## Cara memasang tanpa menghilangkan Tahap 1

1. Tutup proses Flutter yang sedang berjalan dan buat salinan cadangan folder proyek atau commit lokal ke branch kerja pribadi.
2. Pastikan seluruh perubahan Tahap 1 sudah di-*copy-replace* ke `C:\Users\Marcell\Repositories\campus_app` **sebelum** memakai Tahap 2; jangan kembali memakai ZIP audit lama.
3. Ekstrak ZIP Tahap 2. Di dalamnya ada `lib/`, `test/`, `supabase/`, dan `docs/`. Salin ke **dalam root `campus_app`**, pilih *Replace files in destination* dan **Merge folders**. Jangan mengganti/menghapus folder `campus_app` secara utuh.
4. Periksa perubahan dengan `git status --short` dan `git diff`; `git status` tidak berarti commit otomatis.
5. Migrasi Tahap 1 (`20261211090000_d26_m1_attendance_stage1_forward_fix.sql`) harus sudah ditinjau, diterapkan, dan diverifikasi pada project Supabase target **sebelum** migrasi Tahap 2 (`20261211120000_d26_m1_attendance_stage2_read_forward_fix.sql`). ZIP TIDAK menjalankan migrasi Cloud otomatis.
6. Jika SQL gagal atau body source Cloud berbeda dari asumsi, **berhenti dan jangan retry buta**; periksa ledger, fungsi existing, hak akses, dan transaksi. Jangan mengedit migrasi applied atau reset data.

## Cakupan perubahan

- **A03**: sumber bersama status final efektif, invalid/review dan field histori aman dari snapshot event; hasil baca tidak memutasi domain.
- **A04**: denominator coverage menggunakan union meeting KRS approved kini dan snapshot final historis yang efektif.
- **A06**: kemampuan scoped advisor/BAP melalui pilihan target yang diturunkan server; rincian presensi final; bukan pencarian bebas UUID.
- **A07**: notifikasi kategori presensi menggunakan resolver presensi terkini dan tetap mempertahankan kategori historis F-02.
- **A08**: action, payload, request key dan expected version dibekukan ketika jaringan tidak pasti; baca server dahulu sebelum replay identik.
- **A09**: paging roster/capabilities/worklist/detail, cursor terikat sesi/snapshot dan preview added/removed roster; batch 50 disimpan bertahap.
- **A11**: dashboard ringkasan presensi simulasi, filter history mahasiswa, waktu WIB, chatbot filter periode/kode kelas, kebutuhan review, dan konfirmasi keluar dari draf belum tersimpan.

## Pemeriksaan yang harus dijalankan pengguna

```powershell
flutter analyze
flutter test test/attendance_stage1_rules_test.dart test/attendance_stage2_retry_test.dart
flutter test
flutter build apk --debug
flutter build apk --release
flutter build web --release
```

Lakukan uji SQL/RPC secara terarah **setelah** migrasi disetujui: mahasiswa own summary/history/detail; dosen pengampu worklist dan paging roster; PA bimbingan; BAP target assigned/negative; notifikasi current; 51+ peserta pada fixture terisolasi; coverage KRS berubah; pembacaan tanpa domain write; cursor stale PT409. Jangan memakai data produksi/Dante untuk mutasi pengujian.

## Batas bukti dan status jujur

Ini **patch source Tahap 2 yang belum diverifikasi secara runtime**. Lingkungan pembuat paket tidak mempunyai Flutter/Dart maupun PostgreSQL untuk menjalankan compile, migrasi, atau tes Cloud. Tidak satu pun A03/A04/A06/A07/A08/A09/A11 diklaim CLOSED/PASS SRS hanya karena source sudah berubah. Pengujian Tahap 1 dan Tahap 3, terutama matrix caller/race dan review SRS, masih diperlukan.

UI monitoring positif memerlukan sesi presensi final sah untuk rincian; database kosong dapat memberikan hasil baca kosong tanpa menjadi bug. Simpan `USERS.md` milik proyek, namun hindari kredensial aktif dalam dokumentasi publik.
