# Campus App — SIAKAD FASILKOM Esa Unggul (Simulasi)

**Baseline aktif:** M2 November 2026 · **SRS Revisi 5** · 28 November 2026 (Asia/Jakarta). Aplikasi Flutter dengan Supabase untuk proyek/simulasi akademik. **Bukan** layanan atau keputusan resmi universitas; tidak memproses pembayaran bank sungguhan. **Panduan utama:** [docs/m2_rev5_operasional_aktif.md](docs/m2_rev5_operasional_aktif.md).

> **Status:** Implementasi Planning 1–7 serta koreksi Cloud F-01/F-02/F-04/F-05 sudah dicatat/diperiksa terarah. F-03 dikecualikan dari scope fitur simulasi, **bukan** pengecualian menjaga kredensial. F-06 adalah konsolidasi dokumen ini. **F-07 dan Planning 8 (full regression, uji langsung multi-akun/device, PDF/calendar, build, penerimaan) belum selesai**. Jangan menyatakan M2 100% diterima atau siap produksi. `project_progress.md` baru diperbarui setelah audit SRS ulang.

## Fitur aktif dan rujukan

- **Akun M1:** Login Supabase Auth, pemulihan OTP sesuai mode akun, sesi absolut 30 menit, profil/biodata privat. Riwayat penerimaan M1 adalah **ACCEPTED WITH TEST EXCEPTIONS** (empat kasus). [Dokumen M1](docs/m1_account_foundation.md).
- **Akademik M2:** Registrasi semester, pembayaran QRIS/transfer BCA *simulasi*, KRS, jadwal, revisi, notifikasi, kalender/ICS, katalog dan ekivalensi sesuai data. KRS Dante demo: **7 mata kuliah/19 SKS**; peristiwa realisasi **bukan** presensi resmi. [Workflow dan status](docs/m2_rev5_operasional_aktif.md).
- **Izin Online Cloud:** Dante ajukan dari KRS sah → **Herman (PA)** → **pengampu kelas yang tepat**; **Yanto/BAP hanya memantau**. Lampiran **opsional**, maksimal **3 file × 512 KiB** melalui gateway privat. [Panduan Izin Cloud](docs/izin_online.md).
- **Smart Chatbot SIAKAD:** Bantuan internal **deterministik dan baca-saja**, pilihan jadwal harian/mingguan/bulanan/UTS-UAS, data akun/periode via Supabase. **Ollama tidak wajib.** [Panduan chat aktif](docs/smart_chatbot.md).
- **Dokumen historis:** Riwayat M1, Planning 6–7 dan Ollama lama tetap tersedia dan diberi penanda; jangan ikuti instruksi deployment lama tanpa membandingkan dengan [panduan aktif](docs/m2_rev5_operasional_aktif.md).

## Menjalankan di Windows / VS Code

Buka folder **`campus_app` sebagai workspace**, bukan induk `Repositories`. Untuk menjalankan chatbot SIAKAD tanpa memicu unduhan Ollama melalui pengait terminal lama yang mendukungnya:

```powershell
$env:CAMPUS_SKIP_AI = '1'
flutter pub get
flutter analyze
flutter run -d chrome
```

Koneksi Supabase memerlukan akses internet. Android memerlukan Android SDK; iOS memerlukan macOS/Xcode. Akun demo dan penugasan harus sudah diprovisikan pada Supabase Authentication/Cloud target. **Salinan ZIP ini tidak melakukan provisioning otomatis.**

## Verifikasi dan handoff SRS

```powershell
flutter analyze
flutter test test/siakad_chat_test.dart
flutter test test/permission_cloud_ui_test.dart
flutter test test/m2_academic_test.dart
```

Perintah ini **belum** dijalankan oleh pekerjaan dokumentasi F-06; jangan mengklaim PASS baru hanya dari penulisan dokumen. Pengujian SQL PGlite dan laporan masa lalu bukan pengganti pengujian live. Lihat [F-06 / SRS re-audit handoff](docs/f6_srs_audit_handoff.md) dan [penerimaan Planning 8](docs/m2_rev5_operasional_aktif.md#8-batas-uji-dan-serah-terima).

## Keamanan dan berbagi source

**Jangan masukkan ke Git/ZIP publik:** `USERS.md`, `.env`, token atau key rahasia, kredensial, `.local-ai`, cache, output build, dan file konfigurasi perangkat lokal. `USERS.md` di **ZIP review sumber yang dikirim untuk F-06** masih memuat catatan password, jadi **ZIP sumber tersebut tidak aman dibagikan ulang** tanpa disanitasi. Gunakan key Supabase **publishable** hanya untuk klien; service-role/secret tetap server-only. Sebelum berbagi sebagai repositori contoh, buat kredensial demo yang aman/unik atau reset jika telah tersebar.

- [Panduan operasional Revisi 5](docs/m2_rev5_operasional_aktif.md)
- [Panduan chatbot aktif](docs/smart_chatbot.md)
- [Panduan Izin Online Cloud](docs/izin_online.md)
- [Handoff F-06 untuk Sol 6.1](docs/f6_srs_audit_handoff.md)
- [Arsip README sebelumnya](docs/history/README_pre_f06.md)
