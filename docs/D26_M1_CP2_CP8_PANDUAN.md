# Desember 2026 — paket integrasi presensi simulasi (CP2–CP8)

> **STATUS: SOURCE PATCH / BELUM DIUJI DI MESIN PENGGUNA, BELUM MIGRASI CLOUD.**
> Ini implementasi awal terintegrasi dari ZIP `campus_app_review_20261209_215340.zip`,
> bukan bukti 100% ACCEPTED atau final semua 31 AC. Perubahan cloud harus diuji dan disetujui pengguna.

## 1. Isi paket dan tujuan

- Migrasi baru `supabase/migrations/20261209221500_d26_m1_attendance.sql`: tiga tabel private, guard role/session, RPC, command audit, izin approved, notifikasi.
- `lib/features/attendance/`: repository RPC, layar mahasiswa, layar pengampu, monitoring PA/BAP (filter manual sesuai scope), UUID request.
- Entry point pada halaman Akademik dan menu dashboard; chatbot presensi mengambil own_summary lewat RPC read-only; kategori notifikasi attendance.
- `test/attendance_request_key_test.dart`: pengujian keunikan UUID.
- `tool/d26_m1_attendance_cloud_readonly.sql`: query inspeksi data/GRANT sesudah migrasi.
- **File lama November yang tidak disebut di paket tidak boleh dihapus atau ditimpa.**

## 2. Batas yang harus dilaporkan kepada auditor Sol 6.1

Implementasi berikut masih memerlukan penyempurnaan jika dinilai terhadap kontrak CP1 sepenuhnya:
- Paginasi keyset worklist/own history tersedia, tetapi snapshot version lintashalaman dan pagination roster >50 belum lengkap.
- Editor belum menyediakan preview diff dan tombol refresh roster secara lengkap.
- Koreksi final UI bersifat satu peserta per aksi; penanganan pengakuan izin baru dan review jadwal masih terbatas.
- Monitoring PA/BAP memerlukan input UUID mahasiswa+ID offering manual; belum ada picker/rekap menyeluruh.
- Ringkasan mahasiswa tersedia pada layar Presensi, tetapi kartu angka presensi terpisah di dashboard utama belum ada.
- Pengujian concurrency dua koneksi, matriks caller JWT, error/runtime web+Android, dan seluruh T01–T27 belum dieksekusi.
- Migrasi belum diuji terhadap Cloud aktual; rollback untuk data presensi yang sudah ada tidak boleh berupa DROP.

**Jangan mengklaim `IMPLEMENTATION COMPLETE (100%)` sebelum semua keterbatasan yang menjadi AC wajib diselesaikan dan tes terkait PASS.**

## 3. Urutan terminal PowerShell (pengguna yang menjalankan)

Buka terminal dalam `C:\Users\Marcell\Repositories\campus_app`.

```powershell
# Langkah 0 — cek lokasi dan perubahan; pastikan file lain tidak hilang.
Get-Location
git status --short

# Langkah 1 — format hanya kode baru/revisi (dapat mengubah spacing, bukan logic).
dart format lib/features/attendance lib/features/academic/academic_page.dart lib/features/academic/academic_notification.dart lib/features/dashboard/dashboard_page.dart lib/features/chatbot/campus_chat_repository.dart lib/features/chatbot/campus_chat_answers.dart test/attendance_request_key_test.dart

# Langkah 2 — ambil dependensi yang SUDAH ditetapkan di pubspec.lock.
flutter pub get

# Langkah 3 — lint Flutter/Dart. HARUS No issues found.
flutter analyze

# Langkah 4 — test relevan dahulu.
flutter test test/attendance_request_key_test.dart
flutter test test/m2_academic_test.dart
flutter test test/m2_notification_test.dart
flutter test test/siakad_chat_test.dart

# Langkah 5 — seluruh tes repository; catat error bila ada.
flutter test

# Langkah 6 — build web dan Android (dijalankan setelah tes hijau).
flutter build web
flutter build apk --debug
```

**Jika tes merah:** jangan jalankan `db push` dahulu. Kirim output error + file terkait agar diperbaiki, bukan mematikan tes.

## 4. Supabase Cloud — pemeriksaan dan izin migrasi

Perintah berikut *tidak mengubah Cloud*:

```powershell
# Jalankan dari root repo dan pakai CLI via npx, seperti proyek November.
npx supabase --version
npx supabase migration list
npx supabase db push --remote --dry-run
```

- Pastikan target = `campus-app` dan bahwa dry run menampilkan **HANYA** migrasi Desember yang memang direncanakan (atau jelaskan migrasi lain).
- Pastikan 23 migrasi lama masih cocok, proyek yang dipilih benar, dan data mahasiswa November tetap ada.
- Verifikasi bahwa SQL tidak melakukan DELETE/DROP/RESET pada objek November.
- **Setelah pemeriksaan dry run dan persetujuan eksplisit pemilik**, baru jalankan:

```powershell
npx supabase db push --remote
```

Jangan menjalankan `supabase start` kecuali memang menggunakan Docker untuk database lokal; `--remote` menuju Cloud tertaut.

Kemudian buka Supabase → SQL Editor → jalankan **per bagian** `tool/d26_m1_attendance_cloud_readonly.sql`. Simpan hasil tanpa data kredensial. Hasil minimal: tiga tabel RLS=true, empat RPC publik `anon_execute=false`, tidak ada SELECT/WRITE table grant authenticated langsung, jumlah records awal=0 (untuk instalasi baru).

## 5. Uji akun dan skenario interaksi setelah migrasi

1. Dosen pengampu login → Presensi → pilih event kelas yang sudah dimulai → Buat draf.
2. Dosen ubah H/I/S/A secara eksplisit dan Simpan draf. Status I memerlukan izin approved event+mahasiswa sama; S perlu alasan.
3. Coba final sebelum kelas berakhir → harus ditolak. Setelah berakhir dan semua terisi → final berhasil sekali, audit/notice dibuat.
4. Mahasiswa login → Presensi → lihat riwayat dan persentase H/D, bukan H/jumlah kelas; sebelum final menampilkan belum ada data.
5. Chatbot mahasiswa tanya `presensi saya` → jawab dari own_summary dan menyebut simulasi. Permintaan data akun lain tetap ditolak.
6. Dosen/PA/BAP tanpa assignment yang sesuai tidak boleh melihat/mengubah kelas orang lain. Uji dengan akun simulasi terpisah.
7. Coba save/finalize ulang dengan expected_version lama → harus conflict. Request key sama & payload sama tidak boleh mencatat audit dua kali.
8. Lakukan jadwal cancelled/unpublished, izin approved terlambat dan retest F-02 notifikasi November. Kirim hasil yang gagal untuk perbaikan.

## 6. Pelaporan SRS akhir

Kirim ZIP perubahan + source terbaru yang benar, log analyze/test/build, hasil SQL inspeksi, dan hasil uji per akun ke SRS Sol 6.1. Tanyakan daftar temuan berdasarkan 22 FR, 9 NFR, 31 AC, 27 tes T01–T27; perbaiki FAIL sebelum menandai complete.

**Penting**: `USERS.md` dari source tidak termasuk ZIP patch ini. Bila ingin memublikasikan contoh akun, jangan sertakan password login Supabase yang masih aktif.
