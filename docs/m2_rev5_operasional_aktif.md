# SIAKAD Campus App — Panduan Operasional Aktif M2, SRS Revisi 5

**Tanggal baseline:** 28 November 2026, Asia/Jakarta  
**Status:** panduan aktif untuk **simulasi akademik** dan audit SRS Revisi 5; **bukan** layanan resmi Universitas Esa Unggul dan **bukan** bukti bahwa Planning 8 sudah lulus.  
**Sumber acuan:** source dalam `campus_app_review_20261128_152151.zip`; audit SRS M2 Revisi 5 (28 November); pemeriksaan baca-saja Supabase Cloud pada 28 November.  
**Dokumen pengantar:** [README](../README.md), [chatbot](smart_chatbot.md), [izin Cloud](izin_online.md), [handoff F-06](f6_srs_audit_handoff.md).

## 1. Status dan batas penerimaan

- **M1 November:** fondasi akun diterima **dengan 4 pengecualian pengujian** (AT-006/008/044/057); lihat [riwayat M1](m1_account_foundation.md). Jangan menaikkan klaim penerimaannya menjadi tanpa pengecualian.
- **M2 Planning 1–7:** implementasi sesuai ruang lingkup checkpoint pengembangan sudah dilaporkan; itu tidak sama dengan kelulusan sistem secara *end-to-end*.
- **Koreksi SRS:** **F-01** (privasi event/jadwal), **F-02** (tenggat registrasi dan pembayaran), **F-04** (pengampu per kelas), dan **F-05** (sumber konteks profil chatbot) telah diterapkan ke Supabase Cloud serta diverifikasi secara terarah. **F-06** adalah sinkronisasi dokumentasi ini; laporkan sebagai siap untuk **audit ulang independen**, bukan sebagai persetujuan SRS otomatis.
- **F-03:** perubahan khusus sanitasi sumber dahulu diputuskan **di luar scope implementasi fitur** karena proyek simulasi akademik. Pengecualian ini **tidak** membenarkan distribusi kredensial atau pengabaian proteksi file. Wajib keluarkan `USERS.md`, `.env`, token, dan konfigurasi rahasia dari salinan Git/ZIP publik; bila sudah tersebar, ganti password atau token terkait. Jangan mengklaim F-03 PASS keamanan.
- **F-07 dan Planning 8:** regresi penuh pada baseline final, build, perangkat asli/emulator/browser, login/sesi multi-akun, PDF, kalender, privasi lampiran, *end-to-end acceptance* belum dinyatakan PASS. Pengujian langsung di aplikasi tetap diperlukan.
- **`project_progress.md` sengaja tidak diubah oleh F-06.** Perbarui **setelah** hasil audit ulang SRS Sol 6.1 ditinjau dan temuan yang relevan diselesaikan.

**Baseline Cloud terverifikasi, 28 November 2026:** `campus-app` (project ref: `taqmosufhapstehgeonz`), **23 migrasi** sampai `20261128160000_f5_chat_profile_context`, **10 pengguna Auth demo**, KRS Dante **7 mata kuliah / 19 SKS**, serta **7 penugasan pengampu aktif**. Itu adalah angka saat verifikasi, bukan janji tetap untuk setiap *clone* atau tanggal kemudian.

## 2. Komponen dan sumber data

| Komponen | Implementasi aktif | Batasan |
|---|---|---|
| Aplikasi | Flutter, layout responsif dan gaya retro/pixel; `lib/main.dart` → `AuthGate` | Keberadaan kode bukan bukti uji di seluruh perangkat |
| Login/sesi | Supabase Auth melalui Edge Function `login-with-nim`, resolver identitas, masa sesi absolut 30 menit dengan pengamanan server | Akun harus diprovisikan dalam target Cloud; jangan gunakan kata sandi yang terdokumentasi publik |
| Profil M1 | `profiles`, `students` dan tabel biodata pribadi | Identitas dasar terpisah dari konteks registrasi M2 |
| Akademik M2 | `SupabaseAcademicRepository`, `m2_snapshot`, RPC perintah/review dan periode semester | `m2_snapshot` dapat merekonsiliasi status, **bukan** sumber yang digunakan chatbot read-only |
| Registrasi/keuangan/KRS | Periode, pemberitahuan, tagihan, alokasi/rekonsiliasi, QRIS/BCA **simulasi**, KRS approved dan jadwal | **Tidak memindahkan uang bank sungguhan**; pembayaran/konfirmasi adalah sandbox/prosedur simulasi |
| Jadwal, notifikasi, kalender | Query jadwal yang memfilter visibilitas, event terbit, pengingat; ekspor kalender dan integrasi perangkat sesuai fitur yang tersedia | Realisasi pertemuan bukan presensi resmi; kalender/native memerlukan tes Planning 8 |
| Surat Izin Online | `SupabasePermissionRepository`, `m2_permission_inbox`/`m2_permission_command`/`m2_permission_file`, gateway `permission-file`, Storage privat | Pisahkan dari **cuti semester** (`m2_leave_requests`) dan dari modul izin lokal lama |
| Chatbot SIAKAD | `ChatController` dengan mode `siakadOnly`, `CampusAnswers`, `SupabaseCampusChatRepository` memakai RPC **baca-saja** | Chat aktif bukan AI generatif umum, bukan Ollama wajib, bukan alat mutasi data |

