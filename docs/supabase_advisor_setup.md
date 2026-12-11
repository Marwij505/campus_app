# Backend Supabase Khusus Role Dosen Pembimbing

Integrasi Supabase di proyek ini difokuskan khusus pada **Role Dosen Pembimbing (`DOS002` — Dosen Akademik + Pembimbing TA & PA)**, mencakup:
- Profil dosen pembimbing, mata kuliah diampu, dan jadwal mengajar.
- Mahasiswa bimbingan PA termasuk **Mahasiswa Akhir (Semester 9)**, **clustering peminatan & mata kuliah**, **riwayat grafik IPK/IPS per semester**, dan **notifikasi penurunan IPS beserta alasan & permasalahan mahasiswa**.
- Mahasiswa bimbingan Tugas Akhir (TA), jadwal Sempro/Sidang, dan log bimbingan TA.
- Mutasi langsung ke Supabase untuk **ACC/Revisi KRS PA**, **ACC tahap & progres TA**, serta **pencatatan log bimbingan TA**.

## 1. Siapkan Tabel di Supabase
1. Buka dashboard Supabase project Anda → **SQL Editor**.
2. Salin dan jalankan seluruh isi berkas `supabase/migrations/001_advisor_backend.sql`.
3. Pastikan data seed untuk `DOS002` berhasil masuk pada tabel `advisor_profiles`, `pa_advisees`, `pa_ips_drop_alerts`, dan `thesis_advisees`.

## 2. Jalankan Aplikasi dengan Kredensial Supabase
Ambil **Project URL** dan **anon public key** dari **Project Settings → API**, lalu jalankan:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://PROJECT_ID.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Login menggunakan akun `DOS002` (password `123456`). Jika `--dart-define` tidak diberikan, aplikasi otomatis menggunakan data simulasi lokal (`DemoLecturerRepository`).
