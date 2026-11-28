# Izin Online Cloud — Panduan Aktif M2, SRS Revisi 5

> **Dokumen aktif F-06, 28 November 2026.** Pada sesi nyata Supabase, aplikasi memakai `SupabasePermissionRepository` dan penyimpanan Cloud. Ini **bukan** alur lokal lama `BAP001`/`DOS001` dan **bukan** keputusan resmi kampus. Baca [panduan operasional](m2_rev5_operasional_aktif.md); desain lama tetap disimpan di [arsip Izin Online lokal](history/izin_online_local_legacy.md).

## Aktor dan akun demo

- **Dante** (NIM `20240801001`) — mahasiswa, pemilik pengajuan.
- **Herman Suyanto** (ID `0221028503`) — PA (*Pembimbing Akademik*) berwenang melakukan keputusan tahap pertama untuk penugasan yang berlaku.
- **Andika Prasetyo** (`0314119001`, CSF101) dan **enam pengampu lainnya** (CSF102, CSF103, CSF104, MKU102, MKU107, MKU111) — hanya menyetujui/menolak kelas yang ditugaskan; lihat [pemetaan F-04](f4_instructor_onboarding.md).
- **Yanto Kurniawan** (`bap-demo-1`) — petugas BAP (*Biro Administrasi Pembelajaran*) yang **memantau**, **tidak** membuat keputusan persetujuan/penolakan.

ID baru bukan NIDN universitas resmi. Login autentikasi melalui Supabase. Jangan menempelkan password pada dokumen ini atau ZIP review; `112233`, `BAP001`, `DOS001/DOS002` hanya referensi versi historis dan **tidak berlaku**.

## Alur mahasiswa — PA — pengampu

1. Login Dante → **Izin Online** → **Buat draf izin**. Pilih kelas dan **pertemuan yang dipublikasikan** dari KRS disetujui; isikan alasan minimal tiga karakter. Tidak memasukkan NIM/dosen/kelas bebas.
2. Aplikasi menyimpan draf melalui `m2_permission_command('create', ...)` dengan *request key* stabil. Respons yang tidak pasti ditangani dengan pembacaan ulang/retry tanpa menciptakan pengajuan lain.
3. **Opsional**: unggah PDF/JPG/JPEG/PNG, **1–524.288 byte (512 KiB) per file**, maksimal **3 lampiran aktif** dalam satu pengajuan. Upload lewat Edge Function `permission-file` dan metadata privat; file tidak dikirim ke chatbot.
4. Mahasiswa **Ajukan** (`submit`): backend memeriksa ulang kepemilikan, sesi, KRS, publikasi event, PA dan pengampu terkait serta versi. Status berpindah ke `pending_pa`.
5. **Herman/PA** memutuskan dengan alasan: `approve` → `pending_instructor`, `reject` → `rejected_pa`. **Dosen pengampu tepat kelasnya** memutuskan **setelah PA setuju**: approve → `approved`, reject → `rejected_instructor`.
6. **Yanto/BAP** melihat inbox/riwayat sesuai kewenangan tetapi tidak memiliki perintah keputusan; audit dan notifikasi disimpan di Cloud. Tanda baca notifikasi merupakan status terpisah.
7. Mahasiswa memantau status hingga final, tanpa mengubah presensi otomatis dan tanpa menjadikan surat dokumen kampus resmi.

## Batas, privasi, dan kegagalan

- Lampiran bersifat **opsional**; batas 512 KiB berlaku **per berkas** bukti izin Cloud, berbeda dari draf/izin lokal versi terdahulu yang memakai 5 MB. File yang terunggah tidak otomatis tervalidasi sah secara administratif. Akses file diperiksa saat unduh melalui gateway yang mensyaratkan sesi dan penugasan yang sah.
- Penolakan PA atau pengampu bersifat terminal pada versi alur sekarang. Pengampu kelas CSF102 tidak boleh mengambil keputusan izin CSF103; BAP tidak dapat melakukannya sebagai pengganti dosen.
- Cuti semester (`m2_leave_requests`) **bukan** Surat Izin Online satu pertemuan. Surat izin **tidak** otomatis menandai hadir, memberi nilai, atau mencatat cuti.
- Backend mengatur isolasi pengguna, versi/konkurensi, idempotensi, publikasi jadwal, dan akses attachment. Tes lokal bukan pengganti verifikasi login, pergantian akun, restart, upload/download, dan akses HTTP nyata.
- Modul lokal legacy (`LeaveRepository`, `LeaveForm`, `LeavePdf`) hanya dipakai fixture/preview tanpa backend Supabase; jangan mengikuti petunjuk `Ajukan ke BAP`, `BAP001`, atau perkuliahan manual ketika menguji aplikasi Cloud.

## Struktur source dan checkpoint

- UI: `lib/features/leave/permission_page.dart`, `permission_form.dart`, `permission_evidence.dart`.
- Repository/gateway: `lib/features/leave/permission_repository.dart`, `supabase/functions/permission-file/`.
- Server/RPC: migrasi `m2_class_permissions`, `m2_permission_evidence`, `m2_permission_login_resolver`, `m2_event_visibility` dan binder pengampu `f4_demo_instructor_bindings`.
- Riwayat SQL checkpoint: [Planning 6](m2_permission_backend.md); onboarding dosen: [F-04](f4_instructor_onboarding.md).

```powershell
flutter analyze
flutter test test/permission_cloud_ui_test.dart
```

**Masih Planning 8:** login multi-akun, keputusan lewat UI/device, penolakan lintas kelas, logout/sesi kedaluwarsa, upload 512 KiB, preview PDF, read-after-restart, keamanan Storage HTTP, notifikasi, dan regresi build/web/Android pada baseline final. Jangan klaim uji end-to-end sudah PASS sebelum dijalankan.