Untuk struktur dan detail akademik lama yang masih relevan, lihat [M2 workflow](m2_academic_workflow.md). Riwayat fitur lama tetap tersedia pada dokumen arsip/historis, bukan sebagai instruksi operasional aktif.

## 3. Akun dan kewenangan DEMO

| Peran | Identitas demo / login | Fungsi |
|---|---|---|
| Mahasiswa | Dante / `20240801001` | Data milik sendiri, registrasi/pembayaran simulasi/KRS/jadwal, mengajukan dan memantau izin |
| Dosen PA | Herman Suyanto / `0221028503` | Keputusan tahap **PA** bagi mahasiswa/kelas sesuai penugasan |
| Pengampu CSF101 | Andika Prasetyo / `0314119001` | Keputusan pengampu hanya kelas CSF101 DEMO-R |
| Pengampu lain | Bagas `0314990102` (CSF102); Ratna `0314990103` (CSF103); Dimas `0314990104` (CSF104) | Keputusan pengampu hanya pada kelas masing-masing |
| Pengampu lain | Samuel `0314990202` (MKU102); Putri `0314990207` (MKU107); Olivia `0314990211` (MKU111) | Keputusan pengampu hanya pada kelas masing-masing |
| Petugas BAP | Yanto Kurniawan / **`bap-demo-1`** | **Memantau** status/administrasi izin, **bukan** menyetujui/menolak izin sebagai BAP |

Nomor dosen baru merupakan **ID login fiktif**, bukan NIDN resmi. **Jangan gunakan** alias historis `112233`, `BAP001`, atau `DOS001/DOS002` sebagai akun aktif. Simpan password hanya pada penyimpanan pribadi yang aman, bukan Git, Markdown yang dibagikan, atau paket review. Nama dan role yang tampak pada UI tidak menggantikan pemeriksaan penugasan server.

## 4. Registrasi semester, keuangan, dan jadwal

- KRS **7 mata kuliah / 19 SKS** milik Dante pada semester demo `2026-1` harus tetap dipertahankan. Cek angka sesudah migrasi; jangan reset atau mengubah transaksi demi mencapai hasil tes.
- Jendela registrasi/KRS dan tenggat pribadi menggunakan waktu server serta batas bisnis di Cloud. F-02 mencegah tenggat pribadi memperpanjang jendela akademik secara diam-diam. Registrasi yang tidak konsisten perlu peninjauan petugas, bukan pemaksaan tanggal lewat perangkat.
- Tagihan, QRIS, serta transfer rekening BCA dipakai sebagai **simulasi pembayaran**; langkah scan/transfer pada contoh tidak berarti transaksi perbankan nyata. Status *pending*, *review*, *paid* memiliki arti berbeda.
- Jadwal harian/mingguan/bulanan/UTS/UAS dari Cloud hanya memuat konten yang sah diterbitkan dan boleh dilihat akun tersebut. Perubahan jadwal perlu ditangani juga pada salinan kalender yang sudah diekspor; sinkronisasi dua arah tidak diklaim tersedia.
- KHS/IPK/IPS/presensi resmi yang belum ada dinyatakan **belum tersedia**, bukan disimpulkan dari jumlah pertemuan, KRS, atau invoice.

## 5. Surat Izin Online Cloud — alur yang benar

1. Dante masuk; buka **Izin Online**, pilih kelas/pertemuan dari **KRS disetujui** yang tampil melalui backend, tulis alasan dan **buat draf**. Tanggal/pertemuan bukan isian kode dosen manual.
2. Bukti lampiran **opsional**: PDF/JPG/JPEG/PNG, **1–524.288 byte (512 KiB) per file, maksimal 3 lampiran aktif**. Unggah melalui gateway `permission-file` setelah draf terbentuk; berkas disimpan privat. Bukan batas 5 MB modul lokal lama.
3. Mahasiswa memeriksa draf, kemudian **mengajukan**. Backend menguji ulang sesi, pemilik, KRS, publikasi event, penugasan PA/pengampu, versi, dan konflik status.
4. **Herman (PA)** menerima tahap pertama: setuju → `pending_instructor`; tolak → `rejected_pa` terminal. **Pengampu kelas yang tepat** kemudian dapat menyetujui atau menolak setelah keputusan PA; menolak → `rejected_instructor` terminal.
5. **Yanto (BAP)** memiliki kapasitas pemantauan sesuai penugasan; BAP **tidak** memiliki tombol/otoritas keputusan. Audit, notifikasi, dan tanda baca mengikuti server.
6. Pengajuan final/terkirim dan lampiran dilindungi backend; unggahan/unduhan memeriksa akses pada waktu permintaan. Logout dan restart tidak menghapus data izin Cloud, tetapi draf input di form yang belum tersimpan dapat hilang.
7. **Tidak** otomatis mengubah presensi kehadiran, status cuti semester, nilai, atau menjadikan surat sebagai keputusan resmi universitas.

