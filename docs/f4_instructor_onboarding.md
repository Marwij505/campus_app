> **STATUS TERBARU (F-06 / 28 November 2026): F-04 SUDAH DITERAPKAN KE CLOUD DAN DIAUDIT SECARA TERARAH.** Enam akun Auth demo telah dibuat, migrasi `20261128150000_f4_demo_instructor_bindings.sql` tercatat; tujuh pemetaan pengampu aktif, KRS Dante 7/19 SKS. Bagian **status paket** dan instruksi *push* di bawah adalah **panduan pre-deployment historis**, bukan pekerjaan yang perlu diulang. **Jangan menjalankan ulang skrip penugasan pada Cloud yang sama.** Pengujian UI multi-akun dan penerimaan aplikasi tetap Planning 8. Baca [operasional aktif](m2_rev5_operasional_aktif.md).

---

# F-04 — Pengampu DEMO-R (M2 November 2026)

**Status paket:** siap diaudit dan diuji lokal; **belum diterapkan ke Supabase Cloud**. Tidak ada password/kunci API dalam paket. Ini program simulasi akhir mata kuliah, bukan representasi pengampu resmi Universitas Esa Unggul.

## 1. Batas cakupan sesuai SRS

Sumber: audit SRS Revisi 5, temuan F-04; hanya **tujuh offering dalam KRS approved Dante** semester `2026-1`, kelas `DEMO-R`, *track regular* yang masuk F-04. Lima offering lain, termasuk pilihan pendidikan agama yang tidak diambil Dante, tidak disentuh.

| Kelas | Mata kuliah | Dosen demo / status |
|---|---|---|
| CSF101 | Dasar Sistem Informasi | Andika Prasetyo, S.Kom., M.Kom. — **sudah dipetakan**, diverifikasi saja |
| CSF102 | Algoritma dan Pemrograman | Bagas Setiawan, S.Kom., M.Kom. — baru |
| CSF103 | Aljabar Linier dan Matriks | Ratna Puspitasari, S.Si., M.Si. — baru |
| CSF104 | Matematika Diskrit | Dimas Mahendra, S.Kom., M.Kom. — baru |
| MKU102 | Pendidikan Agama Kristen | Samuel Pratama, S.Pd., M.Pd. — baru |
| MKU107 | Pendidikan Pancasila | Putri Lestari, S.Pd., M.Pd. — baru |
| MKU111 | General English | Olivia Hartono, S.S., M.Hum. — baru |

Nama baru, alamat email dan nomor login di bawah merupakan **data fiktif untuk demo**. Angka login **bukan NIDN resmi**.

## 2. Buat akun Auth setelah persetujuan pemilik proyek

Pada **Supabase Dashboard → Authentication → Users → Add user → Create new user**, buat **enam** akun *dummy* terpisah. Gunakan opsi konfirmasi langsung (*Auto Confirm User*, bila tersedia), bukan mengundang orang sungguhan. Tetapkan kata sandi kuat yang unik untuk masing-masing akun melalui UI administrator. **Jangan taruh password di SQL, Git, ZIP, README, atau `USERS.md` yang dibagikan.**

| Kelas | Email simulasi (cocokkan persis) | ID login demo 10 digit |
|---|---|---|
| CSF102 | `dosen.csf102@example.com` | `0314990102` |
| CSF103 | `dosen.csf103@example.com` | `0314990103` |
| CSF104 | `dosen.csf104@example.com` | `0314990104` |
| MKU102 | `dosen.mku102@example.com` | `0314990202` |
| MKU107 | `dosen.mku107@example.com` | `0314990207` |
| MKU111 | `dosen.mku111@example.com` | `0314990211` |

`example.com` adalah domain contoh; **jangan** mengandalkan pengiriman email pemulihan. Jika Supabase menolak domain contoh, gunakan alamat dummy yang kamu kuasai dan **ubah email pada manifest SQL serta fixture tes** sebelum pengujian. Akun demo dimaksudkan memakai Forgot Password *Mode Demo* tanpa email, sama seperti Andika.

