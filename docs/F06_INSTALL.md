# F-06 — Cara memasang patch dokumentasi saja

**Paket:** `F06_SRS_Rev5_Documentation_PATCH_Changed_Files.zip`  
**Baseline:** `campus_app_review_20261128_152151.zip`  
**Perubahan:** hanya `README.md` dan `docs/**/*.md`. **Tidak** menyertakan `USERS.md`, source `.dart`, migrasi `.sql`, akun atau kredensial.

1. Cadangkan proyek atau buat commit/branch sementara sebelum *replace* dokumen. **Jangan mengganti keseluruhan source** dengan arsip ini.
2. Ekstrak ZIP. Dari folder hasil ekstraksi, salin **isi** `campus_app/` ke root proyek `campus_app/` milikmu dengan tetap mempertahankan path relatif. **Replace** hanya dokumen yang sudah ada; berkas di `docs/history/`, `docs/m2_rev5_operasional_aktif.md`, `docs/f6_srs_audit_handoff.md`, dan `docs/F06_INSTALL.md` adalah tambahan baru.
3. `project_progress.md` tidak terdapat dalam ZIP, sesuai keputusan untuk menunggu audit SRS.
4. Verifikasi di VS Code: `git status --short`, `git diff --check`; periksa markdown tautan `README.md` → `docs/m2_rev5_operasional_aktif.md` → `docs/f6_srs_audit_handoff.md`.
5. **Tidak perlu** `flutter pub get`, `flutter analyze`, `npx supabase db push`, atau reset Cloud **hanya untuk pemasangan patch dokumentasi**. Pengujian Flutter/SQL sebelumnya tidak berubah oleh patch, tetapi full regression tetap di Planning 8.
6. Sebelum dikirim ke Sol 6.1, buat paket **source terbaru yang sudah disanitasi**. ZIP review mentah dari pengguna mengandung `USERS.md` berisi password; **jangan** unggah ulang ZIP mentah tersebut. Pastikan `.env`, file key/token, cache dan konfigurasi pribadi tidak ikut.

**Penerimaan F-06 secara dokumentasi:** satu panduan aktif jelas, dokumen lama diberi status historis, alur dan limit tidak lagi bertentangan, kredensial tidak dicantumkan pada patch. **Belum** berarti SRS disetujui atau Planning 8 sudah PASS.
