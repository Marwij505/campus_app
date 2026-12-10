# Backend Supabase — SIAKAD FASILKOM (`campus_app`)

Folder ini berisi konfigurasi, skema database PostgreSQL, kebijakan keamanan (*Row Level Security*), serta data awal (*seed*) untuk menghubungkan **Dashboard Dosen (`DOS001` & `DOS002`)**, **Bimbingan Skripsi Before-After**, dan **Portal BAP (`BAP001`)** ke **Supabase**.

---

## Struktur Folder

```text
supabase/
├── config.toml                         # Konfigurasi proyek Supabase lokal (CLI)
├── migrations/
│   ├── 001_initial_schema.sql          # Skema seluruh tabel dosen, mahasiswa, skripsi, & BAP
│   └── 002_rls_policies.sql            # Aktivasi Row Level Security (RLS) & policy akses
├── seed.sql                            # Data awal dummy (DOS001, DOS002, mahasiswa, MK, dll.)
└── README.md                           # Panduan langkah pembuatan database di Supabase
```

---

## Langkah-Langkah Membuat Database di Supabase

### Langkah 1: Buat Proyek Baru di Supabase
1. Buka [https://supabase.com/dashboard](https://supabase.com/dashboard) dan *login*.
2. Klik **New Project**.
3. Pilih *Organization*, isi **Name** (misal: `campus-app-siakad`), buat **Database Password** yang kuat, lalu pilih *Region* terdekat (misal: **Singapore**).
4. Klik **Create new project** dan tunggu ±1–2 menit sampai proyek siap.

### Langkah 2: Jalankan Skema Tabel (`001_initial_schema.sql`)
1. Di menu sebelah kiri Supabase Dashboard, buka **SQL Editor**.
2. Klik **New query**.
3. Salin seluruh isi file `supabase/migrations/001_initial_schema.sql`, tempel ke editor, lalu klik **Run** (atau `Ctrl + Enter`).
4. Pastikan muncul pesan `Success. No rows returned`.

### Langkah 3: Aktifkan Row Level Security (`002_rls_policies.sql`)
1. Buat *query* baru di **SQL Editor**.
2. Salin seluruh isi file `supabase/migrations/002_rls_policies.sql`, tempel, lalu klik **Run**.
3. Cek menu **Table Editor** di sidebar kiri — seluruh tabel (`lecturers`, `students`, `thesis_advisees`, `thesis_revision_diffs`, `course_masters`, dll.) sudah muncul dengan ikon gembok RLS aktif.

### Langkah 4: Isi Data Awal (`seed.sql`)
1. Buat *query* baru di **SQL Editor**.
2. Salin seluruh isi file `supabase/seed.sql`, tempel, lalu klik **Run**.
3. Buka **Table Editor** → pilih tabel `lecturers` dan `thesis_revision_diffs` untuk memastikan data `DOS001`, `DOS002`, dan contoh revisi *Before-After* sudah masuk.

### Langkah 5: Ambil Kredensial API untuk Flutter
1. Di Supabase Dashboard, buka **Project Settings** (ikon gerigi di kiri bawah) → **API**.
2. Catat dua nilai ini untuk dihubungkan ke Flutter (`supabase_flutter`):
   - **Project URL** (contoh: `https://xxxxxx.supabase.co`)
   - **anon / public key**

---

## Langkah Menghubungkan ke Aplikasi Flutter (`campus_app`)
1. Tambahkan package `supabase_flutter` di `pubspec.yaml`:
   ```bash
   flutter pub add supabase_flutter
   ```
2. Inisialisasi di `lib/main.dart` sebelum `runApp(...)`:
   ```dart
   await Supabase.initialize(
     url: 'PROJECT_URL_KAMU',
     anonKey: 'ANON_KEY_KAMU',
   );
   ```
3. Ganti pemanggilan `LecturerDemoData` / `BapDemoData` secara bertahap dengan *repository* yang melakukan `.from('nama_tabel').select()` atau `.update(...)` ke Supabase.
