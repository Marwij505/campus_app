# D26-M1 STEP 3C: Authenticated read-only verification

## Batas hasil yang sudah diketahui dari Cloud

- Dua migrasi forward-fix Tahap 1 dan Tahap 2 tercatat di Cloud: `20261211090000`, `20261211120000`.
- Pada pemeriksaan 11 Desember 2026: 7 target monitor BAP terkait KRS approved, 7 offering instruktur aktif, 1 penugasan PA aktif periode `2026-1`.
- Pada pemeriksaan yang sama, data presensi masih **0 session, 0 record, 0 audit**. Karena itu, pengujian autentikasi dan pembacaan kosong tidak membuktikan transaksi final/koreksi, resolver notifikasi, serta monitoring detail final.

## Pemasangan

Ekstrak ZIP delta dan salin folder `tool/` serta `docs/` ke folder root `campus_app`. Jangan menimpa folder proyek secara utuh. Tidak ada migrasi baru pada paket ini.

## Menjalankan

Di PowerShell VS Code dalam root `C:\Users\Marcell\Repositories\campus_app`:

```powershell
.\tool\d26_m1_stage3c_auth_readonly.ps1
```

Jika eksekusi script diblokir karena asal file unduhan, inspeksi isinya dahulu, lalu gunakan `Unblock-File .\tool\d26_m1_stage3c_auth_readonly.ps1` dan jalankan kembali. Jangan menonaktifkan proteksi global hanya untuk ini.

Script meminta secara tersembunyi: Supabase publishable key dan password untuk **BAP Yanto, mahasiswa Dante, dosen pengampu Andika, serta PA Herman**. Tidak ada password atau token yang di-hardcode/disimpan pada file; hasil output hanya PASS/FAIL, kode error, dan jumlah target, tanpa informasi pribadi.

Script hanya memanggil `login-with-nim`, auth `refresh_token`, dan RPC `d26_m1_attendance_read/capabilities`. Tidak ada `d26_m1_attendance_command`, SQL mutasi, seed, atau permintaan detail presensi yang belum ada. Tidak menggunakan akses admin untuk menyamarkan pengujian role.

## Kriteria PASS terbatas

- Peran dan capability dapat dibaca oleh aktor yang sesuai.
- Summary BAP dan PA berhasil pada target yang benar-benar dikembalikan server.
- Permintaan akses lintas-role dan student_id tidak sah ditolak secara eksplisit dengan SQLSTATE `42501`.
- Penolakan limit tidak valid `22023`.
- Mahasiswa berhasil membaca own summary/history (data kosong adalah hasil yang valid).
- Instruktur berhasil memanggil worklist (bisa kosong saat tidak ada kelas eligible).

## Tahap lanjutan yang belum PASS

- Perintah `create/save/final/correct` perlu fixture terisolasi dan verifikasi rollback.
- Koreksi H-ke-null, acknowledgement A-ke-A, event revision, notifikasi, audit before/after serta dua koneksi transaksi masih membutuhkan pengujian yang benar-benar menulis ke fixture dan mengonfirmasi hasilnya.
- `monitor_detail`, `advisor_detail`, `own_detail`, dan notice resolver tidak dapat terbukti positif ketika sesi final belum ada.
- Jalankan perintah mutasi hanya pada lingkungan fixture terisolasi atau sesudah prosedur snapshot + cleanup yang disetujui, bukan pada presensi riil/akun utama.
- Manual acceptance seluruh user journey tetap terpisah.

**Status penutupan:** STEP 3C metadata Cloud PASS terbatas; authenticated read-only menunggu hasil script; transaksi dan concurrency masih NOT VERIFIED. Jangan menandai A01 sampai A12 sebagai CLOSED hanya karena hasil read-only PASS.