Detail aktif: [panduan Izin Cloud](izin_online.md); rekam jejak implementasi dan SQL: [Planning 6](m2_permission_backend.md).

## 6. Smart Chatbot SIAKAD (read-only)

- Chat aktif hanya mencakup informasi internal: profil, registrasi/cuti, KRS/SKS, KHS/IPK (jika tersedia), jadwal, presensi/realisasi, pembayaran, kurikulum/ekivalensi, izin dan prosedur. Ketik `jadwal` untuk opsi **hari ini / minggu ini / bulan ini / UTS-UAS**.
- Setiap pilihan diproses ulang sesuai sesi aktif; jawaban menampilkan sumber serta waktu baca (WIB). Jangan menganggap label pembacaan sebagai audit keamanan penuh.
- Identitas dasar dari profil/mahasiswa M1; **angkatan, semester, kampus aktif** dari registrasi M2; **PA izin** dari penugasan izin yang aktif. Jika profil M1 dan PA penugasan berbeda, tampilkan sesuai konteks masing-masing, tanpa menimpa metadata lama.
- Chat tidak memanggil RPC mutasi `m2_command` ataupun `m2_snapshot` yang merekonsiliasi status. Chat tidak mengirim pembayaran, mengubah KRS, memberikan izin, atau membocorkan akun lain.
- **Ollama tidak diperlukan** untuk chatbot SIAKAD aktif. Sisa kode/model AI lokal berhubungan dengan jalur historis/penyuntingan draf opsional; pengait terminal Windows bisa mencoba menyiapkannya saat `flutter run` kecuali dilewati sesuai panduan. Jangan samakan pengait pengembangan dengan dependensi fitur SIAKAD.
- Baca [panduan chatbot aktif](smart_chatbot.md) dan [catatan setup Ollama opsional/historis](local_ai_autostart.md).

## 7. Cara menjalankan dan verifikasi, tanpa mengubah Cloud

Prasyarat: Flutter/Dart kompatibel dengan `pubspec.lock`, Android SDK untuk Android, dan Node.js untuk CLI `npx`. Buka direktori root `campus_app`, **bukan** direktori `Repositories` induknya. Konfigurasi koneksi Supabase memakai kunci publik klien; jangan pernah memasukkan `service_role` ke Flutter/ZIP.

```powershell
$env:CAMPUS_SKIP_AI = '1'   # hindari pengait unduh Ollama pada terminal yang mendukungnya
flutter pub get
flutter analyze
flutter test test/siakad_chat_test.dart
flutter test test/permission_cloud_ui_test.dart
flutter test test/m2_academic_test.dart
```

Tes Flutter di atas adalah tes lokal terarah; bukan bukti hasil koneksi live setiap aktor. Pengujian SQL dengan PGlite juga lokal/in-memory; contoh:

```powershell
deno test --cached-only --allow-read --allow-env --allow-sys tool/f4_instructor_sql_test.ts
```

Gunakan `npx supabase --version`, `npx supabase migration list`, atau `npx supabase db push --remote --dry-run` **hanya bila perlu audit migrasi**. **F-06 tidak membutuhkan migrasi, SQL push, reset database, atau deploy Edge Function**. *Dry-run* tidak mengeksekusi SQL; *db push* sungguhan mengubah Cloud dan memerlukan persetujuan eksplisit.

## 8. Batas uji dan serah terima

- Masuk **Planning 8** untuk full regression UI, login beberapa akun yang berbeda pada web/Android, keputusan PA/pengampu, pengawasan BAP, isolasi lampiran, sesi kedaluwarsa, kehilangan jaringan, status registrasi dan pembayaran, PDF native, kalender/ICS, serta build APK/web.
- Catat untuk tiap kasus **ID SRS, baseline, aktor, expected/actual, PASS/FAIL/BLOCKED/NOT RUN, bukti aman, retest**. Hasil SQL in-memory **bukan** pengganti pengujian otorisasi nyata di Cloud atau perangkat.
- Review [handoff F-06](f6_srs_audit_handoff.md) sebelum menyerahkan ZIP sanitasi kepada chat SRS Sol 6.1. Jangan menyatakan M2 *accepted 100%* atau siap produksi sampai seluruh kriteria relevan diuji dan keputusan penerimaan disahkan.