> Jangan memberikan peran `finance`, `academic`, `validator`, `bap`, atau hak staf global kepada enam akun ini. Pengesahan surat izin hanya melalui `private.m2_permission_instructors` untuk *offering* yang tepat.

## 3. Pasang file patch dan tes terminal

Salin folder `campus_app/tool` dan `campus_app/docs` dari ZIP ke root `campus_app`; karena semua file dalam paket ini **baru**, tidak perlu me-*replace* file Dart/SQL lama.

Pada terminal `C:\Users\Marcell\Repositories\campus_app`:

```powershell
deno test --cached-only --allow-read --allow-env --allow-sys tool/f4_instructor_sql_test.ts
flutter analyze
```

**Hasil target:** tes PGlite F-04 lulus; `flutter analyze` tetap `No issues found`. Tes PGlite berjalan pada database memori sementara dan **tidak** mengubah Cloud. Bila test gagal, **jangan** deploy.

## 4. Audit Cloud dan rilis migrasi

1. Sebelum mengubah Cloud, di SQL Editor jalankan `tool/f4_audit_instructors.sql` (**hanya SELECT**) dan simpan hasilnya. Target pra-F-04: satu kelas dipetakan, enam belum.
2. Setelah *keenam akun Auth sudah benar-benar ada* dan terkonfirmasi, buat migrasi dengan `npx supabase migration new f4_demo_instructor_bindings`. CLI membuat nama file bertanggal di `supabase/migrations/`.
3. **Copy seluruh isi** `tool/f4_bind_demo_instructors.sql` ke file migrasi baru tersebut. Jangan mengubah migrasi F-01/F-02 yang sudah diterapkan. Jangan masukkan password atau service-role key.
4. Dari root proyek jalankan `npx supabase db push --remote --dry-run`, pastikan **hanya** migrasi F-04 baru yang pending. Minta tinjauan dan persetujuan sebelum eksekusi Cloud sungguhan.
5. Setelah disetujui: `npx supabase db push --remote`, lalu jalankan lagi `tool/f4_audit_instructors.sql` di Cloud. SQL F-04 mengubah **6 profil + 6 identitas login demo + 6 penugasan + 7 label nama pengampu**, tidak membuat/mengganti akun `auth.users` atau mengedit KRS/transaksi.
6. Target pasca-F-04: tujuh baris `READY`, KRS tujuh mata kuliah/19 SKS, tidak ada akun pengampu dengan hak staf global, serta tidak ada perubahan kelas alternatif.

**Jangan lakukan `supabase db reset`, jangan menjalankan `--include-all`, dan jangan menimpa migrasi lama.** Apabila migrasi gagal, SQL akan me-*rollback* penugasan yang belum lengkap dan hasilnya perlu ditinjau. Jangan mencoba mengulang tanpa melihat error.

## 5. Planning 8: uji nyata yang tetap diperlukan

- Login Dante, buat surat izin untuk CSF101 dan masing-masing enam kelas lain, lalu ajukan → Herman (PA) → dosen pengampu sesuai kelas → Yanto (BAP) hanya memantau.
- Coba dosen pengampu CSF102 menyetujui izin CSF103 (harus ditolak), dosen non-penugasan (harus ditolak), sesi kedaluwarsa (harus ditolak), akses langsung tabel privat (harus ditolak).
- Uji status jadwal menampilkan dosen yang sama dengan pemegang hak persetujuan, notifikasi, audit, pergantian akun, dan login ulang.
- Jika satu kelas sengaja dicabut penugasannya saat fixture terisolasi, `submit` harus ditolak dan mengembalikan penjelasan yang sesuai. **Jangan** mencabut penugasan di Cloud produksi hanya untuk pengujian.
- Bandingkan data inti Dante dan riwayat SQL Cloud sebelum/sesudah. Jangan sebut F-04 CLOSED sebelum migrasi, audit, dan batas pengujian yang disepakati lulus.

**Tidak diubah oleh paket ini:** file Dart/UI, migrasi F-01/F-02, `project_progress.md`, KRS, jadwal waktu/ruangan, kehadiran/presensi, pembayaran, cuti, hak Herman/Andika/Yanto, pengiriman email nyata.
