# Project Progress — Campus App / SIAKAD FASILKOM Esa Unggul

**Tanggal audit awal:** 1 November 2026, zona waktu Asia/Jakarta.  
**Pembaruan terakhir:** **11 Desember 2026 (WIB), pasca Stage 4 D26-M1.** Berdasarkan screenshot dan hasil pemeriksaan Cloud terbaru: `flutter analyze` **PASS (0 issues)**; regresi terarah **11/11 PASS**; suite Flutter terbaru **418/418 PASS**; Android debug, Android release, dan web release **3/3 PASS**; migrasi `20261211153000_d26_m1_attendance_paged_scope_forward_fix.sql` **sudah diterapkan**, dengan **27 versi migrasi** tersinkron antara lokal dan remote. Pemeriksaan baca-saja database terbaru menunjukkan **0 sesi/0 catatan/0 audit presensi** serta keberadaan fungsi baca dan command privat. Bukti STEP 3C **18/18 otorisasi PASS** dan STEP 3D **SQL transaksi rollback 0/0/0** tetap berlaku sebagai checkpoint sebelumnya. **Status: siap untuk audit ulang SRS, belum ACCEPTED; pengujian manual aplikasi dikecualikan pada fase ini, race dua koneksi belum terbukti.** Lihat [Bagian W](#w-checkpoint-final-stage-4-d26-m1-11-desember-2026). Bagian V, U dan T adalah kronologi lebih awal pada tanggal yang sama atau sebelumnya.  
**Pembaruan M2 November (historis):** 28 November 2026 — koreksi SRS F-01–F-06 CLOSED dan implementasi Planning 1–7 CLOSED sesuai scope, sedangkan F-07 / Planning 8 tetap PENDING; M2 belum diterima end-to-end. Lihat [Bagian R](#r-checkpoint-final-koreksi-srs-m2--28-november-2026) dan [Bagian Q](#q-penutupan-implementasi-m2-november-2026--planning-1-7).  
**Verifikasi M2 November (historis):** screenshot 28 November 2026 menunjukkan `flutter analyze` **No issues found** dan 48 tes terarah PASS (F-02: 14, akademik: 11, countdown pembayaran/KRS: 23). Ini bukan pengujian CP8 Desember; hasil SDK/build yang lebih baru ada di Bagian T.  
**Repository lokal:** `C:/Users/Marcell/Repositories/campus_app`.  
**Branch aktif:** `marcell-works`.  
**Git HEAD dasar pengerjaan OTP:** `d2e584f61975f793c56da3903d60b7562ca453ce`.
**Versi aplikasi dalam pubspec:** `1.0.0+1`; nama package `campus_app`.  
**Jenis dokumen:** audit kondisi aktual, keputusan pengembangan, dan serah terima.

## Ringkasan eksekutif

> **STATUS OPERASIONAL TERBARU, 11 DESEMBER 2026, PASCA STAGE 4.** Pada source yang diuji, `flutter analyze` **0 issues**, tes regresi terarah **11/11 PASS**, suite penuh **418/418 PASS**, dan **3/3 build Android debug, Android release, web release PASS**. Migrasi paginasi/scope final tanggal 11 Desember diterapkan pada Supabase Cloud; **27/27 versi migrasi lokal dan remote cocok**. Pemeriksaan baca-saja Cloud terakhir: **0 sesi/0 catatan/0 audit presensi**; fungsi internal baca dan command ditemukan. Bukti historis terbaru STEP 3C **18/18 akses lintas peran PASS** dan STEP 3D **rollback SQL strict 0/0/0** tetap terdokumentasi. **Batas:** race dua koneksi belum terverifikasi; manual end-to-end ditunda sesuai keputusan pemilik; audit ulang 22 FR, 9 NFR, 31 AC, 14 BR dan temuan A01-A11 belum ditutup. **Implementasi pada cakupan Stage 4: teknis siap re-audit; status penerimaan milestone: PENDING, bukan ACCEPTED.** [Checkpoint final Stage 4](#w-checkpoint-final-stage-4-d26-m1-11-desember-2026). Bagian V/T adalah snapshot historis.

> **CHECKPOINT HISTORIS D26-M1-CP1 — CLOSED — CONTRACT FROZEN (9 DESEMBER 2026).** Pada tanggal penutupan CP1, kontrak presensi v1 dan audit dokumentasi selesai sesuai kebijakan final pemilik. Enam SELECT Supabase berhasil; keamanan runtime, sumber Rev5/ZIP yang tidak tersedia, Strix dan kredensial historis tetap memiliki pengecualian. [Hasil final](docs/d26_m1_verification.md#8-closure-final--9-desember-2026) dan [handover CP2](docs/d26_m1_cp1_handover.md). **Pernyataan "CP2–CP8 belum dimulai" hanya menggambarkan kondisi 9 Desember, bukan status setelah pengujian 10 Desember.** Status November di bawah tetap historis.

> **STATUS TERBARU — 28 NOVEMBER 2026 (PASCA AUDIT SRS).** Planning 1–7 telah selesai **pada tahap implementasi sesuai scope**, dan koreksi **F-01, F-02, F-03, F-04, F-05, F-06 CLOSED** sesuai bukti audit/penutupan sanitasi. **F-07 / Planning 8 adalah satu-satunya tahap penerimaan yang tersisa**: regresi penuh, build, uji langsung web dan Android, login lintas peran, keamanan runtime, PDF/kalender, dan bukti hasil. **M2 secara keseluruhan belum 100% accepted atau end-to-end PASS.** Status rinci dan batas pembuktian di [Bagian R](#r-checkpoint-final-koreksi-srs-m2--28-november-2026); Bagian Q dan uraian lama merupakan catatan historis.

**Ringkasan final implementasi:** Planning 1 (stabilitas KRS), 2A/2B (notifikasi/countdown), 3A/3B.1/3B.2/3B.3 (fondasi dan harmonisasi UI/UX), 4A/4B (jadwal dan kalender), 5A/5B/5C (audit, katalog berversi, ekivalensi), 6 (Surat Izin Online Cloud empat peran/lampiran privat), dan 7 (chatbot khusus data SIAKAD dengan pilihan interaktif) sudah memiliki implementasi dalam ZIP tertanggal 27 November. Setelah Flutter SDK 3.50.1, migrasi import Material, dan kompatibilitas `printing` lokal, hasil analyzer terbaru bersih serta tes UI foundation/PDF terarah lulus berdasarkan screenshot pengguna. Pembatasan dan daftar penerimaan akhir tetap harus diverifikasi dalam Planning 8.

**Planning 5B — Validasi katalog referensi, 24 November 2026:** migrasi katalog referensi `m2_reference_catalog` **sudah diterapkan** di Supabase Cloud Development. Pemeriksaan baca-saja melalui koneksi Supabase mengonfirmasi lima versi (2012:67, 2017:62, 2019:86, 2022:71, 2026:23), **309** mata kuliah, **442** bukti, delapan sumber, sebelas anggota pilihan agama, **19** tautan ke katalog legacy, serta **nol** aturan/anggota ekivalensi (tidak dibuat tanpa bukti). Tidak ada kode mata kuliah ganda dalam satu versi, mata kuliah tanpa bukti, maupun item karantina berlabel semester 10 dalam katalog. Tabel katalog menggunakan RLS, `anon` tidak dapat `SELECT`, `authenticated` hanya memiliki hak baca dan tidak memiliki hak `INSERT`; RPC `m2_reference_catalog(integer,text)` adalah `SECURITY INVOKER` dan tidak dapat dipanggil `anon`. Dante tetap registrasi 2026 semester 1 aktif, KRS approved 19 SKS dan nol hasil ekivalensi. Migrasi yang semula tersimpan di ZIP sebagai `20261124160759_m2_reference_catalog.sql` **diganti nama lokalnya** menjadi `20261124161345_m2_reference_catalog.sql` agar cocok dengan versi remote. Isi SQL tidak berubah; MD5 remote (tanpa newline akhir) cocok dengan isi lokal. **Tidak ada perubahan Cloud selama verifikasi ini.** Pengujian sesi interaktif pada perangkat, replay impor, `flutter analyze`, full suite/build belum dijalankan ulang; lakukan pada Planning 6. Katalog sumber bersifat referensi, bukan pembukaan KRS lintas tahun; data 2026 tetap parsial dan aturan ekivalensi belum memiliki sumber yang memadai. Planning 5C berikutnya untuk UI katalog dan ekivalensi.

**Planning 5A — Audit & Pemetaan, 24 November 2026:** selesai sebagai audit dokumentasi dan pembacaan Cloud saja. Seluruh 6 PDF (77 halaman) dan 45 screenshot ZIP ditinjau; 597 observasi tersimpan dengan sumber/halaman. Laporan serta rancangan 5B/5C: [docs/m2_5a_mapping.md](docs/m2_5a_mapping.md), dataset di `docs/m2_5a/`. Katalog 2022 tersedia; bukti 2012/2019 berasal dari laporan ekivalensi pribadi, ditambah referensi 2017. **Ekivalensi 2026.pdf tidak ada dalam ZIP aktual; katalog lengkap 2026 dan aturan pasangan ekivalensi belum terbukti.** Cloud memuat 19 mata kuliah berlabel 2026 semester 1–2; Dante tetap semester 1 aktif, KRS approved 7 mata kuliah/19 SKS, nol ekivalensi. Ditemukan 53 kode lintas tahun yang perlu identitas versi terpisah. Tidak mengubah source/database atau menjalankan analyze/test/build. **5B telah dilaksanakan dan diverifikasi sebagian secara baca-saja; 5C belum dimulai.** Batas validasi perangkat 4B dan pengecualian M1 tetap.

**Planning 4B — Kalender & Integrasi Perangkat, finalisasi 24 November 2026:** implementasi selesai dan siap validasi manual. Kalender bulanan memakai grid tanggal, indikator jumlah kegiatan, pilihan tanggal, navigasi bulan/tahun kabisat, hari ini WIB dari snapshot server, serta rincian kuliah/UTS/UAS dan tanggal akademik backend. Deskripsi ekspor memuat nomor pertemuan dan waktu WIB melalui daftar field terbatas; data privat/keuangan tidak disalin. Android tetap membuka formulir kalender atau fallback `.ics`; pengingat dipilih pengguna pada aplikasi kalender, bukan alarm/push otomatis SIAKAD. UID ekspor stabil dan ketukan ganda diblokir selama proses, tetapi impor/penambahan ulang secara sengaja tetap memerlukan pemeriksaan salinan oleh pengguna. **18 tes terarah unik PASS, 0 kegagalan tersisa; analisis lima berkas Dart bersih.** Cloud, data Dante/KRS 19 SKS dan aturan bisnis tidak diubah. Runtime perangkat/import/alarm serta build/full testing belum diverifikasi ulang. Planning 5 belum dimulai.

**Planning 4A — Jadwal Mingguan/Harian, 23 November 2026:** implementasi siap untuk validasi manual. Mingguan memakai grid hari/jam WIB, navigasi pekan, blok sesuai durasi serta rincian saat diketuk. Harian memakai accordion per kelas dengan pertemuan yang diterbitkan, filter semua/hari ini/tanggal, dosen, ruang, rencana dan realisasi. UTS/UAS tersedia terpisah. Seluruh data dan waktu tetap dari snapshot Supabase yang ada; tanggal lewat tidak dianggap realisasi atau presensi. **14 tes terarah unik PASS**, termasuk regresi pengaman ekspor yang sudah ada; analisis empat berkas bersih. Tidak mengubah Cloud, aturan bisnis, data Dante, repository atau kalender perangkat. Planning 4B/5 belum dimulai; runtime perangkat/cloud dan full testing tetap manual.

**Planning 3B.3 — Notifikasi/Registrasi/Kurikulum, 23 November 2026:** implementasi siap untuk validasi manual. Notifikasi memisahkan kategori, status baca, status kewajiban terkini dan riwayat pesan. Registrasi memperjelas semester, jalur, tahapan dan pilihan yang diizinkan backend. Kurikulum mengelompokkan mata kuliah per semester dengan kode, SKS, wajib/pilihan serta alternatif agama; total **SKS katalog** tidak diklaim sebagai SKS KRS mahasiswa. Navigasi dan komponen bersama 3A dipertahankan. Sebanyak **20 tes terarah PASS**; analisis tiga berkas bersih (No issues found). Tidak mengubah Cloud, kontrak backend, data Dante atau aturan bisnis. Validasi perangkat/cloud nyata dan full testing tetap manual; Planning 4/5 belum dimulai.

**Planning 3B.2 — detail Pembayaran/QRIS/Cicilan/KRS, 23 November 2026:** siap untuk validasi manual. Pembayaran memisahkan skema, ringkasan nominal, rincian cicilan dan riwayat transaksi; status memakai teks/warna, nominal berformat rupiah, QR responsif dengan label simulasi, dan referensi BCA tetap berasal dari snapshot. KRS menampilkan status, semester, ringkasan SKS, tahapan dan daftar kelas terpisah; data sah terbaca jelas namun kontrol tetap terkunci. Navigasi 3A dan pemilik state draf tetap; tidak menambah kewenangan revisi/pembatalan KRS mahasiswa. Total 21 tes terarah unik PASS, analisis bersih; render fixture diperiksa. Tidak mengubah backend, nominal/aturan pembayaran, Cloud atau data Dante. UI perangkat/cloud nyata serta full testing masih manual. Planning 3B.3/4/5 belum dimulai.

**Planning 3B.1 — detail Dashboard/Biodata, 23 November 2026:** implementasi siap untuk validasi manual. Dashboard menempatkan identitas lebih dahulu, lalu kartu semester dan pembayaran/countdown terpisah, pengingat, serta akses layanan. Profil ringkas memakai tipografi/gradient bersama. Biodata pada layar ringkas menampilkan foto lebih kecil, informasi akademik yang dapat dibuka, menu bagian adaptif dan judul bagian; desktop mempertahankan navigasi samping. Form memakai border, padding dan feedback bersama tanpa mengubah validasi atau penyimpanan. Sebanyak 13 tes terarah PASS dan analisis enam berkas bersih. Tidak mengubah cloud, database, repository bisnis atau data Dante. Runtime perangkat/cloud dan full testing tetap manual. Planning 3B.2 belum dimulai.

**Planning 3A — fondasi UI/UX, 23 November 2026:** siap untuk validasi manual. Tema bersama mengikuti ukuran Smart Chatbot/Izin Online: Space Mono isi 12, keterangan 11, judul fitur 14; font pixel identitas Figma tetap. AppBar merah, tombol/field/chip, panel pixel, latar kampus, spacing dan batas lebar diseragamkan. Biodata memakai panel/latar bersama, judul/nama/avatar lebih proporsional. Tujuh layanan akademik memiliki judul tujuan dan akses dashboard; menu pada HP/teks besar menjadi lembar pilihan, desktop tetap navigasi chip. Satu pemilik state akademik dipertahankan, bukan tujuh repository/rute terpisah, agar draf KRS dan otorisasi tetap utuh. Total 27 tes terarah PASS; analisis bersih dan render fixture diperiksa. Backend, cloud, data Dante dan logika bisnis tidak diubah. Full analyze/test/build serta UI perangkat/cloud nyata masih manual. Planning 3B/4/5 belum dikerjakan.

**Planning 2B — countdown pembayaran, 23 November 2026:** implementasi dashboard siap untuk validasi manual. Tenggat dipilih dari `first_due` yang masih relevan dan cicilan belum dibayar pada invoice aktif; waktu berasal dari `server_now`, berjalan dengan Stopwatch lokal dan ditampilkan dalam WIB. Ticker per detik hanya memperbarui widget; sinkronisasi akademik tetap berkala satu menit dan saat resume, dengan perlindungan respons lama/permintaan berkala tumpang tindih. Status lunas, terlewat, tanpa kewajiban, dan tenggat belum tersedia ditangani tanpa keputusan pembayaran di klien. Total 13 tes terarah PASS; analisis berkas terkait bersih. Tidak mengubah cloud, migrasi, data Dante, kontrak RPC, atau aturan pembayaran. UI perangkat/cloud serta full analyze/test/build masih manual; Planning 3 belum dimulai.

**Planning 2A — notifikasi, 23 November 2026:** implementasi siap untuk validasi manual. Notifikasi membuka detail entitas/periode terkait dengan status terbaru, kategori konsisten, serta status baca melalui RPC yang sudah ada; riwayat pembayaran lama dibedakan dari kewajiban saat ini. Pembukaan detail lintas periode mempertahankan draf KRS yang belum disimpan. Sembilan tes notifikasi dan sepuluh regresi state KRS PASS; analisis tiga berkas notifikasi bersih. Tidak ada perubahan cloud, schema/RLS, seed atau data Dante. Logout/login nyata, UI cloud dan perangkat masih perlu validasi manual. Planning 2B/countdown dan Planning 3 belum dimulai; M2 belum dinyatakan COMPLETED.

**Planning 1 — stabilitas KRS, 22 November 2026:** implementasi Flutter selesai untuk validasi manual, bukan penutupan M2. Draf lokal menyimpan periode, pilihan awal dan versi server asal; refresh otomatis/manual/resume mempertahankan perubahan lokal, sedangkan perubahan server menandai konflik dan memblokir simpan/ajukan sampai pengguna memilih memuat versi server. Pengajuan menyimpan pilihan terbaru dahulu, memeriksa hasil/versi, lalu mengajukan melalui RPC yang sama. Navigasi keluar, logout, pergantian periode dan reload/penutupan tab browser dilindungi selama perubahan berisiko hilang. Tidak ada perubahan database, migrasi, seed, repository RPC, atau data Dante. Bukti: 10 tes state KRS + 10 regresi akademik PASS; analisis terarah berkas yang diubah bersih. Pengujian UI cloud dua sesi, dialog browser dan full analyze/test/build tetap manual. Planning 2 belum dimulai dan memerlukan instruksi berikutnya.

**Checkpoint waktu M2 — 22 November 2026:** migrasi `20261122081130_m2_server_clock.sql` sudah diterapkan dengan izin pengguna ke `campus-app` (`taqmosufhapstehgeonz`). Kedua registrasi Dante memakai waktu server aktual, tampilan Asia/Jakarta, data/pembayaran tetap simulasi; jam fixture hanya untuk pengujian terisolasi. Seluruh 14 nama/versi migrasi lokal/cloud cocok. 58 assertion RPC/RLS rollback PASS; 32 fingerprint data, identitas Auth, kebijakan RLS/ACL dan fungsi lain tetap identik sebelum/sesudah migrasi serta sesudah tes. KRS, transaksi dan realisasi historis tidak berubah. Validasi source sebelumnya: 207 assertion SQL dan 10 tes akademik PASS. M2 belum COMPLETED; uji UI/perangkat dan pengecualian M1 tetap.

**Periode milestone:** pekerjaan sebelum M1 Penutupan Fondasi Akun dikelompokkan sebagai **Milestones Oktober 2026**. Penutupan Fondasi Akun adalah **M1 November 2026**; sebutan M1 dalam dokumen ini merujuk pada milestone tersebut. Pengelompokan mengikuti periode milestone, bukan perubahan tanggal pelaksanaan: audit, perbaikan lanjutan, dan pengujian awal November tetap memakai tanggal aktualnya.

Campus App adalah aplikasi Flutter untuk Sistem Informasi Akademik Fakultas Ilmu Komputer Universitas Esa Unggul. Fondasi antarmuka responsif, dashboard, menu bertingkat, chatbot lokal, formulir profil, dan simulasi izin sudah tersedia. **Sistem belum merupakan SIAKAD produksi dengan seluruh data akademik terhubung.**

Integrasi cloud mencakup **Supabase Auth, profil, biodata, berkas privat, serta backend akademik M2**. `SupabaseAcademicRepository` membaca RPC cloud untuk registrasi, KRS, jadwal, pembayaran simulasi, dan notifikasi. Seed Dante sudah aktif; alur keputusan staf diuji pada RPC cloud dengan fixture yang di-ROLLBACK, Herman sudah aktif sebagai dosen pembimbing/akademik dan validator; login NIDN serta review Dante lewat UI cloud berhasil. IPK, nilai dan presensi resmi tidak dibuat-buat. Riwayat keuangan membaca proyeksi ledger M2 ditambah student_finance M1, dengan fallback baca M1 hanya jika RPC tidak tersedia. Pembayaran nyata tidak diaktifkan.

Smart Chatbot menggabungkan aturan aplikasi, glosarium, pengenal pesan singkat, jawaban profil dari sesi, dan model Ollama lokal `qwen2.5:1.5b`. Jawaban akademik personal harus menyatakan bahwa data belum terhubung. Profil sendiri dapat dijawab tanpa mengirim profil secara otomatis ke model. RAG, akses data akademik lengkap, dan transaksi layanan melalui AI belum tersedia.

Izin Online mempunyai formulir, validasi, status peninjauan BAP, penerima berdasarkan kode dosen, dan PDF. Namun repositorinya masih **memori proses**, penerima dosen masih contoh, sementara login nyata sudah mendukung NIM mahasiswa serta NIDN petugas M2. Integrasi layanan izin lama belum mengikuti backend M2. Karena itu, alur mahasiswa–BAP–dosen lintas akun/perangkat belum menjadi layanan backend nyata.

Audit awal mencatat **208 tes Flutter lulus** pada 1 November. Perbaikan emulator/nama dan navigasi sebelumnya memiliki bukti historis terpisah di bagian J. Setelah revisi OTP pada 2 November, **seluruh 218 tes Flutter lulus**, `flutter analyze --no-pub` bersih, dan build web berhasil. **15 tes Deno** serta uji SQL OTP dengan rollback pada Supabase juga lulus. Angka subset historis tidak dijumlahkan dengan suite terbaru. **APK debug terbaru berhasil dibangun** memakai JBR 25.0.3 bawaan Android Studio dan cache Gradle terpisah setelah menemui lock/JDK 26; APK OTP ini belum diuji interaktif pada emulator.

Lupa password sekarang memakai kode enam karakter campuran huruf besar dan angka yang diketik di aplikasi. Server memeriksa kelayakan akun, membatasi percobaan, menyimpan HMAC, dan mencabut sesi setelah reset. Migrasi serta Edge Function `password-reset` sudah diterapkan. **Pada 3 November, satu permintaan OTP nyata menghasilkan email berstatus delivered di Resend; format kode sesuai.** Seluruh 218 tes Flutter dan 15 tes Deno kembali lulus, analisis bersih, serta tes SQL OTP lulus dengan rollback. Password pengguna tidak diubah. Reset password dan login ulang nyata melalui aplikasi masih perlu diuji; rincian ada di bagian J dan `docs/password_reset_otp.md`.

Pada dashboard dengan lebar di bawah 600 px, navigasi bawah berurutan **Beranda, Jadwal, Chatbot, Akademik, Profil**. Chatbot menjadi tombol bulat menonjol di tengah. Empat tombol lainnya merupakan pintasan informasi landing page: Beranda menggulir ke awal dashboard, Jadwal ke panel jadwal hari ini, Akademik ke Kemajuan Belajar, dan Profil ke kartu informasi mahasiswa. Tombol tersebut tidak membuka halaman baru. Indikator aktif mengikuti tombol terakhir yang diketuk. Halaman kumpulan menu Akademik dari navigasi bawah sudah dihapus; layanan akademik tetap tersedia melalui Executive Menu. Akses Cepat tetap membuka halaman masing-masing. Halaman lain serta dashboard layar lebar mempertahankan launcher Chatbot kanan bawah.

Nama teknis proyek diseragamkan menjadi `campus_app`, termasuk konfigurasi platform, judul jendela desktop, metadata executable, modul IDE, dan metadata preview lokal. Android/Linux menggunakan `com.example.campus_app`; bundle identifier iOS/macOS menggunakan `com.example.campusApp`. Login nyata sebelumnya dikonfirmasi pengguna pada web; login nyata di emulator, penyimpanan terbaru pada semua perangkat, pemulihan email, dan seluruh format foto masih memerlukan verifikasi.

**Peringatan serah terima (diperbarui M1):** catatan OTP belum di-commit berasal dari audit lama. Pada awal tugas M1, HEAD `733f6bf` di branch `marcell-works` sudah memuat source OTP; working tree hanya mencatat perubahan `AGENTS.md` dan dokumen ini. Patch M1 berikut migrasi lokal dan bukti pengujiannya belum di-commit/push. Tahap awal M1 hanya lokal; pada 10 November pengguna mengotorisasi nomor 1 development dan tiga migrasi M1 serta gateway sudah diterapkan. Merge tetap tidak otomatis menerapkan backend lain atau mengisi secrets Resend.

**M1 November 2026 — implementasi 9–11 November, serah terima 15 November 2026:** RPC transaksi profil/Biodata, konflik PT409, gateway privat, dan ledger development selesai. Uji akun nyata membuktikan profil/foto/berkas, perubahan password, reset/login OTP, revocation, batas lima percobaan, cooldown, resend dan replay. Salinan 270 file dengan cache dependency baru lulus analyze, 248 tes, build web dan APK. Status **ACCEPTED WITH TEST EXCEPTIONS**: 56 kriteria PASS sesuai bukti, 4 diterima dengan pengecualian (tunggu OTP/sesi, perubahan jam perangkat fisik, runtime HP/emulator). Source belum di-commit/push, sehingga clone HEAD lama belum memuat M1. Paket terbaru dan batas lengkap ada di [laporan M1](docs/m1_account_foundation.md); M2/M3 belum dimulai.

**Checkpoint 18 November:** enam migrasi M2 aktif (13 total) dan `login-with-nim` v3 mendukung NIP enam digit; NIM/NIDN lama, rate limit dan sesi absolut tetap. Herman (0221028503) academic+validator; Yanto (112233) finance+reconcile, keduanya Auth buatan pengguna dan email dummy diblokir. Dante tetap satu mahasiswa/19 SKS, dua registrasi, satu invoice/alokasi asli. Uji ruang UAS General English lewat Herman berhasil, notifikasi tampil pada Dante, lalu ruang dipulihkan: revisi 3, dua audit/notifikasi, waktu tetap. Dua permintaan pembayaran HTTP bersamaan pada fixture yang diizinkan mengembalikan ID sama; satu transaksi tersimpan dan seluruh fixture dibersihkan. Delapan assertion isolasi dengan dua sesi nyata PASS. Bug pergantian sesi antar-tab ditemukan dan diperbaiki; 265 Flutter PASS termasuk cakupan NIP; 21 tes Auth PASS sebagai subset, SQL M2 183 assertion PASS, cloud smoke 53 assertion PASS. Analyzer/build web/APK final untuk NIP Yanto PASS; UI pembayaran petugas dan kalender/Android masih perlu dituntaskan. M1 AT-006/008/044/057 tetap pengecualian.

**Checkpoint 19 November:** uji UI cloud lintas Dante–Yanto–Herman lulus untuk bukti/verifikasi pembayaran, aktivasi, draf/pengajuan/pengesahan KRS 19 SKS, serta jadwal sebelum/sesudah sah. Fixture sementara telah dibersihkan dan data asli diperiksa. Seluruh 265 tes Flutter, analyzer, build web/APK final PASS; SQL 183 assertion dan smoke cloud 53 assertion PASS. Kalender eksternal/runtime Android masih diverifikasi; M2 belum diklaim 100% dan empat pengecualian M1 tetap berlaku.

**Checkpoint 22 November — serah terima validasi manual:** source aktual HEAD `7a32493` memuat implementasi M2; working tree bersih sebelum pembaruan dokumentasi ini. Fitur lingkup simulator M2-01–M2-23 sudah tersedia, dengan batas bukti pada matriks penerimaan. Tidak mengulang implementasi, analyzer, tes penuh, build, atau operasi cloud pada checkpoint ini. Bukti sebelumnya: 265 Flutter PASS, 183 assertion SQL M2, 53 assertion cloud rollback, analyzer/build web/APK PASS; UI tiga akun dan runtime Android dasar sudah diperiksa. Status **IMPLEMENTASI SIAP — MENUNGGU VALIDASI AKHIR**, bukan COMPLETED. Pengguna menjalankan checklist akhir di `docs/m2_academic_workflow.md`; pengecualian M1 tidak berubah.

### Dasar dan batas audit

- Fakta utama berasal dari source `lib/`, `test/`, `supabase/`, skrip `tool/`, konfigurasi platform, dokumentasi, status Git, dan riwayat commit.
- Audit awal 1 November memakai plugin Supabase secara baca saja. Pada pengerjaan OTP 2 November, plugin dipakai untuk pemeriksaan schema, penerapan migrasi `password_reset_otp`, deploy fungsi, tes SQL rollback, dan pemeriksaan advisor. Pengujian 2 November tidak mengirim email atau mereset password pengguna. Pada 3 November, satu email OTP nyata dikirim melalui endpoint aplikasi dan statusnya diperiksa melalui plugin Resend; password tetap tidak diubah.
- Audit awal membaca akhir tiga log pengujian di `build/`. Ketiga log tersebut tidak lagi tersedia saat pembaruan 2 November, sehingga hasilnya dicatat sebagai bukti historis. Bukti tambahan berasal dari hasil perintah pada sesi perbaikan, artefak APK/EXE, dan screenshot lokal `build/diagnostics/`. Cache dan artefak lokal dapat hilang saat `flutter clean`; objek Git dan isi model `.local-ai` tidak diaudit.
- Bukti dibedakan menjadi **source saat audit**, **metadata backend saat audit**, **log pengujian tersimpan**, **konfirmasi pengguna**, dan **rencana/rekomendasi**. Keberadaan source atau tes bukan bukti bahwa semua skenario sudah berhasil pada semua perangkat.
- Audit ini bukan pengujian penetrasi, sertifikasi keamanan, penilaian kepatuhan institusi, atau persetujuan penggunaan data produksi.
- Path bukti di bawah relatif terhadap root repository agar dokumen dapat dipindahkan ke komputer anggota tim lain. Data pribadi, kata sandi, dan nilai kunci akses sengaja tidak disalin.
- Batas tugas audit dokumentasi awal hanya `project_progress.md`. Permintaan berikutnya secara eksplisit mengizinkan implementasi OTP/Resend, perubahan backend yang terkait, pengujian, dan pembaruan dokumentasi ini.

## Daftar isi

- [A. Project Overview](#a-project-overview)
- [B. Project Vision & Final Objectives](#b-project-vision--final-objectives)
- [C. Complete Project Structure](#c-complete-project-structure)
- [D. Current Development Progress](#d-current-development-progress)
- [E. Application Architecture](#e-application-architecture)
- [F. Database & Backend Development](#f-database--backend-development)
- [G. AI Chatbot Development](#g-ai-chatbot-development)
- [H. UI/UX Development](#h-uiux-development)
- [I. Authentication & Security](#i-authentication--security)
- [J. Testing & Quality Assurance](#j-testing--quality-assurance)
- [K. Development History & Technical Decisions](#k-development-history--technical-decisions)
- [L. Known Issues & Technical Debt](#l-known-issues--technical-debt)
- [M. Development Roadmap](#m-development-roadmap)
- [N. Priority Tasks & Next Development Steps](#n-priority-tasks--next-development-steps)
- [O. Project Handover — New Codex Account](#o-project-handover--new-codex-account)
- [P. Prosedur Manajemen Token — GPT-6 Astra High](#p-prosedur-manajemen-token--gpt-6-astra-high)
- [Q. Penutupan Implementasi M2 November 2026 — Planning 1–7](#q-penutupan-implementasi-m2-november-2026--planning-1-7)
- [U. Koreksi SRS Tahap 1, 11 Desember 2026](#u-d26-m1-tahap-1-koreksi-srs-a01a02a05a10-11-desember-2026)
- [R. Checkpoint final koreksi SRS M2 — 28 November 2026](#r-checkpoint-final-koreksi-srs-m2--28-november-2026)
- [S. D26-M1-CP1 — Baseline Audit & Contract Freeze](#s-d26-m1-cp1--baseline-audit--contract-freeze)
- [T. D26-M1 — Pembaruan CP8 per 10 Desember 2026](#t-d26-m1--pembaruan-cp8-per-10-desember-2026)
- [V. Checkpoint D26-M1 11 Desember 2026](#v-checkpoint-d26-m1-11-desember-2026)
- [W. Checkpoint Final Stage 4 D26-M1 11 Desember 2026](#w-checkpoint-final-stage-4-d26-m1-11-desember-2026)

## A. Project Overview

### Identitas, latar belakang, dan masalah

Aplikasi bernama teknis `campus_app`, dengan identitas antarmuka SIAKAD FASILKOM. Pengembangannya bertujuan menyatukan akses informasi akademik mahasiswa, identitas pribadi, layanan kampus, dan bantuan percakapan. Referensi pengguna adalah tampilan SIAKAD mahasiswa Esa Unggul dalam screenshot percakapan, bukan izin untuk menyalin data pribadi dan angka akademik dari screenshot ke database.

Masalah yang dituju meliputi navigasi layanan yang tersebar, pencarian informasi saat mahasiswa terburu-buru, pembaruan biodata, pengurusan izin, dan keterbatasan tampilan pada ukuran layar berbeda. Chatbot diarahkan memahami pesan pendek seperti `jadwal`, `ipk`, `krs`, dan `izin`, tanpa mengarang informasi ketika sumber resmi belum tersedia.

### Pengguna dan ruang lingkup

| Pengguna | Tujuan penggunaan | Kondisi saat audit |
|---|---|---|
| Mahasiswa | Login, melihat/mengubah data pribadi yang diizinkan, membaca informasi akademik, mengajukan izin, memakai chatbot | Login dan profil nyata; akademik sebagian besar kosong; izin lokal |
| BAP/pengelola pembelajaran | Memeriksa kelayakan izin, memberi keputusan dan catatan | Model peran dan antarmuka simulasi tersedia; akses backend staf belum tersedia |
| Dosen | Menerima keputusan izin untuk kelas yang relevan | Kode penerima dan pembatasan tampilan lokal tersedia; belum pengiriman lintas perangkat |
| Pengelola data kampus | Menetapkan identitas resmi, data akademik, tagihan, dan kebijakan | Dapat mengelola backend melalui alat administrasi; aplikasi admin khusus belum tersedia |
| Tim pengembang | Mengembangkan modul melalui branch, menguji antarmuka dan integrasi | Branch aktif `marcell-works`; perubahan terbaru belum seluruhnya di-commit |

Istilah BAP pada alur aplikasi mengacu pada **unit yang memeriksa pengajuan**. Berita Acara Perkuliahan merupakan dokumen/catatan kegiatan; penyebutan tersebut tidak otomatis menjadikan dokumen sebagai aktor pengguna. Nama unit, kewenangan, dan ketentuan persetujuan perlu ditetapkan bersama pihak kampus sebelum produksi.

### Platform dan teknologi

- Frontend: Flutter/Dart, Material 3 dengan komponen khusus bergaya pixel/retro.
- Platform scaffold: web, Android, iOS, Windows, macOS, Linux. Keberadaan folder platform tidak berarti semua target sudah dibangun dan diuji.
- Lingkungan yang digunakan: Windows, VS Code, PowerShell, Chrome, Flutter 3.47.5/Dart 3.13.4 pada host pengujian. Build web tercatat pada 1 November; build APK debug dan Windows debug berhasil pada 2 November. Startup Android diverifikasi pada AVD `Medium_Phone` x86_64; runtime Windows, perangkat Android fisik, iOS, macOS, dan Linux belum diverifikasi melalui pengujian terbaru ini.
- Backend nyata: Supabase berbasis PostgreSQL, Auth, Storage, Data API/RPC, dan dua Edge Function TypeScript/Deno: `login-with-nim` dan `password-reset`.
- AI: Ollama portable khusus proyek pada host Windows, diakses melalui HTTP lokal/LAN; model tidak dibundel ke Flutter.
- Pengelolaan state: `StatefulWidget`, `ChangeNotifier`, listener, dan objek repository/service yang diinjeksi. Tidak ditemukan penerapan Provider, Riverpod, atau Bloc sebagai fondasi saat ini.

Konsep pembeda yang sedang dibangun adalah bantuan mahasiswa melalui satu antarmuka responsif, akses cepat yang konsisten dengan menu, dan chatbot yang membedakan data nyata dari informasi umum. Keunggulan tersebut merupakan arah produk; belum ada studi pembanding atau pengukuran pengguna yang membuktikan keunggulan atas sistem kampus lain.

## B. Project Vision & Final Objectives

### Sasaran akhir

Sasaran akhir adalah sistem akademik yang menampilkan data milik pengguna yang benar, memiliki layanan kampus dengan status yang dapat ditelusuri, serta menyediakan bantuan AI yang tidak melampaui hak akses. Sistem harus dapat didemonstrasikan dan, jika kelak disetujui institusi, dioperasikan sesuai ruang lingkup dan kebijakan kampus.

| Area tujuan | Target akhir | Batas kondisi sekarang |
|---|---|---|
| Dashboard | Ringkasan jadwal, progres, nilai, presensi, informasi dan pengumuman terkini | Layout/model siap; sumber akademik belum diintegrasikan |
| Profil | Identitas resmi terkelola; biodata, pendidikan, keluarga, pekerjaan, disabilitas, dan berkas tersimpan aman | Implementasi Supabase tersedia; verifikasi pengguna terbaru belum lengkap |
| KRS dan nilai | Pengambilan mata kuliah, persetujuan, hasil studi dan riwayat yang konsisten | Menu/halaman kosong; belum transaksi atau aturan KRS |
| Jadwal dan kalender | Informasi hari ini, kelas berikutnya, kalender akademik resmi | Komponen pembacaan tersedia tanpa sumber data resmi |
| Keuangan | Riwayat, tagihan, dan proses pembayaran yang dapat diverifikasi | Tabel baca riwayat tersedia; penerbitan tagihan/virtual account belum ada |
| Izin Online | Mahasiswa mengirim bukti; BAP memutuskan; mahasiswa memperoleh PDF; dosen terkait menerima hasil | Alur lokal tersedia; backend, akun staf, dan pengiriman belum nyata |
| Komunikasi | Interaksi mahasiswa dengan dosen atau unit akademik | Belum chat antarmanusia/notifikasi layanan nyata |
| AI akademik | Pesan singkat dipahami; sumber resmi dan data pribadi diakses melalui API berotorisasi | Aturan, tutor lokal dan sebagian jawaban profil ada; tahap data akademik belum lengkap |
| Keamanan | Hak akses server, sesi terbatas, privasi berkas, pemulihan akun, pengujian lintas pengguna | Fondasi tersedia; audit dan kesiapan produksi masih berlanjut |
| UX | Nyaman di desktop, tablet, HP, keyboard dan teks besar | Responsivitas telah diuji pada widget; perlu uji perangkat dan aksesibilitas lanjutan |

### Standar dan keputusan yang perlu dipertahankan

1. Nilai yang belum tersedia tetap kosong/tidak diketahui. Jangan mengubahnya menjadi IPK nol, tagihan lunas, atau kesimpulan tidak ada kuliah tanpa sumber yang sah.
2. Pengguna meminta gaya kode **hybrid**: pembagian file menurut tanggung jawab, tanpa satu file menampung seluruh sistem atau pemecahan satu fungsi kecil menjadi banyak file. Tidak ada ukuran numerik 50% yang ditetapkan sebagai metrik source.
3. Komentar kode harus memakai bahasa Indonesia yang mudah dipahami, terutama untuk alur data, validasi, dan keputusan penting. Komentar yang ketinggalan harus diperbarui pada tugas implementasi terkait.
4. Identitas, peran, nilai, status akademik dan tagihan resmi tidak boleh menjadi input bebas mahasiswa.
5. Komunikasi kerja dengan pengguna mengikuti preferensi Caveman yang singkat; kualitas kode, keamanan, pengujian, dan dokumentasi rinci tidak dikurangi.
6. Gunakan plugin Supabase bila pekerjaan memerlukan backend dan tersedia. Perubahan data harus mempunyai kebutuhan jelas; jangan membuat data rekaan hanya agar UI tampak penuh.
7. Pertahankan desain aplikasi secara umum. Revisi profil mengikuti struktur referensi SIAKAD; kesamaan visual 100% belum dibuktikan dan tidak boleh diklaim.
8. Eksekusi AI lokal harus mudah untuk pengembang. Target otomatis tidak berarti browser/HP dapat menyalakan proses host tanpa mekanisme host yang sudah dipasang.

## C. Complete Project Structure

Pohon berikut mencakup source fitur dan konfigurasi penting. Berkas scaffold platform standar dikelompokkan; dependensi, hasil build, dan model besar tidak diperinci.

```text
campus_app/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── app_theme.dart
│   │   ├── app_motion.dart
│   │   ├── responsive_layout.dart
│   │   ├── config/{app_startup.dart,supabase_config.dart}
│   │   ├── navigation/app_page_route.dart
│   │   ├── theme/retro_theme.dart
│   │   ├── graphics/pixel_lab_painter.dart
│   │   └── widgets/retro_auth_widgets.dart
│   ├── data/
│   │   ├── auth_service.dart
│   │   ├── supabase_auth_service.dart
│   │   ├── password_reset_validation.dart
│   │   ├── student_profile.dart
│   │   ├── profile_repository.dart
│   │   ├── supabase_profile_repository.dart
│   │   ├── profile_photo.dart
│   │   ├── profile_phone.dart
│   │   ├── biodata_fields.dart
│   │   ├── biodata_repository.dart
│   │   ├── dashboard_models.dart
│   │   └── dashboard_repository.dart
│   ├── features/
│   │   ├── auth/
│   │   │   ├── login_page.dart
│   │   │   ├── forgot_password_page.dart
│   │   │   └── reset_password_page.dart
│   │   ├── dashboard/
│   │   │   ├── dashboard_page.dart
│   │   │   ├── executive_menu.dart
│   │   │   ├── dashboard_detail_page.dart
│   │   │   ├── dashboard_widgets.dart
│   │   │   ├── academic_charts.dart
│   │   │   ├── information_panels.dart
│   │   │   ├── profile_panel.dart
│   │   │   └── study_progress_panel.dart
│   │   ├── profile/
│   │   │   ├── profile_page.dart
│   │   │   ├── edit_profile_page.dart
│   │   │   ├── biodata_form.dart
│   │   │   └── profile_records.dart
│   │   ├── chatbot/
│   │   │   ├── chat_models.dart
│   │   │   ├── chat_controller.dart
│   │   │   ├── chat_page.dart
│   │   │   ├── chat_widgets.dart
│   │   │   ├── chat_launcher.dart
│   │   │   ├── chat_connection.dart
│   │   │   ├── connection_settings.dart
│   │   │   ├── ollama_service.dart
│   │   │   ├── chat_policy.dart
│   │   │   ├── chat_protocol.dart
│   │   │   ├── student_topics.dart
│   │   │   ├── student_intents.dart
│   │   │   ├── profile_answers.dart
│   │   │   ├── draft_page.dart
│   │   │   ├── draft_editor.dart
│   │   │   └── draft_language.dart
│   │   └── leave/
│   │       ├── leave_models.dart
│   │       ├── leave_repository.dart
│   │       ├── leave_page.dart
│   │       ├── leave_form.dart
│   │       ├── leave_detail.dart
│   │       ├── leave_widgets.dart
│   │       └── leave_pdf.dart
│   └── shared/{pixel_widgets.dart,student_profile_avatar.dart}
├── test/
│   ├── app_startup_test.dart
│   ├── auth_service_test.dart
│   ├── supabase_auth_test.dart
│   ├── password_reset_widget_test.dart
│   ├── widget_test.dart
│   ├── profile_test.dart
│   ├── profile_widget_test.dart
│   ├── profile_export_test.dart
│   ├── biodata_test.dart
│   ├── biodata_widget_test.dart
│   ├── dashboard_data_test.dart
│   ├── dashboard_widget_test.dart
│   ├── executive_menu_test.dart
│   ├── chat_connection_test.dart
│   ├── chat_launcher_test.dart
│   ├── chat_quality_test.dart
│   ├── chatbot_logic_test.dart
│   ├── chatbot_widget_test.dart
│   ├── student_intents_test.dart
│   ├── draft_editor_test.dart
│   ├── leave_workflow_test.dart
│   ├── leave_widget_test.dart
│   ├── support/{fake_auth_service.dart,supabase_fixture.dart}
│   └── fixtures/chatbot_quality.json
├── assets/
│   ├── images/pixel-campus.png
│   ├── fonts/ [PressStart2P-Regular, SpaceMono-Regular/Bold, lisensi OFL]
│   └── local_ai/default.json
├── supabase/
│   ├── config.toml
│   ├── seed_profile.sql
│   ├── functions/login-with-nim/index.ts
│   ├── functions/password-reset/{index.ts,handler.ts,otp.ts,services.ts}
│   ├── functions/password-reset/{handler_test.ts,services_test.ts}
│   ├── migrations/
│   │   ├── 20261030080557_student_profiles.sql
│   │   ├── 20261031082535_session_rpc_boundaries.sql
│   │   ├── 20261101020002_student_biodata_sections.sql
│   │   └── 20261102071019_password_reset_otp.sql
│   └── tests/{profile_access.sql,password_reset.sql}
├── tool/
│   ├── android/configure_emulator.ps1
│   ├── verify_profile_photo.dart
│   └── local_ai/
│       ├── flutter_hook.ps1
│       ├── install_autostart.ps1
│       ├── runtime.ps1
│       ├── setup.ps1
│       ├── start.ps1
│       ├── stop.ps1
│       ├── firewall.ps1
│       ├── test_autostart.ps1
│       ├── test_recovery.ps1
│       ├── smoke.dart
│       └── evaluate.dart
├── docs/
│   ├── android_emulator.md
│   ├── student_profile.md
│   ├── profile_test_checklist.md
│   ├── smart_chatbot.md
│   ├── chatbot_quality.md
│   ├── local_ai_autostart.md
│   └── izin_online.md
├── android/ [Gradle, manifest, runner, ikon]
├── ios/ [Runner, Info.plist, Xcode scaffold]
├── macos/ [Runner, entitlement, Xcode scaffold]
├── windows/ [CMake, runner, ikon]
├── linux/ [CMake, runner]
├── web/{index.html,manifest.json,favicon.png,icons/}
├── .vscode/settings.json
├── .github/ [artefak alat modernisasi; bukan workflow CI aplikasi]
├── .gitignore
├── .metadata
├── analysis_options.yaml
├── campus_app.code-workspace
├── pubspec.yaml
├── pubspec.lock
├── README.md
└── project_progress.md
```

### Tanggung jawab file dan kelompok penting

| Path | Tanggung jawab |
|---|---|
| `lib/main.dart` | Inisialisasi, `CampusApp`, `AuthGate`, pergantian login/dashboard, timer sesi, pembersihan halaman privat |
| `lib/core/config/app_startup.dart` | Menangani inisialisasi async dan keadaan gagal sebelum aplikasi utama |
| `lib/core/config/supabase_config.dart` | URL/publishable key melalui konfigurasi, inisialisasi Supabase; token tidak dipersistenkan |
| `lib/core/app_theme.dart`, `app_motion.dart`, `responsive_layout.dart` | Tema aktif, transisi, pengurangan animasi, breakpoint dan grid |
| `lib/data/auth_service.dart`, `profile_repository.dart` | Kontrak service/repository agar UI dan tes tidak bergantung langsung pada backend tertentu |
| `lib/data/supabase_auth_service.dart` | Login NIM melalui Edge Function, sesi, logout, recovery, penggantian password |
| `lib/data/supabase_profile_repository.dart` | Membaca identitas serta mengubah atribut profil/foto dengan JWT pengguna |
| `lib/data/biodata_fields.dart` | Definisi field, bagian formulir, pilihan, dan validasi; pusat perubahan skema UI |
| `lib/data/biodata_repository.dart` | CRUD bagian biodata dan dokumen, konflik versi, nama berkas aman, pembacaan keuangan |
| `lib/data/profile_phone.dart`, `profile_photo.dart` | Normalisasi telepon dan pipeline pembacaan/konversi foto |
| `lib/data/dashboard_models.dart` | Model jadwal, pengumuman, konseling, panduan, hasil semester, dan progres |
| `lib/data/dashboard_repository.dart` | Kontrak sumber dashboard dan implementasi kosong yang aktif |
| `lib/features/dashboard/*` | Halaman induk, menu desktop/mobile, detail, kartu dan grafik; bukan sumber data akademik |
| `lib/features/profile/*` | Ringkasan profil, preferensi foto/nama, formulir lima bagian, berkas dan riwayat biaya |
| `lib/features/chatbot/*` | Pengendali percakapan, routing maksud, koneksi model, protokol jawaban, draf dan UI |
| `lib/features/leave/*` | Model dan workflow izin lokal, UI mahasiswa/BAP/dosen, lampiran serta PDF |
| `lib/shared/pixel_widgets.dart` | Komponen visual bersama: latar, tanda fakultas, layout autentikasi, panel, input, tombol dan status |
| `lib/shared/student_profile_avatar.dart` | Foto atau avatar pixel pria/perempuan/netral untuk profil |
| `supabase/migrations/*` | Riwayat DDL, privilege, RLS, fungsi sesi, bucket, dan perluasan biodata |
| `supabase/seed_profile.sql` | Provisioning profil pengembangan yang terkait akun Auth; bukan data awal universal untuk semua pengguna |
| `supabase/tests/profile_access.sql` | Pemeriksaan akses menggunakan fixture dalam transaksi yang di-rollback |
| `tool/local_ai/*` | Instalasi/pemulihan/runtime lokal dan pengait perintah Flutter pada host Windows |
| `tool/android/configure_emulator.ps1` | Mengatur cold boot pada AVD pilihan di host Windows, menolak emulator yang masih aktif, dan membuat cadangan konfigurasi sebelum perubahan |
| `docs/android_emulator.md` | Bukti diagnosis layar hitam, cara menerapkan pengaturan lokal, pemeriksaan startup, dan pemulihan konfigurasi AVD |
| `docs/profile_test_checklist.md` | Checklist manual profil, dokumen, sesi, foto, recovery dan perangkat |

`lib/data/demo_data.dart` dan `lib/features/auth/services/auth_service.dart` tercatat **dihapus pada working tree**, bukan file aktif. Fixture di `test/support/` tetap diperlukan untuk tes. `demoLecturers` masih berada di `lib/features/leave/leave_models.dart`; jangan menyatakan seluruh dummy sudah hilang.

Folder `.local-ai/`, `build/`, `.dart_tool/`, `.idea/`, `.widget_preview/`, `.git/`, serta file `assets/local_ai/connection.json` adalah data lokal/cache/hasil alat dan tidak dirinci di pohon. `.gitignore` mengabaikan runtime/model, konfigurasi koneksi LAN hasil proses, rahasia lokal, cache Supabase CLI, dan beberapa registrant plugin platform. Aturan ignore tidak otomatis menghapus file yang sudah dilacak Git.

Modul IDE lokal sekarang bernama `campus_app.iml` dan `android/campus_app_android.iml`; `.idea/modules.xml` menunjuk kedua nama tersebut. Metadata `.widget_preview/web/` juga telah diselaraskan. Berkas IDE/cache yang diabaikan Git tidak otomatis dibagikan saat push. Konfigurasi cold boot berada pada direktori AVD masing-masing komputer, di luar repository; yang dibagikan adalah skrip dan panduannya.

### Dependensi langsung

Versi di tabel adalah **deklarasi pubspec**, bukan klaim seluruh package berada pada versi terbaru. `pubspec.lock` adalah sumber versi hasil resolusi yang harus dipertahankan untuk aplikasi.

| Package/alat | Deklarasi | Fungsi |
|---|---|---|
| Dart SDK | `^3.13.3` | Rentang kompatibilitas bahasa/SDK proyek |
| Flutter SDK / Material | SDK | UI, navigasi, rendering, aksesibilitas |
| `cupertino_icons` | `^2.0.0` | Ikon tambahan |
| `http` | `^1.6.0` | HTTP Ollama dan kebutuhan transport |
| `file_selector` | `^1.1.0` | Memilih dan menyimpan berkas |
| `share_plus` | `13.3.1` | Ekspor melalui lembar berbagi perangkat |
| `shared_preferences` | `^2.5.6` | Preferensi alamat AI, bukan penyimpanan sesi Auth |
| `pdf`, `printing` | `^3.13.1`, `^5.15.1` | Pembuatan dan pembagian/pratinjau PDF |
| `supabase_flutter` | `2.18.3` | Auth, Data API, RPC, Storage, Edge Function |
| `image` | `4.12.0` | Dekode, orientasi, ukuran dan konversi foto |
| `flutter_test`, `flutter_lints` | SDK, `^6.0.0` | Tes dan analisis Dart |
| `share_plus_platform_interface` | `7.2.0`, dev dependency | Pengujian integrasi antarmuka berbagi |

## D. Current Development Progress

**Catatan status terbaru:** matriks di bawah adalah rekam audit sebelum finalisasi 27 November. Untuk status final masing-masing Planning M2, gunakan **Bagian Q**. Status lama PARTIALLY COMPLETED tidak otomatis berarti pekerjaan Planning 1–7 masih tertunda.


**Makna status:** COMPLETED berarti selesai untuk cakupan yang disebut dan memiliki bukti verifikasi; bukan berarti siap produksi keseluruhan. PARTIALLY COMPLETED berarti ada implementasi dengan pekerjaan tersisa. IN PROGRESS menunjukkan pengembangan aktif yang belum ditutup. PLANNED berasal dari tujuan yang telah dibahas. NOT IMPLEMENTED berarti kapabilitas belum ditemukan. NEEDS VERIFICATION menunjukkan bukti belum cukup. Tidak digunakan persentase agregat.

| No. | Fitur/Modul | Status | Implementasi Aktual | Bukti File | Pekerjaan Selanjutnya |
|---|---|---|---|---|---|
| 1 | Startup dan penanganan gagal inisialisasi | COMPLETED | Startup async dengan tampilan kegagalan; tes tersedia dalam suite lulus | `lib/core/config/app_startup.dart`, `test/app_startup_test.dart` | Pertahankan regresi |
| 2 | Login mahasiswa Supabase | COMPLETED | NIM dipetakan privat ke Auth; login nyata dikonfirmasi pengguna | `supabase/functions/login-with-nim/index.ts`, `lib/data/supabase_auth_service.dart` | Verifikasi akun kedua dan provisioning tim |
| 3 | Logout dan sesi absolut | COMPLETED | Batas 30 menit, pencabutan, timer/resume, pembersihan UI; pengujian kontrak/RLS tersedia | `lib/main.dart`, `supabase/migrations/*`, `test/supabase_auth_test.dart` | Uji waktu nyata lintas perangkat tetap diperlukan |
| 4 | Forgot/change password | PARTIALLY COMPLETED | OTP campuran 6 karakter, Resend adapter, RPC service-only, rate limit, TTL, revoke sesi; backend deployed; satu email uji delivered pada 3 November | `lib/features/auth/*`, `supabase/functions/password-reset/`, `docs/password_reset_otp.md` | Uji reset/login nyata dan sesi lama lintas perangkat; verifikasi domain pengirim sebelum penggunaan umum |
| 5 | Dashboard responsif | PARTIALLY COMPLETED | Source M2 memakai repository Supabase, status antarsemester, konteks semester/angkatan, jadwal KRS sah, notifikasi dan refresh/resume | `features/dashboard/`, `features/academic/academic_repository.dart` | UI mahasiswa cloud terverifikasi; runtime Android belum diuji |
| 6 | Executive Menu | COMPLETED | Menu bertingkat desktop/mobile, teks konsisten, scroll/keyboard; tes widget lulus | `executive_menu.dart`, `test/executive_menu_test.dart` | Isi modul tujuan yang masih kosong |
| 7 | Akses Cepat | COMPLETED | Tujuan bersama menu; profil/izin/chat/jadwal mendapat handler khusus | `dashboard_page.dart`, `test/dashboard_widget_test.dart` | Tambahkan tujuan nyata saat modul siap |
| 8 | Profil resmi dan preferensi | PARTIALLY COMPLETED | Profil dari Supabase; panggilan/foto/telepon dapat disimpan; field resmi dibatasi | `supabase_profile_repository.dart`, `features/profile/*` | Konfirmasi persistensi terbaru dari browser pengguna |
| 9 | Lima formulir biodata | PARTIALLY COMPLETED | Biodata, pendidikan, keluarga, pekerjaan, disabilitas; validasi dan konflik versi | `biodata_fields.dart`, `biodata_repository.dart`, `biodata_form.dart` | Uji nyata seluruh bagian dan katalog wilayah |
| 10 | Foto multi-format dan avatar | PARTIALLY COMPLETED | Konversi raster, tiga avatar, desain perempuan terpisah; tes dan probe web | `profile_photo.dart`, `student_profile_avatar.dart`, `tool/verify_profile_photo.dart` | Uji foto kamera/HEIC/AVIF pada perangkat target |
| 11 | Telepon fleksibel | COMPLETED | Input lokal termasuk 08 dan kode negara dinormalisasi sebelum disimpan | `profile_phone.dart`, `test/biodata_test.dart` | Pertahankan uji seluruh field kontak |
| 12 | Pemisahan email kampus/pribadi/Auth | PARTIALLY COMPLETED | Email kampus read-only; kontak pribadi terpisah dari akun pemulihan | `biodata_fields.dart`, migrasi biodata, `profile_answers.dart` | Uji perubahan kontak tanpa mengubah Auth |
| 13 | Berkas persyaratan | PARTIALLY COMPLETED | Lima kategori, private Storage, ganti/hapus/ekspor, validasi | `profile_records.dart`, `biodata_repository.dart` | Uji operasi nyata/mobile; template resmi dan pembersihan orphan |
| 14 | Riwayat keuangan profil | PARTIALLY COMPLETED | Source membaca proyeksi ledger M2 dan catatan M1 tanpa saldo ganda; pembayaran simulasi 1×/3×/6× tersedia pada RPC cloud | `biodata_repository.dart`, `academic_repository.dart`, migrasi M2 | UI keuangan lintas akun/petugas masih perlu verifikasi |
| 15 | Pembayaran/virtual account | NOT IMPLEMENTED | Tujuan menu/halaman kosong tersedia | `dashboard_page.dart`, `dashboard_detail_page.dart` | Tentukan backend, penyedia dan rekonsiliasi |
| 16 | Jadwal perkuliahan | PARTIALLY COMPLETED | M2 memakai kelas KRS sah untuk dashboard/mingguan/harian/ujian/agenda, revisi dan pembatalan; WIB dan histori | `features/academic/`, migrasi M2, `tool/m2_sql_test.ts` | UI dan RPC cloud lulus; UI perubahan oleh petugas belum diuji |
| 17 | KRS | PARTIALLY COMPLETED | Draf/ajukan/revisi/sahkan, validasi server jalur/periode/prasyarat/SKS/bentrok/versi dan izin validator; 19 SKS Dante | `features/academic/`, migrasi/seed M2 | RPC cloud lulus; akun validator dan uji UI lintas sesi belum tersedia |
| 18 | Nilai, KHS, IPK/IPS, presensi | PARTIALLY COMPLETED | Ringkasan/grafik dan tujuan halaman; nilai nyata belum dihubungkan | `academic_charts.dart`, `study_progress_panel.dart` | Backend hasil studi/presensi dan perhitungan tervalidasi |
| 19 | Konseling | PARTIALLY COMPLETED | Panel/model dan halaman tujuan; tidak ada booking backend | `information_panels.dart`, `dashboard_page.dart` | Jadwal konselor, permohonan, akses sensitif |
| 20 | Pengumuman/panduan | PARTIALLY COMPLETED | Komponen daftar/detail tanpa sumber nyata | `information_panels.dart`, `dashboard_repository.dart` | Pengelolaan konten dan publikasi |
| 21 | Kalender akademik/notifikasi | PARTIALLY COMPLETED | Notifikasi in-app privat/deduplikasi/tanda baca, reminder server, ekspor .ics dan Android ACTION_INSERT; salinan eksternal tidak otomatis sinkron | `features/academic/academic_calendar.dart`, `MainActivity.kt`, migrasi M2 | Impor kalender nyata/handler Android/pengingat perangkat belum diuji; push/email M2 tidak diaktifkan |
| 22 | Program akademik/tugas akhir | PLANNED | KKN, KKP, praktik, proyek, tugas akhir dan layanan lain terdaftar di menu | `executive_menu.dart` | Modul data, persyaratan dan workflow per layanan |
| 23 | Chatbot: routing pesan singkat/glosarium | COMPLETED | Pola terkurasi, pilihan ?, konteks topik, izin/ijin, semester 1–14; tes lulus | `student_intents.dart`, `student_topics.dart`, `test/student_intents_test.dart` | Tambah variasi berbasis kegagalan nyata, bukan klaim semua bahasa |
| 24 | Chatbot: tutor Ollama dan draf | PARTIALLY COMPLETED | API lokal, konteks terbatas, JSON tervalidasi, retry/cancel, penyunting terbatas | `ollama_service.dart`, `chat_protocol.dart`, `draft_editor.dart` | Evaluasi kualitas semantik dan perangkat |
| 25 | Launcher chatbot lintas halaman | COMPLETED | Tombol kanan bawah pada halaman yang mengintegrasikan controller; desktop panel/mobile layar penuh | `chat_launcher.dart`, `test/chat_launcher_test.dart` | Audit ulang setiap halaman baru dan akun staf nyata |
| 26 | Auto-install/start Ollama | PARTIALLY COMPLETED | Hook PowerShell, download lanjut, checksum, mutex, health/model check | `tool/local_ai/*`, `.vscode/settings.json` | Verifikasi clone baru, jaringan terbatas, shell/OS lain |
| 27 | Chatbot dengan data profil | PARTIALLY COMPLETED | Profil sesi dijawab deterministik tanpa profil otomatis dikirim ke model | `profile_answers.dart`, `chat_controller.dart` | Perluas hanya melalui service berotorisasi |
| 28 | RAG dan AI dengan data akademik | NOT IMPLEMENTED | Belum indeks dokumen/vektor atau API akademik untuk AI | `chat_policy.dart`, `chat_protocol.dart` | Sumber resmi, izin akses, provenance dan evaluasi |
| 29 | Izin Online lokal | PARTIALLY COMPLETED | Form, bukti, status, review, PDF dan penerima unik dalam memori | `lib/features/leave/*`, `test/leave_workflow_test.dart` | Persistensi/backend/peran nyata |
| 30 | Komunikasi mahasiswa–dosen/BAP | PLANNED | Distribusi objek izin lokal; belum komunikasi antarakun server | `leave_repository.dart` | Akun staf, inbox, notifikasi, audit trail |
| 31 | CI/CD, hosting dan release produksi | NOT IMPLEMENTED | Build lokal berhasil; tidak ditemukan pipeline CI aplikasi | `.github/`, scaffold platform | Pipeline, staging, konfigurasi release dan operasional |
| 32 | Profil sesuai seluruh referensi | IN PROGRESS | Struktur tujuh tab dan kartu mengikuti referensi; tema aplikasi dipertahankan sebagian | `features/profile/*`, `docs/profile_test_checklist.md` | Uji penerimaan visual/flow; jangan klaim identik 100% |
| 33 | Verifikasi perangkat dan recovery nyata | PARTIALLY COMPLETED | Startup/login UI dan keyboard emulator sudah tampil; login backend di emulator, recovery dan semua target belum diuji lengkap | `docs/profile_test_checklist.md`, `docs/android_emulator.md` | Jalankan dan catat hasil per perangkat dan alur |
| 34 | Stabilisasi startup Android emulator | COMPLETED pada AVD yang diuji | Identitas native konsisten; APK yang sama tampil setelah cold boot; startup normal setelah konfigurasi juga berhasil | `android/app/`, `tool/android/configure_emulator.ps1`, `docs/android_emulator.md` | Validasi AVD/perangkat anggota tim dan profil kinerja; pengaturan host tidak ikut Git |
| 35 | Penyeragaman nama teknis proyek | COMPLETED pada source dan konfigurasi lokal yang diperiksa | Nama proyek/platform/modul IDE seragam; pemindaian berkas tidak menemukan nama lama; analyze dan build Windows lulus | Konfigurasi Android/iOS/macOS/Linux/Windows, modul IDE lokal | Build iOS/macOS/Linux pada host yang sesuai; tinjau signing sebelum distribusi |

## E. Application Architecture

### Susunan aktual

```text
main → AppStartup → Supabase.initialize → CampusApp → AuthGate
                                             │
                      belum login/recovery ──┼── Login / Forgot / Reset
                                             │
                      sesi mahasiswa valid ──└── DashboardPage
                                                   ├── ProfilePage → ProfileRepository
                                                   │                    ├── SupabaseProfileRepository
                                                   │                    └── BiodataRepository
                                                   ├── DashboardRepository → SupabaseAcademicRepository (M2; RPC Supabase cloud aktif)
                                                   ├── ChatController → aturan / ProfileAnswers
                                                   │                    └── OllamaService → host lokal
                                                   └── LeaveRepository → memori proses → PDF

Flutter Supabase client → Edge login + Auth + Data API/RPC + private Storage
                         PostgreSQL RLS memeriksa UUID dan sesi aplikasi
```

Arsitektur memisahkan beberapa tanggung jawab melalui service/repository dan folder fitur. Ini bukan penerapan formal seluruh lapisan Clean Architecture. Model, repository, dan widget masih menggunakan kombinasi objek bertipe dengan `Map<String, dynamic>` untuk bagian biodata.

### State, model, dan navigasi

- `SupabaseAuthService` adalah `ChangeNotifier` yang menyimpan `StudentProfile`, status pemulihan, waktu sesi, dan penanda generasi permintaan. `AuthGate` berlangganan perubahan dan menjadi batas akses UI.
- Profil tersimpan diperbarui melalui `acceptProfile`; dashboard/chat menerima identitas terbaru. `StudentProfile` memuat identitas, peran, atribut mahasiswa, preferensi avatar dan foto dalam memori.
- `BiodataForm` mengelola controller input, mode baca/edit, loading, error, dirty state dan versi rekaman. Definisi field terpusat di `biodata_fields.dart`.
- `DashboardData` memuat kumpulan model akademik. Implementasi kosong yang dipakai `CampusApp` tidak mengambil data Supabase akademik.
- `ChatController` memegang percakapan dan draf selama sesi; widget tidak langsung membentuk permintaan model. Preferensi endpoint saja disimpan melalui `SharedPreferences`.
- `LeaveRepository` memegang map pengajuan/draf dan pemeriksaan peran lokal. Injeksi `currentUser` menentukan siapa yang sedang memakai objek tersebut.
- Navigasi memakai `Navigator`, `MaterialPageRoute`/transisi khusus dan dialog. Tidak ditemukan router deklaratif atau pemetaan URL lengkap untuk semua halaman.
- Akses Cepat dan Executive Menu menggunakan `_quickAction` yang sama. Biodata membuka `ProfilePage`; Izin Online membuka `LeavePage`; chatbot membuka dialog; jadwal membuka daftar. Modul lain membuka detail kosong.
- Navigasi bawah dashboard menggunakan `_navigate` dan `Scrollable.ensureVisible` sebagai pintasan gulir. `GlobalKey` menandai panel profil, jadwal, dan Kemajuan Belajar. Beranda memakai `ScrollController.animateTo` untuk kembali ke atas. Panel yang belum tampil saat pemuatan/error memberikan pesan. Akses Cepat dan Executive Menu tetap membuka halaman layanan masing-masing.
- `openSmartChat` mengingat route berdasarkan controller agar dialog tidak bertumpuk. Controller harus diteruskan ketika membuat halaman baru.

### Alur autentikasi dan API

1. Pengguna mengirim NIM dan password melalui form login.
2. `SupabaseAuthService.login` memanggil Edge Function `login-with-nim` dengan timeout.
3. Edge memvalidasi masukan dan pembatasan percobaan. RPC privat memetakan NIM mahasiswa aktif ke identitas Auth.
4. Password diperiksa oleh Supabase Auth. Edge mendaftarkan sesi aplikasi berdasarkan sesi Auth, lalu mengembalikan token yang diperlukan beserta waktu server/kedaluwarsa.
5. Client membentuk sesi SDK, membaca `profiles` dan `students`, serta mengunduh avatar privat jika ada. Gagal memuat profil tidak menghasilkan fallback akun dummy.
6. Client menghitung waktu tersisa dengan `Stopwatch` dan mengurangi durasi jaringan. Aktivitas/refresh token tidak menambah masa 30 menit.
7. Permintaan data profil memakai JWT pengguna. RLS pada server memeriksa pemilik dan sesi aktif.
8. Logout menghapus state lokal, mencoba mencabut sesi server, membersihkan halaman privat dan draft. Ketika offline, batas waktu server tetap berlaku.

### Arsitektur berikutnya — belum diterapkan

Repository akademik perlu menggantikan implementasi kosong setelah kontrak data, otorisasi kelas, dan sumber resmi siap. Izin perlu repository server dengan transaksi dan event review. AI tahap 3 memerlukan service terbatas yang menerima identitas dari sesi server, bukan UUID/NIM bebas dari prompt. Semua ini merupakan rencana, bukan komponen aktif.

## F. Database & Backend Development

**Pembaruan 27 November:** bagian F menyimpan kronologi awal database; perubahan katalog ber-versi, workflow izin, lampiran privat, alias login BAP dan resolver dosen pengampu dirangkum di **Bagian Q** serta `docs/m2_permission_backend.md` dan `docs/m2_5a_mapping.md`. Jangan menggunakan daftar tabel/migrasi lama sebagai inventaris final.


### Keputusan database terakhir

**Supabase/PostgreSQL adalah backend yang benar-benar digunakan sekarang.** Source memuat `supabase_flutter`, inisialisasi client, migrasi SQL PostgreSQL, RLS, Storage, Auth, dan Edge Function yang aktif. Tidak ditemukan integrasi MySQL atau Firebase pada source/dependensi/dokumentasi yang diperiksa.

MySQL adalah mesin database relasional. MySQL Workbench adalah aplikasi administrasi/pemodelan untuk MySQL, bukan backend API aplikasi. PostgreSQL adalah mesin database yang digunakan Supabase. Supabase menambahkan Auth, API, Storage, fungsi server dan dashboard administrasi di atas layanan tersebut. Pembahasan MySQL/Workbench sebelumnya tidak menjadi bukti bahwa proyek ini memakai dua engine sekaligus.

Proyek Supabase yang diaudit bernama `campus-app`, berada pada organisasi yang telah dikonfirmasi pengguna, region Singapore. Konfigurasi client dapat diberikan melalui `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`. Nilai kunci tidak dicantumkan di dokumen ini. Service-role/secret key hanya boleh dipakai pada lingkungan server yang sesuai.

### Tabel dan relasi

Metadata backend pada tanggal audit mengonfirmasi seluruh tabel di bawah dan RLS aktif. Jumlah baris adalah snapshot yang dapat berubah, bukan isi data pribadi.

| Tabel | Kunci/relasi utama | Isi dan akses | Baris saat audit |
|---|---|---|---:|
| `public.profiles` | `id` → `auth.users.id` | Nama resmi, peran, enabled/verification, preferensi, telepon, avatar. Mahasiswa hanya memperbarui kolom tertentu | 1 |
| `public.students` | `user_id` → `profiles.id`; NIM unik | Identitas akademik, universitas/fakultas/prodi, status dan atribut pendaftaran; baca milik sendiri | 1 |
| `public.student_biodata` | `user_id` → mahasiswa | Identitas pribadi, alamat, kontak, kewarganegaraan dan atribut biodata | 1 |
| `public.student_education` | `user_id` → mahasiswa | Asal sekolah, kontak, nilai, NISN, ijazah | 0 |
| `public.student_family` | `user_id` → mahasiswa | Orang tua, alamat, pendidikan/pekerjaan dan kontak darurat | 0 |
| `public.student_employment` | `user_id` → mahasiswa | Status kerja, perusahaan, jabatan dan sumber dana | 0 |
| `public.student_accessibility` | `user_id` → mahasiswa | Pilihan disabilitas, deskripsi dan akomodasi | 0 |
| `public.student_finance` | `id`; `user_id` → mahasiswa | Periode, kategori, nominal, dibayar, tanggal; mahasiswa hanya SELECT | 0 |
| `public.student_documents` | `(user_id, kind)` | Metadata dokumen, path, MIME, ukuran, versi; hanya pemilik dengan sesi sah | 0 |
| `private.app_sessions` | `session_id` → `auth.sessions`; `user_id` → Auth | Batas waktu dan pencabutan sesi, tidak untuk akses tabel langsung oleh client | 3 |
| `private.login_limits` | hash key | Penghitung percobaan per jendela waktu; bukan daftar password | 2 |

Relasi utama: `auth.users → profiles → students → bagian biodata/keuangan/dokumen`. Bagian profil satu per mahasiswa menggunakan kunci pemilik; keuangan dapat memiliki banyak baris; dokumen satu metadata per jenis. Fungsi trigger memperbarui `updated_at`. Telepon pada biodata disinkronkan ke `profiles` melalui trigger dengan hak pemanggil.

### Storage dan operasi data

- Bucket `student-avatars`: privat, maksimal 2 MiB per objek, MIME JPEG/PNG. Pipeline foto aplikasi menyiapkan JPEG, sehingga format input pengguna tidak sama dengan format yang disimpan.
- Bucket `student-documents`: privat, maksimal 524.288 byte atau 0,5 MiB, PDF/JPEG/PNG/DOC (`application/msword`). DOCX tidak tercantum sebagai format yang diterima saat audit.
- Path objek harus berada di folder UUID pemilik. Akses baca/unggah/hapus memeriksa sesi dan pemilik; aplikasi tidak membuat URL publik untuk dokumen pribadi.
- Penyimpanan bagian biodata memakai whitelist kolom dan pembandingan `updated_at` untuk mendeteksi konflik edit. Field kosong menjadi data belum diisi, bukan nilai rekaan.
- Ganti foto/dokumen mengunggah objek baru, menyimpan metadata, lalu berusaha menghapus objek lama. Jika metadata gagal, objek baru dibersihkan sejauh memungkinkan. Operasi Storage dan SQL bukan satu transaksi atomik; kegagalan cleanup berpotensi meninggalkan objek orphan.
- Dokumen yang dipilih langsung diunggah melalui aksi berkas; tidak menunggu tombol Simpan formulir biodata. Penghapusan memiliki konfirmasi.
- Unduhan/ekspor menghasilkan salinan pada perangkat pengguna. Logout tidak dapat menarik kembali salinan yang sudah diekspor.

### API, fungsi, dan batas peran

| Komponen | Fungsi | Batas |
|---|---|---|
| `login-with-nim` | Login sebelum pengguna memiliki JWT; rate limit, Auth, pendaftaran sesi | Metadata terakhir M1: ACTIVE, versi 2, `verify_jwt=false`; validasi password dilakukan di dalam fungsi |
| `load_student_biodata` / `save_student_biodata` | Snapshot dan transaksi dua versi | Invoker, RLS pemilik+sesi, konflik PT409; aktif development M1 |
| `private-file` | Unduh byte foto/dokumen lewat POST tanpa cache | Edge v1 ACTIVE; Auth.getUser + metadata RLS + cek sesi sesudah fetch; direct Storage ditutup |
| `resolve_student_login` | Resolusi identitas NIM pada server | Hanya service role; query memerlukan peran student dan akun enabled |
| `consume_login_attempt` | Pembatasan atomik percobaan | Hanya service role; batas dari Edge, jendela 15 menit |
| `register_profile_session` | Tenggat absolut berdasarkan sesi Auth | Hanya service role; tidak dapat dipanggil client untuk memperpanjang sesi |
| `profile_session_status` | Membaca waktu sesi sendiri | Wrapper publik security invoker, implementasi privat terikat JWT |
| `revoke_profile_session` | Mencabut sesi sendiri | Tidak menerima UUID sesi arbitrary dari UI |
| Data API dan Storage | Baca/tulis milik pengguna | JWT, RLS, privilege kolom, validasi dan batas file |

Enum role dan kolom database memuat `student`, `bap`, `lecturer`, tetapi **resolusi login saat ini khusus mahasiswa** dan pemuatan profil mengharapkan baris `students`. Label login NIM/NIP atau cabang UI staf bukan bukti login staf sudah terintegrasi.

### Data nyata, contoh, dan kosong

Profil pengembangan terhubung ke akun Supabase Auth yang dibuat pengguna, dan login akun tersebut pernah berhasil. Nama persona pengembangan tidak berarti seluruh informasi sudah diverifikasi oleh institusi. Email kampus yang diminta pengguna adalah alamat tampilan demo; email Auth/pemulihan adalah email pengguna yang nyata. Kontak pribadi yang dapat diedit dipisahkan dari keduanya.

Tidak ada seed nilai, jadwal, tagihan, atau dokumen pribadi dari screenshot referensi yang boleh diasumsikan telah dimasukkan. Dashboard tetap kosong. Tabel keuangan dan sebagian tabel biodata kosong saat audit. Penerima izin contoh masih didefinisikan dalam source; fixture pengujian sengaja tetap ada.

### Riwayat migrasi (rekonsiliasi 10 November 2026)

**Tambahan M2, 17 November 2026:** cloud `campus-app` memuat lima migrasi tambahan: `20261117054431_m2_academic_workflow`, `20261117054456_m2_demo_seed_helper`, `20261117054854_m2_query_indexes`, `20261117105927_m2_staff_context`, dan `20261117111936_m2_demo_staff_email_guard`. Tiga belas versi lokal/cloud cocok pada pemeriksaan 18 November setelah tambahan `20261118033204_m2_staff_short_nip`; total enam migrasi M2. Lima belas tabel publik M2 mencakup periode, kurikulum, kelas/slot/acara, registrasi/cuti, tagihan/cicilan/transaksi/alokasi, KRS/isi, ekivalensi, dan notifikasi; tabel privat menyimpan izin staf, konfigurasi, audit. Seed pada akun Dante lama menghasilkan tujuh pilihan/19 SKS, dua registrasi, satu invoice/alokasi simulasi, tanpa ekivalensi atau akun duplikat. Catatan M1 berikut dipertahankan sebagai riwayat.

| Nama logis | File lokal | Versi yang dilaporkan Supabase |
|---|---|---|
| `student_profiles` | `20261030080557_student_profiles.sql` | `20261030080557` |
| `session_rpc_boundaries` | `20261031082535_session_rpc_boundaries.sql` | `20261031082535` |
| `student_biodata_sections` | `20261101020002_student_biodata_sections.sql` | `20261101020002` |
| `password_reset_otp` | `20261102071019_password_reset_otp.sql` | `20261102071019` |

Tabel ini kini memakai filename final yang cocok ledger cloud. Sebelumnya timestamp lokal berbeda; pemetaan awal dipertahankan di laporan M1. Pada 10 November hash empat SQL cocok setelah normalisasi akhir baris, lalu filename lokal diselaraskan tanpa menjalankan DDL lama atau menulis ulang ledger remote. Tiga migrasi M1 tambahan juga cocok ledger; lihat laporan M1. Backend baru tetap perlu provisioning terpisah, bukan db reset/push ke development yang sudah terisi.

### Backend pemulihan OTP — 2 November 2026

- Tabel `private.password_reset_challenges` menyimpan HMAC email/kode, ID challenge, pemilik opsional, waktu penerbitan/expiry, jumlah percobaan, dan konsumsi. Tidak ada kode asli atau password baru tersimpan di tabel.
- RPC `issue_password_reset`, `consume_password_reset`, `cancel_password_reset`, dan `revoke_password_reset_sessions` hanya dapat dieksekusi service-role. RLS tabel tidak memberi akses client; konsumsi mengunci baris sehingga kode tidak dapat dipakai dua kali bersamaan.
- Edge Function `password-reset` versi 1 **ACTIVE**, `verify_jwt=false` karena form berjalan sebelum login. Otorisasi perubahan tetap memakai OTP sah. `login-with-nim` tidak diganti.
- Akun harus terkonfirmasi, tidak dihapus/diblokir, memiliki profil aktif, dan tidak mempunyai MFA terverifikasi. Email dicek ulang saat konsumsi. Respons permintaan umum untuk mencegah pengungkapan akun terdaftar.
- Resend mengirim kode sebagai tugas latar Edge Runtime. `RESEND_API_KEY`, `RESET_EMAIL_FROM`, dan `RESET_OTP_SECRET` hanya di Secrets server; belum tersedia pada 2 November. Probe saat itu membuktikan respons konfigurasi kosong 503. Pada pemeriksaan 3 November, fungsi `password-reset` versi 2 ACTIVE dan pengiriman nyata delivered; lihat bagian J. Tidak ada deploy atau perubahan migrasi pada pemeriksaan 3 November.
- Panduan pengirim/domain, konfigurasi, batas keamanan, dan 12 langkah penerimaan: [Pemulihan OTP](docs/password_reset_otp.md).

## G. AI Chatbot Development

**Pembaruan 27 November:** uraian Ollama dalam bagian ini merupakan riwayat M1/implementasi legacy. Jalur chatbot aktif Planning 7 adalah **khusus informasi SIAKAD, deterministik/read-only dari Supabase**, bukan tutor umum/Ollama; lihat **Bagian Q** dan `docs/m2_chatbot_checkpoint.md`.


### Kemampuan yang tersedia

Chatbot bertujuan membantu mahasiswa dari berbagai tahap studi, termasuk pilihan semester 1–14. Pilihan semester merupakan konteks bantuan, bukan penetapan aturan masa studi resmi. Routing aplikasi didahulukan sebelum model agar istilah singkat tidak berubah menjadi definisi yang salah atau fakta akademik rekaan.

| Masukan | Perilaku yang dimaksud dan diimplementasikan |
|---|---|
| `jadwal`, `ujian`, `tugas`, `pengumuman` | Kebutuhan informasi hari ini; ketika sumber belum terhubung menyatakan keterbatasan tersebut |
| `ipk`, `krs`, `nilai`, `tagihan` | Kebutuhan catatan terbaru; tidak menghasilkan angka/status buatan |
| `jadwal?`, `ipk?` | Menawarkan pilihan pemeriksaan data/pengertian; pilihan waktu jika relevan |
| `jadwal besok?`, `ipk saya?` | Maksud eksplisit tetap didahulukan; tanda tanya tidak selalu meminta pilihan |
| `apa itu KRS?` | Glosarium terkurasi; definisi tidak diperlakukan sebagai kebijakan resmi kampus |
| `jdwl bsk`, `ksr`, variasi tertentu | Normalisasi pola yang memang dikenal; bukan pengenal seluruh salah ketik |
| `izin`, `ijin`, `surat izin` | Jalur Izin Online; pilihan pengajuan/status/penjelasan jika sesuai |
| `1`, `2`, `besok`, `pengertiannya` | Menggunakan pilihan/topik aktif; konteks lama dihapus ketika percakapan/topik berubah |
| Pertanyaan identitas sendiri | `ProfileAnswers` membaca `StudentProfile` sesi; tidak meminta model menebak |
| Pertanyaan belajar/penulisan umum | Ollama bila tersedia dan mode AI aktif; tetap mempunyai batas validasi/error |

Tanggal relatif dihitung dari waktu lokal perangkat, bukan kalender akademik resmi. “Sumber belum terhubung” harus dibedakan dari “pencarian berhasil dan hasilnya kosong”. Chat status izin tidak boleh mengaku membaca antrean server yang belum ada.

### Ollama, protokol dan respons

- Model terverifikasi dari source: `qwen2.5:1.5b`. Runtime portable dikunci oleh `runtime.ps1` pada rilis `v0.40.5` beserta checksum SHA-256. Ini versi yang dikonfigurasi proyek, bukan klaim rilis terbaru.
- Endpoint default `http://127.0.0.1:11435`; kandidat dapat berasal dari pilihan manual, `OLLAMA_URL`, host web, alamat emulator Android `10.0.2.2`, dan aset koneksi hasil startup.
- Pilihan manual/konfigurasi eksplisit tidak diam-diam dialihkan ke host lain. HTTP dibatasi ke alamat lokal/private yang diterima validator; endpoint tidak menerima userinfo, query, fragment atau path arbitrary.
- Pemeriksaan layanan memakai `/api/tags` dan memerlukan model yang sesuai. Generasi memakai `/api/chat`, `stream: false`, timeout 120 detik, `keep_alive` 5 menit.
- Parameter source: temperature 0,2; repeat penalty 1,2; repeat last n 512; konteks model 8.192; batas generasi 1.536. Perubahan parameter perlu evaluasi ulang.
- `chat_protocol.dart` membatasi konteks percakapan sekitar 6.500 karakter; ini bukan perhitungan token yang presisi. Pertanyaan awal dan pasangan pesan terbaru dipertahankan sesuai anggaran.
- Respons harus sesuai skema kategori/status/jawaban/informasi kurang/referensi/tindakan. Referensi resmi yang belum tersedia tidak boleh dibuat; tindakan harus `none` untuk jawaban model umum.
- Keluaran tidak lengkap, JSON rusak, atau status model tidak selesai ditolak. Controller menyediakan retry/cancel dan mengabaikan hasil permintaan yang sudah dibatalkan/berganti generasi.
- Instruksi dan pola penolakan membatasi perilaku, tetapi bukan pengganti otorisasi server. Model kecil masih dapat menghasilkan penjelasan umum kurang akurat.

### Draf dan penyuntingan bahasa

`draft_page.dart` menyediakan draf lokal dan kebutuhan formulir; `draft_editor.dart`/`draft_language.dart` membatasi perbaikan bahasa ke pasangan frasa yang diizinkan. AI memilih perubahan yang mungkin, lalu aplikasi menerapkannya dan pengguna meninjau. Teks asli dipertahankan bila gagal atau input berubah selama permintaan.

Nama, tanggal, dan lampiran tidak dikumpulkan otomatis untuk prompt penyunting. Namun isi alasan atau chat bebas yang diketik sendiri tetap dapat mengandung data pribadi dan ikut dikirim ke endpoint AI yang dipilih. Fitur ini bukan pemindai atau penyamaran PII otomatis. AI tidak menyetujui izin, tidak menandatangani surat, dan tidak mengunggah draf ke unit kampus.

### Auto-install, auto-start, dan batas jaringan

`flutter_hook.ps1` membuat fungsi `flutter` pada terminal yang memuatnya. Hanya ketika direktori berada pada proyek ini dan argumen pertama adalah `run`, hook memanggil `start.ps1 -RequireModel -Repair`, lalu meneruskan argumen ke `flutter.bat`. Perintah lain diteruskan langsung; tidak ada modifikasi SDK Flutter.

Pada penggunaan pertama, instalasi yang belum lengkap diunduh/dipulihkan: runtime sekitar 1,5 GB dan model sekitar 1 GB menurut pesan skrip. Unduhan pertama memerlukan internet dan kapasitas disk yang memadai. File parsial dapat dilanjutkan; checksum diperiksa sebelum ekstraksi; model diperiksa ulang melalui layanan. Penggunaan berikutnya memakai instalasi yang sudah lengkap dan menyalakan atau menggunakan kembali server proyek.

Mutex berdasarkan path proyek mencegah dua terminal mengunduh/menyiapkan server bersamaan. Pesan tunggu sekarang ditulis sekali dengan progres, tetapi tidak ada batas tunggu total untuk pemilik mutex yang masih hidup dan macet. Jika AI gagal disiapkan, hook saat ini **menghentikan kelanjutan Flutter run**. Gangguan DNS GitHub yang pernah terlihat merupakan kegagalan jaringan unduhan, bukan bukti source Dart gagal.

Server dijalankan tersembunyi dengan model/log/PID khusus `.local-ai/`, cloud dinonaktifkan melalui konfigurasi, dan port 11435 diperiksa agar proses lain tidak diambil alih. Host dipilih dari satu IP LAN fisik atau loopback. Aturan firewall dibatasi oleh skrip proyek; hak administrator mungkin diperlukan untuk akses LAN. Aset `connection.json` diperbarui sebelum Flutter membundel aplikasi.

**Batas penting:** auto-start ini bukan fitur bawaan semua `flutter run`. Ia berlaku jika hook termuat, misalnya terminal VS Code “Campus App (AI otomatis)” saat root proyek/workspace dibuka. Pull/clone sendiri tidak menjalankan installer. Terminal lain, Run/Debug IDE, `flutter.bat` langsung, macOS/Linux, dan aplikasi yang sudah diinstal pada HP tidak otomatis menjalankan hook PowerShell tersebut. HP/emulator memerlukan host Ollama yang menyala dan jaringan/alamat/izin yang sesuai. Browser HTTPS ke server HTTP lokal juga memerlukan evaluasi kebijakan browser sebelum deployment.

### Tahapan chatbot

| Tahap | Status | Implementasi dan pekerjaan tersisa |
|---|---|---|
| 1 — Prompting, konteks dan respons tanpa database | PARTIALLY COMPLETED | Prompt terpisah, batas data, glosarium, JSON dan error handling tersedia serta pernah diuji. Kualitas semantik model belum dapat dinyatakan selesai untuk seluruh pertanyaan |
| 2 — Percakapan dan layanan tanpa data mahasiswa | PARTIALLY COMPLETED | Pesan pendek, pilihan, lanjutan topik, semester, draf dan pintasan izin tersedia. Variasi bahasa dan workflow layanan masih perlu diperluas berdasarkan pengujian |
| 3 — Data akademik melalui backend/API aman | IN PROGRESS | Fondasi Auth/profil Supabase dan jawaban profil deterministik sudah ada. Jadwal/nilai/KRS/tagihan, RAG, akses staf dan tindakan backend AI belum terimplementasi |

Rencana tahap 3: buat API baca dengan otorisasi sesi/role, batas data per tugas, sumber/waktu pembaruan yang terlihat, dan pengujian lintas pengguna. Integrasikan sumber akademik hanya setelah repository terkait benar-benar tersedia. Tool/tindakan tulis harus eksplisit, tervalidasi dan dapat diaudit; jangan memberikan service-role key atau SQL bebas kepada model.

## H. UI/UX Development

### Identitas visual

Tema aktif adalah `AppTheme`: merah `#BD2134`, biru `#174C8A`, tinta `#08142A`, kertas `#EEF9FB`, hijau `#22D866`, muted `#697581`. Judul menggunakan PressStart2P, isi/form SpaceMono. Font beserta lisensi disertakan sebagai aset, sehingga tidak bergantung pada pemuatan font dari layanan eksternal.

`pixel-campus.png`, bingkai tegas, bayangan pixel, simbol fakultas dan avatar menciptakan gaya retro. `RetroTheme` alternatif masih ada dan menyebut font `CampusPixel` yang tidak terdaftar; tema tersebut bukan tema utama `CampusApp`. Komponen alternatif jangan dianggap sebagai desain aktif tanpa memeriksa pemanggil.

Komentar `app_theme.dart` menyebut referensi `index.css` Figma. Namun tidak ditemukan file desain/tautan Figma terverifikasi yang cukup untuk merekonstruksi spesifikasi lengkap. Referensi visual paling jelas dalam percakapan adalah screenshot SIAKAD pengguna. Tidak ada dasar mengklaim UI identik pixel demi pixel dengan Figma atau website referensi.

### Halaman dan pola interaksi

| Bagian | Implementasi visual/perilaku |
|---|---|
| Login/lupa password | Layout autentikasi bersama, input dan status konsisten, tombol proses, validasi, navigasi recovery |
| Dashboard | Header merah, kartu profil biru, Akses Cepat, panel informasi, progres dan grafik; data kosong ditampilkan secara eksplisit |
| Executive Menu | Desktop memakai menu/submenu; HP/tablet memakai drawer/expansion yang dapat digulir |
| Navigasi bawah dashboard HP | Beranda menggulir ke awal dashboard; Jadwal ke panel jadwal hari ini; Akademik ke Kemajuan Belajar; Profil ke kartu informasi mahasiswa. Chatbot tetap menjadi tombol utama di tengah |
| Halaman Akademik | Pilihan layanan memakai struktur menu Akademik yang sama dengan Executive Menu, termasuk Program Akademik bertingkat |
| Halaman akademik belum siap | Halaman detail kosong dengan pesan ketersediaan, bukan halaman transaksi palsu |
| Profil | Ringkasan kiri dengan foto dan informasi akademik; tujuh bagian: Biodata, Pendidikan, Keluarga, Pekerjaan, Disabilitas, Riwayat Keuangan, Berkas |
| Edit bagian biodata | Mode baca/edit, Simpan/Batal, field dikelompokkan, date picker, konfirmasi ketika meninggalkan perubahan |
| Edit preferensi | Halaman terpisah untuk panggilan, telepon, foto/varian avatar; bukan editor identitas akademik resmi |
| Berkas | Kategori, status tersedia, unggah/ganti/hapus dan ekspor; template resmi yang belum ada tidak dipalsukan |
| Chatbot | Dashboard HP memakai tombol tengah navigasi bawah; dashboard layar lebar dan halaman lain memakai tombol kanan bawah. Layar lebar membuka panel, HP/teks besar memakai layar penuh; sesi percakapan tetap dibagi dengan Akses Cepat |
| Izin | Form tanggal/kelas/bukti, daftar status, detail review, PDF; label simulasi perlu tetap jelas |

### Responsivitas, avatar, dan animasi

- Breakpoint umum: tablet 600 px, desktop 1.100 px; lebar konten maksimum umum 1.600 px. Tablet tidak lagi menggunakan empat menu rail kiri.
- Grid Akses Cepat menyesuaikan lebar dan ukuran teks; konfigurasi dasar mencapai 2/3/4/7 kolom pada rentang yang ditetapkan `responsive_layout.dart`.
- Profil dua kolom pada lebar sekitar 1.000 px ke atas bila skala teks memungkinkan; formulir menjadi dua kolom sekitar 640 px dan alamat dapat empat kolom sekitar 800 px.
- Chat panel pada lebar minimal 700 px dan skala teks sampai 1,3; ukuran panel maksimum 440 × 640 dengan ruang keyboard/padding diperhitungkan.
- Avatar pria, perempuan, netral adalah pilihan ilustrasi, bukan inferensi jenis kelamin. Avatar perempuan telah dibedakan melalui wajah/pakaian, bukan rambut saja. Foto pengguna memiliki prioritas; memilih varian tidak otomatis menghapus foto.
- Transisi bersama menggunakan fade/slide dan entrance bertahap; `MediaQuery.disableAnimations` dihormati. Durasi route utama sekitar 380 ms, reverse 280 ms.
- Tombol/input/status bersama memiliki dukungan fokus/semantics tertentu. Audit aksesibilitas lengkap dan uji pembaca layar belum tersedia.

### Kekurangan yang masih terlihat dari source

1. Struktur profil mengikuti referensi, tetapi warna header/font dan beberapa bentuk masih mengikuti tema aplikasi; kesamaan visual 100% belum dibuktikan.
2. Provinsi/kota masih masukan teks; belum dropdown bertingkat berbasis katalog wilayah resmi.
3. Halaman preferensi profil terpisah dari editor tujuh bagian; ini perlu dijelaskan kepada pengguna agar dua fungsi tidak dianggap duplikat.
4. Menu berisi layanan yang belum mempunyai backend. Pesan kosong harus tetap jelas dan konsisten.
5. Navigasi bawah menjadi pintasan gulir ke informasi dashboard. Indikator aktif mengikuti tombol terakhir yang diketuk, belum mengikuti guliran jari secara otomatis. Pengguna mengonfirmasi perubahan berhasil; posisi panel pada layar kecil, teks besar, dan kondisi pemuatan/error masih perlu diverifikasi lengkap.
6. Foto “semua format” tidak dapat dijamin: format tambahan bergantung decoder/codec perangkat dan batas sumber daya.
7. Belum ada bukti uji visual seluruh HP/iPad, keyboard virtual, pembaca layar, dan tema teks ekstrem pada aplikasi nyata.

## I. Authentication & Security

### Kontrol yang sudah diterapkan

| Area | Kontrol aktual | Bukti |
|---|---|---|
| Password | Diperiksa Supabase Auth; tidak disimpan sebagai password aplikasi; perubahan baru minimum 12 karakter pada service | `supabase_auth_service.dart`, Edge login |
| Login | Validasi NIM/password, POST, batas body yang diperiksa, pesan gagal generik, rate limit atomik | `supabase/functions/login-with-nim/index.ts` |
| Pemulihan OTP | Acak kriptografis 6 karakter campuran, HMAC-SHA-256, TTL 10 menit, sekali pakai, 5 percobaan; password 12–256 karakter dan kebijakan Auth | `password-reset/`, migrasi OTP, `password_reset.sql` |
| Batas pemulihan | 40/IP, 5 permintaan/email, 10 konfirmasi/email per 15 menit; kirim ulang minimal 60 detik | Edge handler + RPC rate limit/OTP |
| Rate limit | Batas konfigurasi Edge 40 per IP dan 8 per NIM dalam 15 menit; identitas pembatas di-hash | Edge + `consume_login_attempt` |
| Sesi | Tenggat 30 menit dari waktu sesi Auth di server; refresh/aktivitas tidak memperpanjang | SQL sesi, `SupabaseAuthService`, `AuthGate` |
| Penyimpanan token | `persistSession: false`; restart/refresh meminta login ulang | `supabase_config.dart` |
| Logout | State lokal langsung dibersihkan, route privat ditutup, revoke server dicoba | `main.dart`, `supabase_auth_service.dart` |
| Hak akses data | UUID pemilik + sesi valid pada RLS; kolom resmi tidak diberi UPDATE mahasiswa | Migrasi dan `profile_access.sql` |
| Berkas | Bucket privat, pembatasan path/MIME/ukuran, unduhan berotorisasi, nama ekspor disanitasi | Migrasi, `biodata_repository.dart` |
| Foto | Dekode, pembatasan input/dimensi pada jalur yang mendukung, resize, JPEG baru tanpa metadata asli | `profile_photo.dart` |
| Request terlambat | Penanda generasi/identitas dan disposal mencegah hasil lama mengganti sesi baru pada alur terkait | Auth/controller/repository dan tes |
| AI | Data profil tidak diambil otomatis untuk prompt; tindakan model dibatasi, jawaban personal memakai aplikasi | `profile_answers.dart`, `chat_protocol.dart` |
| Transport backend | Konfigurasi Supabase mewajibkan HTTPS | `supabase_config.dart` |

Batas dimensi foto terukur pada decoder raster adalah 40 megapiksel dan sisi 16.000 px; input maksimal 20 MiB, hasil utama maksimal sisi 1.024 px JPEG kualitas 88. Fallback codec platform memiliki perilaku decoder sendiri dan perlu diuji untuk format tambahan. Validasi file bukan pemindaian malware atau jaminan semua input berbahaya tertangani.

### Temuan dan hal yang belum dibuktikan

- Security advisor Supabase saat audit masih mengeluarkan **WARN leaked password protection disabled**. Evaluasi pengaktifan sesuai kemampuan paket: [panduan keamanan password Supabase](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection).
- Pemeriksaan advisor 2 November menunjukkan tiga **INFO RLS enabled no policy** pada `private.app_sessions`, `private.login_limits`, dan `private.password_reset_challenges`, sesuai desain tanpa akses langsung client. Jangan menambahkan policy permisif hanya untuk menghilangkan informasi advisor. Pemeriksaan akses melalui fungsi tetap diperlukan: [penjelasan linter Supabase](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy).
- Pengiriman OTP nyata sudah delivered pada 3 November; reset password dan login ulang end-to-end belum diuji. Tidak memerlukan port web tetap/deep link; konfigurasi callback hanya relevan untuk handler tautan Auth lama. Kegagalan provider membatalkan challenge pengiriman itu, dan respons request 200 sendiri bukan bukti email sampai.
- Reset mencabut sesi aplikasi melalui RLS dan refresh session Auth melalui global sign-out. JWT lama dapat tetap berlaku sampai expiry pada layanan yang hanya memeriksa JWT. Kode dikonsumsi sebelum perubahan Auth; kegagalan/timeout memerlukan pemeriksaan hasil login dan kode baru, bukan pemakaian ulang OTP.
- Konfigurasi menggunakan implicit flow dan token memori. Perubahan strategi Auth harus dievaluasi bersama kebutuhan platform, callback, sesi absolut dan tes; jangan mengganti hanya karena preferensi library.
- Ollama LAN menggunakan HTTP tanpa autentikasi aplikasi tersendiri. Firewall/CORS bukan pengganti otorisasi pengguna. Jangan mengekspos port ke internet atau menganggap layanan host aman untuk data produksi hanya karena lokal.
- Android mengizinkan cleartext traffic untuk kebutuhan AI lokal; iOS mengaktifkan local networking; macOS memiliki entitlement network client. Konfigurasi release perlu ditinjau per platform.
- Pengiriman salinan dokumen ke perangkat tidak dapat dibatalkan oleh logout. Kebijakan retensi, backup, akses staf, audit trail dan penghapusan data produksi belum ditetapkan lengkap.
- Tidak ada hasil audit penetrasi menyeluruh, uji beban rate limit nyata, atau bukti bahwa seluruh attack surface bebas masalah. Status analyzer bersih bukan sertifikat keamanan.

## J. Testing & Quality Assurance

**Pembaruan 27 November:** catatan tes awal di bawah bersifat historis. Hasil analyzer dan tes checkpoint M2 akhir, beserta batasnya, ada pada **Bagian Q**. Pengujian Planning 8 belum berlangsung.


### Struktur pengujian

| Kelompok | File utama | Yang diperiksa |
|---|---|---|
| Startup/Auth | `app_startup_test.dart`, `auth_service_test.dart`, `supabase_auth_test.dart`, `widget_test.dart` | Startup gagal, login, error HTTP, profil hilang, sesi, race login/logout dan navigasi |
| Profil/data | `profile_test.dart`, `biodata_test.dart` | Nilai kosong, whitelist, foto, telepon, validasi, konflik, kegagalan simpan dan urutan penggantian berkas |
| Profil/UI/ekspor | `profile_widget_test.dart`, `biodata_widget_test.dart`, `profile_export_test.dart` | Form, layout, interaksi dan pemilihan mekanisme simpan/berbagi dengan fixture |
| Dashboard/menu | `dashboard_data_test.dart`, `dashboard_widget_test.dart`, `executive_menu_test.dart` | Pemilihan jadwal, keadaan kosong, route/menu, layar kecil dan teks besar |
| Chatbot | `chatbot_logic_test.dart`, `chatbot_widget_test.dart`, `chat_quality_test.dart`, `student_intents_test.dart` | Routing, glosarium, pilihan singkat, konteks waktu, batas data dan respons UI |
| Koneksi/launcher | `chat_connection_test.dart`, `chat_launcher_test.dart` | Kandidat endpoint, pilihan eksplisit, penempatan dan penggunaan ulang route |
| Penyunting | `draft_editor_test.dart` | Perubahan bahasa terbatas, input berubah, kegagalan dan pembatalan |
| Izin | `leave_workflow_test.dart`, `leave_widget_test.dart` | Validasi, role lokal, keputusan, revisi, PDF, penerima kode unik dan UI |
| RLS/backend | `supabase/tests/profile_access.sql` | Pemilik/lintas akun/anon, kolom resmi, sesi habis/dicabut, Storage, biodata/keuangan |
| Skrip host | `tool/local_ai/test_autostart.ps1`, `test_recovery.ps1` | Pengait dan skenario pemulihan terisolasi; bukan bukti semua komputer sudah terpasang |
| Model nyata | `tool/local_ai/smoke.dart`, `evaluate.dart`, fixture kualitas | Koneksi dan skenario respons model; membutuhkan runtime/model yang aktif |
| Foto web | `tool/verify_profile_photo.dart` | Probe pipeline format foto pada runtime web |

Tidak ditemukan direktori suite `integration_test` lengkap. Fixture HTTP dan widget bukan pengganti uji login/penyimpanan pada backend nyata. SQL berbasis rollback merupakan pengujian integrasi akses database, bukan alur browser lengkap.

### Bukti hasil terakhir

| Bukti | Hasil yang dapat dibaca | Batas kesimpulan |
|---|---|---|
| Audit awal terhadap `build/profile-final-tests.log`, 1 November sekitar 14:19 | `+208: All tests passed!` | Bukti historis; file log sudah tidak tersedia pada 2 November; seluruh suite tidak dijalankan ulang untuk revisi nama |
| Audit awal terhadap `build/profile-final-analyze.log`, sekitar 14:18 | `No issues found!`, 5,4 detik | Bukti historis; file log sudah tidak tersedia; ada hasil analyze lebih baru di bawah |
| Audit awal terhadap `build/profile-final-build.log`, sekitar 20:23 | Build web selesai, kompilasi 163 detik; Wasm dry run succeeded | Bukti historis; log sudah tidak tersedia; bukan bukti deployment publik |
| Hasil sesi perbaikan emulator, 2 November: `test/app_startup_test.dart` dan `test/widget_test.dart` | Enam tes lulus | Subset startup/login, bukan seluruh suite dan bukan login nyata ke backend |
| Hasil sesi perbaikan emulator dan `build/app/outputs/flutter-apk/app-debug.apk`, 2 November | Build debug Android berhasil; APK dipasang dan UI tampil pada AVD | Tidak membuktikan build release, semua fitur, atau semua perangkat |
| `build/diagnostics/fixed-normal-run.png`, `fixed-keyboard.png`, dan `forgot-password.png` | Login, keyboard, dan tampilan lupa password teramati selama diagnosis | Screenshot lokal; email recovery tidak dikirim untuk tes tampilan dan login akun nyata di emulator belum diuji ulang |
| Hasil perintah setelah revisi nama, 2 November: `flutter analyze --no-pub` | `No issues found!`, 185,4 detik | Analisis Flutter/Dart pada source saat itu; bukan pemeriksaan TypeScript atau bukti runtime |
| Hasil perintah `flutter build windows --debug --no-pub`, 2 November | Build berhasil, 244,1 detik; `build/windows/x64/runner/Debug/campus_app.exe` tersedia | Build Windows debug; aplikasi Windows belum diuji secara interaktif |
| Revisi navigasi halaman, 2 November: empat file tes dashboard/navigasi/chatbot/Executive Menu | `+31: All tests passed!` | Bukti historis sebelum navigasi bawah dikembalikan menjadi pintasan gulir; bukan hasil pengujian revisi terakhir |
| Analisis revisi navigasi halaman sebelumnya | `No issues found!`, 82,6 detik | Bukti historis sebelum revisi pintasan gulir |
| `build/navigation-verification/dashboard-phone.png` pada pemeriksaan sebelumnya | Render widget 390 × 844 diperiksa; tombol Chatbot berada di tengah dan empat menu tertata tanpa overflow | Artefak lokal dapat ditimpa ketika tes dijalankan ulang; pemeriksaan sebelumnya tidak membuktikan perilaku gulir terbaru |
| Screenshot pengguna setelah revisi pintasan gulir | Format tiga file selesai tanpa perubahan; `flutter analyze --no-pub` menghasilkan `No issues found!`, 3,4 detik | Analisis Flutter/Dart bersih; bukan bukti seluruh tes atau build berhasil |
| Screenshot tes setelah revisi pintasan gulir | Empat file tes saat itu terlihat pada tahap `loading` | Bukti historis tidak lengkap; suite 218 terbaru di bawah sudah mencakup tes navigasi |
| Konfirmasi pengguna setelah revisi pintasan gulir | Pengguna menyatakan perubahan berhasil | Konfirmasi penggunaan; belum merupakan verifikasi lengkap seluruh perangkat dan kondisi pemuatan/error |
| Pemeriksaan metadata EXE, XML, dan penamaan setelah revisi | ProductName/FileDescription/InternalName `campus_app`, OriginalFilename `campus_app.exe`; XML terkait dapat diparse; nama lama tidak ditemukan pada pemindaian proyek | Pencarian tidak mencakup riwayat/objek `.git`, isi biner model, dan dependensi melalui symlink; bukan pengujian runtime seluruh platform |
| Konfirmasi pengguna pada percakapan | Login nyata menampilkan profil akun pengembangan yang dimaksud | Tidak otomatis membuktikan seluruh edit terbaru sudah diuji |
| Riwayat pengerjaan sebelumnya | Uji akses SQL rollback dan probe foto web dilaporkan berhasil | Tidak dijalankan ulang; log lengkap hasil tersebut tidak dipersistenkan sebagai bukti versi dalam dokumen ini |
| Screenshot editor pengguna terakhir | Deno terpasang; error merah hilang, tersisa satu lint deklarasi fungsi | Bukti editor pengguna, bukan hasil CI/deploy baru |
| `build/otp-flutter-test.log`, 2 November | **218 tes lulus**, `All tests passed!` | Seluruh suite Flutter, termasuk navigasi gulir dan OTP; jaringan/Auth/email memakai fixture |
| `build/otp-analyze.log` | `No issues found!`, 6,6 detik | Analisis Dart; bukan uji runtime |
| `build/otp-build-web.log` | Build web berhasil, 76,7 detik | Source terbaru termasuk OTP; bukan deploy publik atau uji email |
| `deno check`, `deno lint`, dan tes `password-reset/` | Pemeriksaan bersih; **15 tes lulus** | Handler, crypto, dan adapter SDK asli dengan transport HTTP tiruan; tidak mengirim email |
| `supabase/tests/password_reset.sql` pada proyek development | PASS; transaksi rollback | Hak akses, cooldown, salah/replay/expiry, batas percobaan, resend/cancel, email berubah, akun nonaktif/MFA, revoke; fixture tidak dipertahankan |
| Deploy dan `build/otp-remote-probe.json` | Fungsi v1 ACTIVE; OPTIONS 200, email invalid 400, Resend belum diatur 503 | Uji HTTP cloud tanpa reset akun atau email nyata |
| `build/otp-build-android.log` | Build gagal menunggu lock Gradle milik proses lain | Tidak menghentikan proses IDE pengguna |
| `build/otp-build-android-isolated.log` | Cache proyek terpisah melewati lock; gagal `JdkImageTransform` memakai JDK 26 | Masalah toolchain saat kompilasi `app_links`; bukan bukti error OTP Dart |
| `build/otp-build-android-jbr.log` | **BUILD SUCCESSFUL**, 1 menit 52 detik, 304 task; `assembleDebug` dengan JBR 25.0.3 Android Studio | Source OTP terbaru; cache proyek terpisah, JAVA_HOME hanya pada proses tes; pengaturan JDK global tidak diubah |

Probe foto pada pengerjaan sebelumnya mencakup JPG, PNG, GIF, BMP, TIFF, ICO, WebP dan penolakan byte invalid. Tes browser Flutter sempat terhambat pemuatan CanvasKit lokal/404 dan tidak boleh dilaporkan lulus; verifikasi memakai probe web terpisah sebagai bukti terbatas.

`docs/chatbot_quality.md` mencatat evaluasi terdahulu 12 alur dan suite 151 tes. Angka tersebut bersifat historis sebelum pengembangan profil terbaru, bukan konflik dengan log 208 tes. Tidak ada skor akurasi chatbot menyeluruh yang dapat dinyatakan dari hasil routing tersebut.

### Verifikasi aktivasi Resend — 3 November 2026

Pengguna mengonfirmasi penyimpanan tiga secrets melalui dashboard Supabase. Nilai secrets tidak dibaca, disalin ke repository, atau dicantumkan dalam laporan. Pengujian mengirim **satu** email OTP ke akun pengembangan milik pengguna melalui endpoint `password-reset`, bukan langsung melalui API pengiriman Resend.

| Pemeriksaan | Hasil | Batas bukti |
|---|---|---|
| Metadata Supabase | `password-reset` v2 ACTIVE; `login-with-nim` v2 ACTIVE | Tidak ada deploy atau migrasi baru pada pemeriksaan ini |
| Permintaan OTP cloud, sekitar 11:04 WIB | HTTP 200 dengan pesan umum; `build/otp-nov3-remote-probe.json` | Respons ini sendiri tidak menjamin delivery |
| Plugin Resend: metadata email hasil permintaan | **delivered**, waktu kirim 04:04:51 UTC / 11:04:51 WIB | Server email penerima menerima pesan; belum membuktikan posisi inbox/spam atau dibaca pengguna |
| Pemeriksaan isi email secara terbatas | Kode enam karakter, hanya huruf besar/angka, memuat keduanya; informasi berlaku 10 menit dan sekali pakai tersedia | Kode dan isi email privat tidak ditampilkan atau disimpan dalam laporan |
| `flutter analyze --no-pub` | **No issues found**, 4,5 detik; `build/otp-nov3-analyze.log` | Analisis Dart, bukan pengujian runtime perangkat |
| `flutter test --no-pub` | **218 lulus, 0 gagal**, sekitar 54 detik; `build/otp-nov3-flutter-test.log` | Seluruh suite otomatis; integrasi Auth/email pada tes memakai fixture |
| `deno check`, `deno lint`, `deno test supabase/functions/password-reset` | Check/lint bersih; **15 lulus, 0 gagal** | Tes handler dan adapter memakai transport tiruan |
| `supabase/tests/password_reset.sql` pada proyek development | **PASS**, transaksi rollback | Permissions, cooldown, kode salah/replay, batas percobaan, resend/cancel/expiry, email berubah, akun nonaktif/unknown/MFA, dan revoke; fixture tidak dipertahankan |

Pengujian Flutter sempat tertahan oleh pembatasan lingkungan eksekusi. Proses tes milik sesi ini dihentikan setelah command line diverifikasi, lalu perintah dijalankan ulang dengan akses yang diperlukan. Hasil di atas berasal dari pengulangan yang selesai; proses IDE pengguna tidak dihentikan.

**Belum diuji pada sesi ini:** memasukkan OTP melalui UI, mengganti password akun nyata, login dengan password baru, penolakan password lama, dan pencabutan sesi nyata lintas perangkat. Password pengguna tetap. Tidak ada build web/APK baru atau uji emulator interaktif pada 3 November; bukti build 2 November tetap bersifat historis. Domain pengirim untuk pemakaian umum juga belum diverifikasi dalam pengujian ini. Log `build/` diabaikan Git dan dapat hilang ketika `flutter clean`.

### Skill dan plugin yang tersedia — 3 November 2026

| Skill/plugin | Penggunaan dalam sesi |
|---|---|
| `caveman` | Tersedia dan digunakan untuk komunikasi ringkas; kelengkapan kode, pengujian, dan dokumentasi tidak dikurangi |
| `supabase:supabase` | Tersedia; connector digunakan untuk memeriksa fungsi cloud dan menjalankan tes SQL dengan rollback |
| `app-6a3c407853888191beddc2151c2b6f8b:resend-cli` / Resend | Skill tersedia dan digunakan; **integrasi plugin baru yang dicatat pada pembaruan ini**. Connector Resend digunakan untuk memeriksa email uji dan status delivered |

Executable `resend` belum ditemukan pada PATH lokal. Pemeriksaan memakai connector yang tersedia, sehingga tidak memasang CLI tambahan. Skill/plugin ini milik lingkungan asisten; tidak otomatis terpasang pada komputer anggota tim lewat clone/merge, dan ketersediaannya harus diperiksa kembali pada sesi/akun lain. Backend aplikasi memakai secrets server dan integrasi Resend dalam Edge Function, bukan bergantung pada plugin asisten.

### Matriks verifikasi platform (build 2 November; status tindak lanjut 3 November 2026)

| Target | Build | Runtime yang teramati | Pekerjaan tersisa |
|---|---|---|---|
| Web/Chrome | Build terbaru OTP berhasil pada 2 November | Login nyata pernah dikonfirmasi pengguna; probe foto terpisah tersedia; delivery OTP via endpoint terverifikasi 3 November | Uji penerimaan profil lengkap, reset OTP melalui UI, login ulang dan sesi lama |
| Android emulator | APK OTP terbaru berhasil dengan JBR Android Studio/cache terpisah | Pada diagnosis sebelumnya `Medium_Phone`, image Android 37.2 x86_64, GPU host; login, lupa password lama, keyboard tampil. APK OTP terbaru belum dijalankan interaktif | Verifikasi APK OTP terbaru, login nyata, persistensi, upload/ekspor, delivery OTP, kinerja |
| Android fisik | Belum diuji ulang | Belum ada bukti terbaru | Instalasi, jaringan Ollama, input, foto/berkas, dan seluruh alur utama |
| Windows desktop | Debug berhasil pada 2 November | Belum diuji interaktif | Startup, Auth, ekspor, koneksi AI, dan callback pada desktop |
| iOS/macOS | Konfigurasi identitas diperbarui; build belum diuji di host ini | Belum ada bukti terbaru | Build pada macOS/Xcode, signing, provisioning, callback dan alur fitur |
| Linux | CMake dan judul jendela diperbarui; build belum diuji di host ini | Belum ada bukti terbaru | Toolchain native, build dan alur fitur |

Seluruh durasi di atas merupakan hasil satu eksekusi pada host pengembangan, bukan benchmark atau batas waktu penerimaan. Artefak di `build/` tidak ikut Git dan dapat dibuat ulang. Untuk serah terima, gunakan hasil tertulis ini bersama source; jangan menganggap anggota tim menerima screenshot, log, atau executable lokal melalui merge.

### Analisis, format dan pemeriksaan berikutnya

Perintah untuk verifikasi ketika source berubah. Suite Flutter 218 tes, analisis, Deno, dan SQL OTP dijalankan ulang pada 3 November; delivery email nyata juga terverifikasi. Build web/Android berasal dari 2 November. Reset password dan login ulang melalui UI masih perlu pemeriksaan manual:

```powershell
flutter analyze
flutter test
dart format --output=none --set-exit-if-changed lib test
deno check .\supabase\functions\login-with-nim\index.ts
deno check .\supabase\functions\password-reset\index.ts
deno lint .\supabase\functions\password-reset
deno test .\supabase\functions\password-reset\handler_test.ts .\supabase\functions\password-reset\services_test.ts
flutter build web --no-web-resources-cdn
```

Tidak ada log pemeriksaan `dart format` terbaru yang cukup untuk mengklaim seluruh file sudah sesuai formatter. Pemeriksaan format di atas tidak menulis source. Jalankan tes terarah terlebih dahulu sesuai perubahan, lalu suite yang diwajibkan; jangan menjalankan build berat berulang tanpa alasan.

Checklist manual terbaru berada di `docs/profile_test_checklist.md`. Prioritas verifikasi: simpan–muat ulang–logout/login tiap bagian, foto nyata, dua jendela mengedit versi yang sama, jaringan terputus, dokumen, sesi 30 menit, akun kedua, password recovery, serta HP/emulator.

### M1 November 2026 — implementasi lokal 9–10 November 2026

- Fondasi profil, unggahan, password, sesi, dan startup tanpa AI diperbaiki. RPC transaksi profil/Biodata ditambahkan setelah probe membuktikan konflik telepon lintas editor dan pengguna mengotorisasi migrasi lokal.
- **247 tes Flutter lulus**, `dart analyze --fatal-infos` bersih; **15 tes Deno OTP lulus**, check/lint Edge bersih. **24 assertion SQL lokal lulus** pada PostgreSQL PGlite dengan migrasi aplikasi aktual; tes hook autostart/tanpa AI lulus. Detail build/penerimaan dan batas ada pada [laporan M1](docs/m1_account_foundation.md); angka subset tidak dijumlahkan.
- Build web final dan APK debug final lulus. Smoke Chrome login → Lupa password → login lulus tanpa console error atau pengiriman email. APK memakai JBR 25.0.3 proses build dan cache Gradle yang tersedia; `adb devices` tidak menemukan perangkat aktif, sehingga smoke Android belum dijalankan.
- Tahap awal hanya membaca cloud. Pada 10 November pengguna mengotorisasi penyelesaian development: tiga migrasi M1 + `private-file` versi 1 diterapkan, empat nama migrasi lama diselaraskan tanpa mengubah SQL atau ledger remote. Probe menemukan retry 40001 dan cache Storage sesudah expiry; diperbaiki dengan PT409 dan gateway POST + RLS operasi delete saja untuk SELECT Storage. **95 assertion cloud, 33 assertion SQL lokal, 248 tes Flutter, 22 tes Deno lulus**. Dua akun fixture per percobaan dan objek uji dibersihkan; pemeriksaan akhir 0 fixture/0 objek. Analyzer bersih; build web/APK gateway terbaru lulus. Akun pengguna tidak diubah. Penerimaan manual tetap terbuka.

### M1 November 2026 — salinan bersih dan serah terima final 15 November 2026

- Eksekusi awal 11 November lulus (248 tes, web/APK). Pemeriksaan 15 November menemukan perubahan lockfile working tree, sehingga validasi diulang memakai snapshot terbaru 270 file di `build/m1-clean-final`, tanpa cache/output build/model AI atau konfigurasi Android lokal. Cache `build/m1-final-pub-cache` dan `build/m1-final-gradle-cache` baru/kosong; SDK Flutter 3.47.5/Dart 3.13.4, Android SDK, dan JBR 25 sudah terpasang.
- Hasil final 15 November: `pub get --enforce-lockfile` berhasil, lockfile tetap SHA-256 `3ff0a6e48ff0f69fdbad9f7ca8bc6d89f67282daf478b0341e541b1a64548a45`; analyzer bersih, **248 tes lulus** (74 detik), web berhasil (227 detik), APK debug berhasil (Gradle 758,5 detik). Semua pemeriksaan exit 0. Warning native-access Java, SDK XML, dan Java 8 dependency bukan kegagalan build. Log lokal `build/m1-final-*.log`; hasil historis tetap di laporan M1.
- Paket `build/review/campus_app_M1_20261115.zip`: 270 file source + `MANIFEST.sha256` + `REVIEW_METADATA.json`; CRC dan hash diverifikasi. APK terpisah `build/review/campus_app_M1_20261115-debug.apk`, checksum pada `build/review/campus_app_M1_20261115.sha256`. Source aplikasi/config/test sama dengan snapshot teruji; pembaruan akhir hanya dokumentasi. SDK/JDK/OS masih prasyarat host, bukan provisioning mesin kosong.
- Uji runtime HP/emulator, tunggu TTL OTP 10 menit/sesi 30 menit, dan jam perangkat fisik diterima pengguna dengan pengecualian; tidak diklaim PASS. Ringkasan akhir **56 PASS + 4 ACCEPTED EXCEPTION**. Pengujian browser simulasinya tetap dicatat dengan batas bukti. Tidak ada commit/push/deploy atau perubahan database pada tahap serah terima.

## K. Development History & Technical Decisions

### Verifikasi M2 cloud — 17 November 2026

Backend dan seed M2 sudah aktif setelah izin eksplisit pengguna. Source tes `tool/m2_cloud_smoke.sql` lulus 46 assertion pada PostgreSQL cloud dengan role authenticated; fixture sesi/izin/keputusan di-ROLLBACK dan keadaan awal diperiksa kembali. Login pengguna melalui Chrome membuktikan UI membaca snapshot cloud, KRS/keuangan/jadwal/ekivalensi, menulis status notifikasi, serta mengekspor .ics dengan waktu WIB yang benar. Suite source: Flutter 257 PASS, akademik terbaru 8 PASS dengan cakupan tumpang tindih, backend 24 PASS, SQL M2 final 167 assertion, analyzer/build web/APK PASS. Runner widget Chrome tidak selesai loading; smoke interaktif cloud berbeda dan berhasil. UI petugas, dua akun nyata, race transaksi baru, serta kalender/perangkat tetap terbuka. Detail dan penolakan fixture persisten oleh review otomatis ada di [laporan M2](docs/m2_academic_workflow.md). M1 dan empat pengecualian tetap berlaku.

### Pemulihan OTP dan Resend — 2 November 2026

Permintaan pengguna mengganti link email pada form Lupa password menjadi kode enam karakter campuran huruf besar dan angka. Kode dibuat di server dengan generator kriptografis, disimpan sebagai HMAC, berlaku 10 menit, maksimal lima percobaan, dan dikonsumsi atomik sebelum perubahan password. Form memeriksa format email; server memeriksa akun yang memenuhi syarat tanpa mengungkap keberadaan akun kepada pemohon.

Resend dipilih karena pengguna belum memiliki layanan email. Migrasi dan Edge Function sudah diterapkan, tetapi tiga secrets pengirim belum tersedia. Tes HTTP memakai transport tiruan dan tes SQL melakukan rollback; tidak ada email nyata atau password pengguna yang diubah. Panduan aktivasi dan penerimaan lengkap tersedia di `docs/password_reset_otp.md`.

Build APK terbaru sempat terhalang lock Gradle milik proses lain dan JDK 26. Build akhirnya berhasil dengan cache proyek terpisah serta JBR 25.0.3 Android Studio yang dipilih hanya pada proses build. Proses IDE pengguna tidak dihentikan dan pengaturan Java global tidak diubah. Karena itu keberhasilan build terisolasi belum menjamin terminal tim dengan JDK berbeda langsung berhasil.

### Milestones Oktober 2026 — riwayat yang didukung Git

| Tanggal | Commit | Catatan yang dapat diverifikasi dari riwayat |
|---|---|---|
| 11 Oktober 2026 | `7ea822a` | Pengisian README |
| 11 Oktober 2026 | `cc02aeb` | Penambahan komentar untuk membantu pemahaman kode |
| 11 Oktober 2026 | `b028037` | Perubahan remember-me/sesi 30 menit dan UI lupa password; implementasi Auth kini sudah berubah lagi |
| 11 Oktober 2026 | `e7a382d` | Penambahan submenu/executive menu sesuai referensi dengan desain aplikasi |
| 16 Oktober 2026 | `0cbd9f5` | Perubahan UI |
| 19 Oktober 2026 | `125b9bc` | Instalasi/integrasi Ollama |
| 23 Oktober 2026 | `697e56d` | Pengembangan chatbot dan Izin Online |
| 26 Oktober 2026 | `18a661c` | Berhenti melacak sebagian registrant plugin Flutter |
| 26 Oktober 2026 | `cfa04f2` | Pembaruan dependensi hasil pub get |
| 29 Oktober 2026 | `a4d7239` | Perbaikan Ollama dan pemasangan otomatis |
| 30 Oktober 2026 | `5c9acc0` | Perubahan gitignore; HEAD saat audit |

Riwayat commit di atas menjelaskan tonggak yang terlihat, bukan rekonstruksi setiap perubahan. Pada 2 November 2026, penamaan proyek, konfigurasi platform, dan modul IDE diseragamkan menjadi `campus_app`. Bundle identifier iOS/macOS memakai `com.example.campusApp` karena format Apple tidak menerima underscore. Tanggal dan alasan penamaan awal tidak ditetapkan dari konfigurasi saat ini.

### Keputusan setelah HEAD dan konteks kerja

1. Pengguna memilih branch `marcell-works` untuk pendataan nyata. Proyek Supabase dibuat setelah konfirmasi organisasi/region; akun Auth dibuat langsung oleh pengguna tanpa membagikan password.
2. Login dummy diganti Supabase; source data demo profil dan auth lama ditandai dihapus. Kode tes tetap mempunyai fake service.
3. Data akademik belum diberikan sehingga dashboard tetap memakai repository kosong. Nilai dan tagihan dari screenshot bukan seed data.
4. Profil diperluas menjadi tujuh bagian mengikuti referensi. Foto menerima lebih banyak format dengan konversi, telepon lokal diterima, avatar perempuan diperbaiki, dan email tampilan/kontak/Auth dipisahkan.
5. Masalah Deno di VS Code berkaitan dengan pengenalan runtime/workspace: saat folder induk dibuka, setting `.vscode` proyek tidak otomatis menjadi setting root. Membuka root `campus_app` dan mengaktifkan ekstensi Deno menyelesaikan error merah yang ditunjukkan pengguna; satu lint masih terlihat.
6. Auto-start AI diterapkan pada sisi host melalui hook PowerShell, karena aplikasi web/HP tidak dapat diasumsikan memiliki izin menyalakan executable host. Runtime/model dipisahkan per proyek dan diabaikan Git.
7. Pemilihan kode dosen pada izin ditujukan menghindari ambiguitas nama sama. Penerima contoh dengan nama sama sengaja dipertahankan untuk menguji logika tersebut.
8. Perbaikan Android memisahkan masalah identitas native dari layar hitam emulator. `namespace`, `applicationId`, package Kotlin, dan manifest kini konsisten. Layar hitam yang tersisa dipulihkan dengan cold boot pada AVD yang diuji.
9. Penyeragaman nama proyek mencakup konfigurasi platform, metadata executable, modul IDE lokal, dan metadata widget preview. Identitas Apple memakai camelCase untuk mengikuti format bundle identifier. Riwayat Git tidak ditulis ulang.

Perubahan Supabase/profil/platform/dependensi/test yang sedang berada di working tree belum dapat diidentifikasi oleh satu commit final. Sebelum berbagi dengan anggota tim, tinjau diff, pisahkan data sensitif, dan pastikan file baru yang diperlukan ikut dalam perubahan yang disetujui. Dokumen ini tidak melakukan commit, push, merge, atau perpindahan branch.

### Revisi Android dan emulator — 2 November 2026

**Masalah pertama: activity tidak ditemukan.** Log pengguna sebelumnya menunjukkan `ClassNotFoundException` saat Android mencoba membuka activity. Kondisi source yang diperiksa sekarang:

- `android/app/build.gradle.kts`: `namespace` dan `applicationId` adalah `com.example.campus_app`.
- `android/app/src/main/kotlin/com/example/campus_app/MainActivity.kt`: package `com.example.campus_app`, class `MainActivity` mewarisi `FlutterActivity`.
- `android/app/src/main/AndroidManifest.xml`: activity `.MainActivity`.
- Runner Kotlin pada path lama ditandai dihapus di Git; runner pada path baru masih untracked saat pembaruan ini. Keduanya perlu ditinjau dalam perubahan yang akan dibagikan agar clone tidak kehilangan runner.

**Masalah kedua: layar hitam setelah APK berhasil berjalan.** Pada AVD `Medium_Phone`, Flutter dan inisialisasi Supabase sudah berjalan, tetapi tampilan tidak terlihat ketika memakai kondisi Quick Boot lama. APK yang sama menampilkan login dan lupa password setelah cold boot dengan GPU host dan renderer bawaan. Percobaan menonaktifkan Impeller tidak menyelesaikan kondisi boot yang bermasalah. Bukti tersebut mengarah pada keadaan emulator yang dipulihkan, bukan membuktikan bahwa semua layar hitam selalu berasal dari Quick Boot.

Perbaikan yang disediakan melalui `tool/android/configure_emulator.ps1`:

1. Menerima nama AVD eksplisit dan memvalidasi format namanya.
2. Menolak perubahan ketika proses emulator masih aktif.
3. Menghormati `ANDROID_AVD_HOME`/`ANDROID_USER_HOME`, lalu membaca lokasi AVD dari berkas indeksnya.
4. Mengubah hanya `fastboot.forceChosenSnapshotBoot=no`, `fastboot.forceColdBoot=yes`, dan `fastboot.forceFastBoot=no`.
5. Membuat cadangan `config.ini.campus-backup-*` sebelum menulis; pemanggilan ulang tidak menulis jika konfigurasi sudah sesuai.
6. Tidak menghapus data pengguna/snapshot atau mengubah GPU, RAM, dan renderer Flutter.

Setelah konfigurasi, emulator dibuka secara normal tanpa flag pemulihan khusus. Perintah `flutter run -d emulator-5554 --no-pub` melalui hook proyek berhasil menyiapkan Ollama dan menampilkan login beserta keyboard. Model tetap berada di host; keberhasilan startup server bukan bukti evaluasi ulang kualitas semua jawaban AI. Frame terlewat masih tercatat saat startup debug, sehingga optimasi kinerja belum dinyatakan selesai. Panduan dan cara mengembalikan konfigurasi tersedia di `docs/android_emulator.md`.

### Penyeragaman nama proyek — 2 November 2026

| Bagian | Hasil akhir | Bukti konfigurasi |
|---|---|---|
| Package Dart | `campus_app` | `pubspec.yaml`; nama sudah sesuai sebelum revisi native terakhir |
| Android | `com.example.campus_app` | Gradle, package/path `MainActivity.kt`, manifest |
| Windows | Proyek/binary/judul `campus_app`; executable `campus_app.exe` | `windows/CMakeLists.txt`, `runner/main.cpp`, `runner/Runner.rc` |
| Linux | Binary/judul `campus_app`; application ID `com.example.campus_app` | `linux/CMakeLists.txt`, `runner/my_application.cc` |
| iOS | Display name dan CFBundleName `campus_app`; ID `com.example.campusApp` | `ios/Runner/Info.plist`, `Runner.xcodeproj/project.pbxproj` |
| macOS | Produk `campus_app.app`; ID `com.example.campusApp`; test host mengikuti produk baru | `macos/Runner/Configs/AppInfo.xcconfig`, project Xcode dan scheme Runner |
| Modul IDE lokal | `campus_app.iml`, `android/campus_app_android.iml` | Kedua berkas dan referensi `.idea/modules.xml` |
| Widget preview lokal | Nama/title `campus_app` | `.widget_preview/web/index.html` dan `manifest.json` |

Bundle identifier Apple menggunakan `campusApp` karena underscore tidak diterima pada identifier tersebut; nama produk tetap `campus_app`. Identifier target `RunnerTests` ikut diselaraskan. Identitas visual SIAKAD/EsaFIK dan skema callback Auth `campusapp` tetap dipertahankan. Penggantian nama teknis tidak mengganti proyek Supabase, akun, ataupun isi database.

Pemindaian ulang source, konfigurasi, berkas lokal yang relevan, dan nama path tidak menemukan sisa nama proyek lama. Riwayat Git tetap menyimpan nama terdahulu; tampilan diff/penghapusan path lama pada Source Control merupakan bagian normal perubahan sebelum commit. File IDE/cache yang diabaikan Git tetap bersifat lokal. Untuk Apple, perubahan bundle ID perlu dicocokkan dengan signing/provisioning pada host rilis sebelum distribusi; build Apple belum diverifikasi di Windows.

### Dokumentasi lama yang perlu dibaca secara kritis

`docs/izin_online.md` masih menjelaskan akun demo dan perilaku sesi simulasi. `docs/chatbot_quality.md`/`smart_chatbot.md` masih memiliki kalimat dari fase tanpa backend yang kini tidak berlaku bagi profil. Komentar `_quickAction` menyebut Biodata belum siap meskipun handler sudah membuka profil nyata; komentar repository dashboard juga masih menyebut login simulasi. Source yang aktif, tes, dan backend harus didahulukan ketika terjadi pertentangan tersebut. File lama tidak diubah dalam audit ini.

## L. Known Issues & Technical Debt

Prioritas merupakan penilaian kebutuhan pengembangan, bukan klaim semua risiko sudah dieksploitasi. “Terverifikasi” berarti keadaan terlihat pada source/metadata/log; dampak potensial tetap dibedakan dari kejadian yang sudah terjadi.

| ID/Prioritas | Masalah dan komponen | Penyebab/status bukti | Risiko | Solusi yang disarankan | Status penyelesaian |
|---|---|---|---|---|---|
| L01 CRITICAL untuk handover | Patch M1 belum berada dalam commit | Awal M1 HEAD 733f6bf hanya dua dokumen berubah; patch M1 kini lokal | Clone belum memperoleh perbaikan M1/RPC | Tinjau paket dan commit/push hanya setelah instruksi pengguna | Terbuka; source OTP lama sudah tracked |
| L02 HIGH (ditutup 10 November) | Timestamp migrasi lokal/cloud dahulu berbeda | Tujuh filename dan hash kini cocok ledger cloud; mapping historis di laporan M1 | Hindari mengulang empat DDL lama | Filename lokal diselaraskan; tiga migrasi M1 diterapkan tanpa menulis ulang ledger remote | Selesai pada development |
| L03 HIGH | Verifikasi M2 belum lengkap | Repository/RPC/seed cloud aktif; 46 assertion cloud dan UI mahasiswa lulus | UI petugas, dua akun nyata, race transaksi baru, kalender/perangkat belum terbukti; chatbot jadwal tetap M3 | Tentukan akun petugas dan lengkapi batas verifikasi pada laporan M2 | IN PROGRESS; bukan blokir penerapan cloud |
| L04 HIGH | Izin hanya memori dan penerima contoh | `LeaveRepository`, `demoLecturers`; logout akun nyata membersihkan data sesi | Pengajuan hilang; tidak sampai kepada BAP/dosen perangkat lain | Backend izin, transaksi review, Storage bukti dan inbox | Simulasi terimplementasi; backend belum |
| L05 HIGH | Login staf belum tersedia | RPC hanya `student`; profil mengharapkan `students` | UI BAP/dosen tidak dapat digunakan sebagai layanan nyata melalui login sekarang | Provisioning staf, pemetaan identitas dan akses role server | Belum diimplementasikan |
| L06 HIGH | Reset OTP dan persistensi belum uji nyata lengkap | Backend OTP deployed; satu email nyata delivered 3 November; checklist tersedia | Delivery tidak membuktikan reset/login/pencabutan sesi pada perangkat | Jalankan checklist OTP/profil tanpa membagikan rahasia; verifikasi domain untuk pemakaian umum | NEEDS VERIFICATION |
| L07 HIGH sebelum produksi | Leaked password protection nonaktif | WARN security advisor saat audit | Password yang bocor tidak memperoleh perlindungan tambahan tersebut | Aktifkan bila tersedia; verifikasi kebijakan password backend | Terbuka |
| L08 HIGH sebelum deployment | AI LAN HTTP tanpa Auth aplikasi; cleartext Android luas | Terverifikasi konfigurasi; eksploitasi tidak diuji | Akses jaringan tidak diinginkan/mixed content dan kegagalan pada web publik | Rancang gateway terautentikasi/TLS atau batasi mode development; uji platform | Rekomendasi belum diterapkan |
| L09 MEDIUM | Hook AI menghalangi Flutter ketika unduhan gagal | M1 menambahkan CAMPUS_SKIP_AI=1; tes hook lulus | Autostart normal tetap memerlukan AI, jalur tanpa persiapan tersedia | Gunakan opsi terminal yang didokumentasikan saat AI belum siap | Jalur tanpa AI terselesaikan lokal |
| L10 MEDIUM | Auto-start terbatas terminal Windows yang memuat hook | `.vscode`, workspace, PowerShell | Klaim “semua flutter run di semua komputer” menyesatkan | Panduan bootstrap lintas shell/OS dan tes clone baru | Sebagian; perlu validasi |
| L11 MEDIUM | Mutex menunggu tanpa timeout total | Loop `start.ps1`; abandoned mutex ditangani | Proses hidup yang macet membuat terminal lain menunggu lama | Tambahkan diagnosis pemilik/progres dan strategi batas waktu terukur | Terbuka; bukan bukti deadlock sekarang |
| L12 MEDIUM | Storage dan metadata tidak atomik | Cleanup best effort pada repository | Objek orphan atau status operasi tidak pasti saat jaringan putus | Rekonsiliasi/pembersihan server, idempotensi, pengujian kegagalan | Mitigasi sebagian |
| L13 MEDIUM | Validasi dokumen bukan malware scan | Pemeriksaan tipe/signature/ukuran | Isi berkas berbahaya belum disaring menyeluruh | Kebijakan unduh, pemindaian/quarantine sesuai kebutuhan institusi | Belum diimplementasikan |
| L14 MEDIUM | Format foto tambahan dan batas decoder platform | Fallback codec HEIC/AVIF tergantung platform | File valid di satu perangkat gagal di perangkat lain; risiko sumber daya belum diuji menyeluruh | Matriks format/perangkat, pesan konversi dan batas yang konsisten | Sebagian; NEEDS VERIFICATION |
| L15 MEDIUM | Katalog wilayah dan template resmi belum tersedia | Form teks provinsi/kota; tanpa template resmi | Variasi penulisan/kebutuhan dokumen belum sesuai final | Sumber wilayah resmi dan template yang disetujui | PLANNED |
| L16 MEDIUM | Dokumentasi/komentar lama bertentangan dengan source baru | Contoh di bagian K | Pengembang mengaktifkan kembali dummy atau salah menilai fitur | Perbarui dokumen/komentar pada tugas terpisah | Terbuka; audit hanya mencatat |
| L17 MEDIUM | LLM kecil dan pengenal pola tidak mencakup semua bahasa | Evaluasi historis pernah salah definisi/pengulangan | Jawaban umum kurang tepat/maksud pesan terlewat | Glosarium, corpus regresi dan penilaian manusia; jangan hanya memperpanjang prompt | Mitigasi sebagian |
| L18 MEDIUM | Belum CI/CD dan uji perangkat lengkap | Tidak ada workflow aplikasi atau suite integration_test; startup satu AVD dan build Windows kini terverifikasi | Regresi/perbedaan platform tidak segera terdeteksi | CI analyze/test/build, staging, dan perluasan matriks perangkat pada bagian J | Verifikasi manual sebagian; CI belum diimplementasikan |
| L19 LOW | Satu lint TypeScript deklarasi fungsi dalam blok | Screenshot terakhir pada `allowed()` di Edge | Noise editor; bukan bukti runtime gagal | Refactor kecil dengan parameter/scope tetap benar pada tugas kode berikutnya | Belum diperbaiki; perlu cek ulang diagnostik |
| L20 LOW | Tema alternatif/font tidak terdaftar dan ignore duplikat | `retro_theme.dart`, `.gitignore`; bagian penamaan lama sudah diselesaikan pada 2 November | Kebingungan pemeliharaan | Audit pemanggil dan rapikan hanya setelah cakupan jelas | Terbuka sebagian; penamaan proyek selesai pada cakupan bagian K |
| L21 MEDIUM | Konsistensi visual referensi dan penerimaan navigasi bawah | Navigasi gulir/Chatbot tercakup suite 218 tes yang lulus | Posisi gulir dan tampilan perangkat nyata masih perlu diperiksa | Uji Beranda, Jadwal, Kemajuan Belajar, kartu Profil, serta Chatbot | Pengguna mengonfirmasi berhasil; penerimaan lintas perangkat tetap diperlukan |
| L22 HIGH sebelum produksi | Backup, retensi, audit kegiatan dan operasi pengelola belum lengkap | Tidak ditemukan implementasi/panduan operasional lengkap | Data dan keputusan layanan sulit dipulihkan/dilacak | Tetapkan kebijakan, backup/restore drill, audit trail dan pemantauan | PLANNED |
| L23 MEDIUM | Layar hitam dari kondisi boot AVD yang diuji | APK yang sama tampil setelah cold boot; startup normal setelah konfigurasi berhasil | Host anggota tim masih dapat mengalami masalah emulator berbeda | Terapkan panduan per AVD yang bermasalah; kumpulkan log jika tetap terjadi | Terselesaikan pada `Medium_Phone`; pengaturan host tidak ikut merge |
| L24 MEDIUM | Kinerja startup debug dan matriks build native belum lengkap | Frame terlewat pada emulator; build Windows berhasil tetapi runtime belum diuji; Apple/Linux belum dibangun | Build sukses disalahartikan sebagai kesiapan semua perangkat | Profil kinerja dan uji alur lintas platform sesuai matriks J | NEEDS VERIFICATION |

## M. Development Roadmap

Roadmap berikut adalah rencana dari kondisi audit, bukan instruksi otomatis mengubah sistem. Nomor fase mengikuti struktur yang diminta; sebagian pekerjaan backend fase 3 sudah mendahului penyelesaian akademik fase 2 dan tidak perlu diulang.

| Fase | Tujuan | Pekerjaan utama | Dependensi | Kriteria selesai | Status aktual |
|---|---|---|---|---|---|
| PHASE 1 — Foundation & Stabilization | Fondasi dapat diteruskan tim secara konsisten | Handover perubahan belum commit, selaraskan history migrasi, bersihkan dokumentasi basi, validasi lingkungan/hook | Working tree lengkap dan akses repo/backend yang sah | Clone baru mendapat source yang benar; setup terdokumentasi; tidak ada ketidakjelasan sumber aktif; regresi inti lulus | M1 November 2026 ACCEPTED WITH TEST EXCEPTIONS: salinan bersih dan paket handover selesai; commit/push serta sinkronisasi clone tim menunggu otorisasi |
| PHASE 2 — Core Academic Features | Jadwal, KRS, hasil studi, presensi dan informasi benar-benar berfungsi | Definisikan model/layanan akademik, halaman nyata, empty/error/loading states, aturan studi resmi | Sumber data dan backend fase 3; keputusan kampus | Mahasiswa hanya melihat catatannya; alur akademik disetujui; data dan perhitungan teruji | PARTIALLY COMPLETED: workflow M2 aktif di cloud; nilai/presensi resmi belum tersedia dan verifikasi staf masih terbuka |
| PHASE 3 — Database & Backend Integration | Penyimpanan dan hak akses semua modul | Pertahankan Auth/profil; lanjutkan schema akademik, staf, izin, keuangan, provisioning dan audit | Rekonsiliasi migrasi, model domain dan otorisasi | RLS/akses negatif lulus; persistensi lintas sesi/perangkat; migrasi dapat diulang pada lingkungan baru | IN PROGRESS: M1 dan backend akademik M2 terintegrasi cloud; provisioning staf dan domain lain belum lengkap |
| PHASE 4 — AI Chatbot Integration | Bantuan berbasis sumber yang akurat dan terbatas hak akses | Pertahankan routing/glosarium; tambah API baca resmi, evaluasi, provenance, gateway sesuai deployment; RAG jika sumber tersedia | Backend akademik, dokumen resmi, kontrak privasi | Jawaban dapat ditelusuri; tidak membocorkan lintas akun; fallback jujur; skenario pendek dan adversarial lulus | PARTIALLY COMPLETED: AI lokal/routing/profil tersedia; akademik/RAG belum |
| PHASE 5 — Advanced Features | Layanan kampus dan komunikasi lengkap | Izin mahasiswa–BAP–dosen nyata, notifikasi, kalender, konseling, tugas akhir/program lain; pembayaran bila masuk scope | Peran staf, backend transaksi, kebijakan layanan | Pengajuan dan keputusan tercatat/terkirim tepat; PDF konsisten; notifikasi dan layanan dapat diuji lintas akun | PARTIALLY COMPLETED: notifikasi, ekspor kalender, pembayaran simulasi dan cuti M2 aktif; Izin Online masih prototipe, layanan lain PLANNED |
| PHASE 6 — Security, Testing & Optimization | Sistem stabil dan aman sesuai target penggunaan | Recovery nyata, multiuser, perangkat, aksesibilitas, kinerja, file besar, backup, hardening jaringan dan CI | Modul siap, staging dan data uji yang aman | Bukti uji terarsip; temuan penting ditutup; performa/aksesibilitas memenuhi target yang disepakati | IN PROGRESS: unit/widget/RLS ada; belum audit produksi lengkap |
| PHASE 7 — Finalization & Deployment | Paket demonstrasi/rilis dan operasional | Identitas app, signing, hosting, config environment, monitoring, runbook, onboarding staf dan acceptance | Fase relevan selesai dan persetujuan pemilik sistem | Release dapat dipasang; konfigurasi aman; rollback/restore diketahui; scope demo/produksi tertulis | PLANNED untuk rilis; penamaan seragam, build web historis serta APK/Windows debug berhasil; deployment belum |

## N. Priority Tasks & Next Development Steps

**Prioritas AKTIF per 11 Desember 2026, pasca Stage 4:** gunakan bukti paling baru: `flutter analyze` **0 issues**; targeted regression **11/11 PASS**; seluruh suite Flutter **418/418 PASS**; **3/3 build PASS**; **27/27 migrasi sinkron** dan fungsi Cloud presensi tersedia; otorisasi STEP 3C **18/18 PASS**; transaksi STEP 3D rollback **0/0/0**. **Langkah utama berikutnya adalah AUDIT ULANG SRS D26-M1**, termasuk 22 FR, 9 NFR, 31 AC, 14 BR, serta penutupan A01-A11 berbasis bukti per item. Race dua koneksi dan `monitor_detail` positif dengan sesi final belum boleh ditandai PASS tanpa pengujian. Uji manual aplikasi tetap DEFERRED dan tidak diklaim lulus. Jangan mengulang seluruh Flutter suite/build tanpa perubahan relevan atau perintah auditor. Tinjau `USERS.md`, status Git, perubahan file dan kredensial sebelum commit/push; **pembaruan dokumentasi ini sendiri tidak melakukan mutasi Cloud atau operasi Git**. Baca [Bagian W](#w-checkpoint-final-stage-4-d26-m1-11-desember-2026).

**Prioritas historis per 10 Desember 2026 (tidak berlaku sebagai status terbaru):** STEP 8E sudah PASS 5/5. Jangan mengulang analyzer, suite 401 tes atau tiga build tanpa perubahan source yang relevan. **Dokumentasikan STEP 8D sebagai PENDING**, karena monitoring BAP positif masih memerlukan target sah dan pembuktian cakupan; temuan HTTP 400 saat parameter kurang lengkap **bukan bukti bug backend**. Lakukan satu rekonsiliasi akhir bukti teknis CP8 dan SRS dengan dokumen `docs/d26_m1_*` sebelum memutuskan penutupan implementasi. Periksa `USERS.md` dan perubahan Git sebelum distribusi. **Tidak ada izin otomatis commit/push/deploy, perubahan database, atau pengubahan data Dante.** Lihat [Bagian T](#t-d26-m1--pembaruan-cp8-per-10-desember-2026).

**Prioritas setelah closure CP1, 9 Desember 2026 (historis):** D26-M1-CP1 CLOSED — CONTRACT FROZEN. Handover siap untuk chat terpisah; CP2 memerlukan instruksi baru. HEAD baseline `934a96d2c62689f0b552ac42fec3281cb0dd092d`; V04 enam SELECT metadata/agregat PASS. Before-apply gate tetap mencakup baseline segar, review body/GRANT, fingerprint data protected dan otorisasi migrasi. F-07/Planning 8 November tetap PENDING. Risiko kredensial histori wajib ditangani sebelum distribusi; aturan ignore lokal sudah dipulihkan.

**Prioritas AKTIF setelah implementasi M2 27 November:** **Planning 8 — full testing manual/akhir** sesuai matriks pada Bagian Q; catatan prioritas 15–24 November di bawah dipertahankan sebagai sejarah keputusan dan bukan daftar pekerjaan implementasi yang harus diulang.


**Status dan prioritas (15 November 2026):** M1 November 2026 selesai untuk lingkup yang diterima pengguna, dengan pengecualian pengujian tercatat (56 PASS + 4 ACCEPTED EXCEPTION). Laporan: [M1 November 2026 — Penutupan Fondasi Akun](docs/m1_account_foundation.md). Salinan source bersih, dependensi cache baru, analyze/248 tes/build web/APK, serta paket serah terima telah diverifikasi. Profil kembali ke nama awal Dante, avatar Pria tanpa foto, lima slot dokumen kosong; telepon tidak diedit. Source belum di-commit/push: gunakan paket 15 November, bukan clone HEAD lama. Prioritas berikutnya adalah sinkronisasi source dengan otorisasi pengguna, lalu tugas M2 Jadwal Nyata/M3 Chatbot Jadwal sesuai roadmap. Jangan menganggap pengecualian sebagai tes lulus; jangan mulai implementasi milestone berikutnya tanpa tugas pengguna.

**M2 mulai 15 November 2026:** tugas registrasi semester, pembayaran simulasi, KRS, jadwal, notifikasi, dan kalender diotorisasi untuk implementasi lokal. SRS revisi 4 dibaca; instruksi pengguna menetapkan semester 1 Kurikulum 2026 dari `Ekivalensi 2026.pdf`: paket wajib dengan satu agama **19 SKS**, MKU112 pilihan tidak dipaksakan, ekivalensi Dante kosong. Ledger M1 cloud cocok; tidak ada perubahan cloud. Checkpoint dan batas pengujian: [M2](docs/m2_academic_workflow.md). M1 dan empat pengecualiannya tetap berlaku.

**Checkpoint 16 November:** MKU102 dipilih pengguna. Tarif semester 1–8 Rp17,5 juta/semester; semester 9+ Rp10 juta, tanpa biaya tambahan fiktif. Backend SQL dan Flutter terhubung dalam source, tes lokal/format/analyzer dan build APK lulus; detail hasil final serta batas Chrome/kalender/cloud ada di laporan M2. Prioritas berikutnya persetujuan migrasi M2 dan seed pada **akun Dante yang sama** di development, lalu uji end-to-end dan RLS multiakun nyata. M1 kini sudah ada dalam baseline HEAD `620df27`; catatan belum di-commit pada serah terima 15 November adalah sejarah, bukan status HEAD saat M2.

**Checkpoint 17 November:** pengguna mengizinkan target langsung Supabase cloud; preferensi permanen proyek di O.6. Tiga migrasi M2 dan seed sudah diterapkan; sepuluh migrasi cocok dengan source. Dante tetap satu akun, 7 mata kuliah/19 SKS, nol ekivalensi, satu invoice/alokasi simulasi Rp17,5 juta. SQL cloud 46 assertion rollback PASS; SQL M2 final 167 assertion PASS; analyzer, suite Flutter 257 PASS + suite akademik terbaru 8 PASS (tumpang tindih), build web/APK PASS. Pengguna login pada Chrome dan UI cloud menunjukkan data akademik, pembayaran, KRS, jadwal; status baca notifikasi tersimpan; ekspor .ics terverifikasi. Runner widget Chrome belum selesai loading dan tidak dihitung PASS. Belum ada staf permanen: identitas petugas diminta. Race transaksi baru dua koneksi serta runtime/impor/alarm kalender belum tuntas. Review otomatis menolak fixture cloud tambahan yang persisten; pengujian aman dilanjutkan dengan rollback. Detail batas di laporan M2; jangan menandai milestone selesai atau pengecualian M1 sebagai PASS.

**Checkpoint 18 November:** enam migrasi M2 aktif (13 total) dan `login-with-nim` v3 mendukung NIP enam digit; NIM/NIDN lama, rate limit dan sesi absolut tetap. Herman (0221028503) academic+validator; Yanto (112233) finance+reconcile, keduanya Auth buatan pengguna dan email dummy diblokir. Dante tetap satu mahasiswa/19 SKS, dua registrasi, satu invoice/alokasi asli. Uji ruang UAS General English lewat Herman berhasil, notifikasi tampil pada Dante, lalu ruang dipulihkan: revisi 3, dua audit/notifikasi, waktu tetap. Dua permintaan pembayaran HTTP bersamaan pada fixture yang diizinkan mengembalikan ID sama; satu transaksi tersimpan dan seluruh fixture dibersihkan. Delapan assertion isolasi dengan dua sesi nyata PASS. Bug pergantian sesi antar-tab ditemukan dan diperbaiki; 265 Flutter PASS termasuk cakupan NIP; 21 tes Auth PASS sebagai subset, SQL M2 183 assertion PASS, cloud smoke 53 assertion PASS. Analyzer/build web/APK final untuk NIP Yanto PASS; UI pembayaran petugas dan kalender/Android masih perlu dituntaskan. M1 AT-006/008/044/057 tetap pengecualian.

**Checkpoint 19 November:** uji UI cloud lintas Dante–Yanto–Herman lulus untuk bukti/verifikasi pembayaran, aktivasi, draf/pengajuan/pengesahan KRS 19 SKS, serta jadwal sebelum/sesudah sah. Fixture sementara telah dibersihkan dan data asli diperiksa. Seluruh 265 tes Flutter, analyzer, build web/APK final PASS; SQL 183 assertion dan smoke cloud 53 assertion PASS. Kalender eksternal/runtime Android masih diverifikasi; M2 belum diklaim 100% dan empat pengecualian M1 tetap berlaku.

**Checkpoint 22 November — serah terima validasi manual:** source aktual HEAD `7a32493` memuat implementasi M2; working tree bersih sebelum pembaruan dokumentasi ini. Fitur lingkup simulator M2-01–M2-23 sudah tersedia, dengan batas bukti pada matriks penerimaan. Tidak mengulang implementasi, analyzer, tes penuh, build, atau operasi cloud pada checkpoint ini. Bukti sebelumnya: 265 Flutter PASS, 183 assertion SQL M2, 53 assertion cloud rollback, analyzer/build web/APK PASS; UI tiga akun dan runtime Android dasar sudah diperiksa. Status **IMPLEMENTASI SIAP — MENUNGGU VALIDASI AKHIR**, bukan COMPLETED. Pengguna menjalankan checklist akhir di `docs/m2_academic_workflow.md`; pengecualian M1 tidak berubah.

### CRITICAL

- **Checkpoint final Planning 5A — 24 November:** audit selesai; keluaran baru `docs/m2_5a_mapping.md`, `docs/m2_5a/course_observations.csv` (597 observasi, bukan seed), `cloud_catalog_20261124.csv` (19 baris), `code_collisions.csv` (varian 53 kode lintas tahun), dan `source_manifest.json` (hash ZIP serta 51 entri). Semua 77 halaman PDF dan 45 screenshot diperiksa; ekstraksi sekali disimpan di cache `build/m2-5a/` yang mengandung dokumen pribadi referensi, bukan aset publik. Dataset dokumentasi tidak menyalin identitas, nilai atau transaksi mahasiswa referensi.
- **Temuan 5A:** katalog P2/2022 memuat 57 mata kuliah utama dan lima alternatif agama, 118 SKS wajib + 51 pilihan tersedia; syarat lulus tertulis 144. P1/P6 adalah dua laporan dengan 71 record target 2022 identik, bukan dua katalog berbeda. P3/2012 memuat 241 kode termasuk 174 berlabel semester 10 yang perlu karantina; P5/2019 86 kode termasuk 29 tanpa semester. P4/2017 tambahan memuat 62 kode. Sisi mata kuliah lama kosong dan EKIV bertanda kosong pada laporan: **nol rule sumber–tujuan yang dapat disahkan**. Screenshot 1210 hanya memperlihatkan empat dari 13 mata kuliah tanpa semester 2026; PDF 2026 yang disebut riwayat proyek tidak tersedia dalam ZIP ini. Jangan menyamakan dokumen ekivalensi pribadi dengan katalog lengkap atau riwayat Dante.
- **Cloud 5A, baca-saja:** identitas proyek `campus-app` / `taqmosufhapstehgeonz` dikonfirmasi. SELECT metadata/catalog/registrasi/KRS menunjukkan `m2_courses` memakai PK kode global, 19 baris seluruhnya 2026; FK offering dan target `m2_equivalences` masih mengacu kode tersebut. `m2_equivalences` kosong; RLS tabel relevan aktif. Dante tetap TI angkatan 2026, semester 1 active, KRS approved versi 1 (7 MK/19 SKS, agama MKU102), semester 2 inactive. Beda arti CSF101/CSF102 antara referensi 2022 dan Cloud 2026 membuktikan kode global tidak aman untuk penggabungan lintas tahun. Pemeriksaan ini metadata/data baca-saja, bukan pengujian keamanan baru; tidak memanggil RPC yang mungkin menghasilkan pengingat.
- **Prioritas setelah 5A:** tinjau rancangan katalog berversi dengan unique kurikulum/prodi/kode, provenance, kelompok pilihan/agama, staging/karantina dan impor idempotent; pisahkan aturan ekivalensi dari keputusan mahasiswa. Pertahankan tabel operasional/KRS lama melalui integrasi aditif yang ditinjau sebelum penerapan. Lengkapi bukti primer 2026 serta matriks aturan resmi sebelum menyetujui data tersebut. Rancangan 5C memisahkan katalog yang ditampilkan dari kurikulum mahasiswa, serta referensi aturan dari riwayat pribadi. **Belum ada implementasi 5B/5C, perubahan Cloud/source/seed, pengujian Flutter, commit atau push pada 5A.** Penerimaan M2 dan pengecualian M1 AT-006/008/044/057 tidak berubah.

- **Checkpoint final Planning 4B — 24 November:** tujuh berkas terdampak: `lib/features/academic/academic_schedule.dart`, `lib/features/academic/academic_page.dart`, `lib/features/academic/academic_calendar.dart`, `android/app/src/main/kotlin/com/example/campus_app/MainActivity.kt`, tes baru `test/m2_month_calendar_test.dart`, `test/m2_academic_test.dart`, dan dokumen ini. Tab Kalender sekarang grid bulanan, berbeda dari grid jam mingguan dan accordion harian 4A. Jumlah kegiatan berasal dari event snapshot termasuk pembatalan; detail tetap menampilkan status pembatalan/realisasi secara terpisah. Tanggal akademik hanya memetakan awal/akhir semester serta buka/tutup registrasi/KRS yang tersedia pada periode backend; tidak membuat pertemuan, agenda kampus tambahan, atau data ekivalensi. Navigasi mempertahankan pemilik state dan komponen bersama Planning 3/4A. Pada layar sempit kalender dapat digeser mendatar; Hari ini/navigasi bulan menempatkan kolom tanggal aktif dalam area terlihat.
- **Waktu/ekspor/pengingat 4B:** bulan, tanggal aktif, tahun kabisat, penanda hari ini dan status memakai snapshot waktu server dalam WIB. Event lintas tengah malam muncul pada kedua tanggal, dengan akhir interval eksklusif. Ekspor mempertahankan UID, revision/SEQUENCE, UTC ekuivalen WIB, CRLF, escaping/folding UTF-8 serta akhir all-day eksklusif. Deskripsi menambahkan nomor pertemuan, waktu dan penjelasan salinan; tidak menyalin catatan bebas, ruang/tautan privat, dosen, nominal, rekening atau transaksi. Android menerima deskripsi yang sama melalui method channel; tidak menambah izin READ/WRITE_CALENDAR atau POST_NOTIFICATIONS. ACTION_INSERT membuka formulir milik aplikasi kalender, bukan menulis provider secara langsung. Fallback memakai file `.ics` pada lembar berbagi; web mengunduh, desktop memilih lokasi simpan. File tidak berisi VALARM: pengguna memilih pengingat setelah menyimpan/impor sesuai FR-CAL-01; alarm mengikuti aplikasi dan izin perangkat. Pengingat in-app tetap memakai mekanisme/config backend yang sudah ada, tanpa push latar belakang baru.
- **Keamanan dan duplikasi 4B:** pemeriksaan sesi/kepemilikan/relevansi sebelum dan setelah konfirmasi dipertahankan; ekspor juga membandingkan waktu, judul dan deskripsi terbaru, serta menolak pembatalan/perubahan atau kegagalan akses selama dialog. Flag ekspor mencegah ketukan cepat membuat beberapa dialog/form bersamaan dan dilepas setelah batal/error/selesai. UID stabil tidak dijanjikan sebagai deduplikasi universal pada kalender penerima; ekspor ulang manual bisa membuat salinan tambahan. Peringatan revisi/pembatalan dan kewajiban selesai meminta pengguna memperbarui/menghapus salinan lama. Tidak ada sinkronisasi dua arah atau pembaruan/penghapusan otomatis kalender eksternal. Tidak ada perubahan repository bisnis, Cloud, migrasi, RLS, seed, data Dante, commit atau push.
- **Bukti 4B:** **18 tes unik PASS, 0 kegagalan tersisa**: 13 tes baru (sumber tanggal/interval, deskripsi aman, tiga layout 320/390 teks 200%/1100, tahun kabisat/pembatalan, tiga fallback, ketukan ganda, tiga pemeriksaan ulang setelah konfirmasi) dan lima regresi ekspor lama (format ICS, all-day, formulir Android/Batal, revisi jadwal, tagihan selesai). Run awal `build/m2-planning4b-tests.log` 9 PASS/3 timeout; upaya jam async di `build/m2-planning4b-fallback.log` masih timeout pada batas plugin berbagi host. Tes fallback akhirnya memock batas `shareFile` yang default produksinya tetap `SharePlus.instance.share`, memeriksa berkas/payload `.ics` yang sama tanpa mengklaim lembar berbagi native benar-benar terbuka. `build/m2-planning4b-final-tests.log` 11 PASS/1 gagal karena tes lama mengetuk tanggal sebelum layout scroll selesai; ditambah pump setelah ensureVisible. `build/m2-planning4b-layout-final.log` lima PASS (empat pengulangan layout/navigasi setelah perbaikan visibilitas tanggal aktif, satu regresi revisi); pengulangan tidak menambah hitungan unik. Analisis akhir **No issues found** (`build/m2-planning4b-final-analyze.log`); render `build/m2-ui-month/` diperiksa. Tidak menjalankan full suite/build/browser automation/cloud. Pengecualian M1 AT-006/008/044/057 tetap.
- **Manual wajib setelah 4B:** (1) Dante **20240801001**: cocokkan event/UTS/UAS/tanggal akademik/WIB dengan backend; KRS sah tetap 19 SKS, pertemuan lewat bukan bukti hadir/realisasi. Periksa navigasi bulan, pilihan tanggal kosong, Hari ini, rotasi, teks besar serta perpindahan Mingguan/Harian/Kalender. (2) Android dengan kalender: Tambah ke Kalender → Batal, lalu Lanjut; cocokkan judul/tanggal/durasi/deskripsi, pilih kalender dan pengingat, simpan serta amati alarm dengan izin kalender/OS yang sesuai. Membuka formulir belum membuktikan tersimpan. (3) Android tanpa handler/penolakan: periksa fallback berbagi `.ics`, batal berbagi dan impor pada aplikasi kompatibel; mock bukan bukti runtime plugin. (4) Web/PC: unduh/impor `.ics` ke Google Calendar atau kalender kompatibel, atur zona tampilan Asia/Jakarta, cocokkan jam dan all-day, pilih pengingat. Periksa perilaku impor ulang; UID stabil tidak menjamin aplikasi penerima mengganti salinan. (5) Untuk jadwal berubah/dibatalkan atau tagihan selesai, cocokkan peringatan SIAKAD dan perbarui/hapus salinan eksternal sendiri; gunakan fixture diotorisasi, jangan mengubah histori Dante. Kotlin baru diperiksa statis dan kontrak channel dimock; kompilasi native/build, perangkat nyata, impor, alarm, serta full testing belum dijalankan. **Berhenti setelah 4B; Planning 5 belum dimulai.**

- **Checkpoint Planning 4A — 23 November:** lima berkas terdampak: `lib/features/academic/academic_page.dart`, widget presentasi baru `lib/features/academic/academic_schedule.dart`, tes baru `test/m2_schedule_ui_test.dart`, penyesuaian navigasi satu tes lama di `test/m2_academic_test.dart`, dan dokumen ini. Referensi dibatasi screenshot SIAKAD 1364 (accordion harian) dan 1365 (grid jam) dari ZIP M2; branding/data referensi tidak diimpor. Header merah, SpaceMono, panel pixel dan kontrol mengikuti fondasi 3A. Pemilik state KRS, semua callback bisnis, repository, RPC, RLS dan data tetap. Helper nama hari yang juga dipakai KRS dipertahankan.
- **Perilaku jadwal 4A:** grid berawal pada pekan waktu server, dapat berpindah pekan/kembali ke pekan ini, memakai tujuh kolom hari, posisi/durasi berdasarkan waktu WIB, lane terpisah untuk jadwal bertumpuk, serta pemotongan interval lintas tengah malam pada kedua hari. Lebar kolom dapat digeser mendatar pada layar sempit; blok pendek membatasi jumlah baris utuh dan menyediakan detail saat diketuk. Harian mengelompokkan event kelas berdasarkan offering, bukan membuat 14 pertemuan fiktif; nomor, tanggal, jam, dosen, ruang, metode, rencana, realisasi dan alasan perubahan berasal dari snapshot. Filter tanggal mencakup pertemuan lintas tengah malam; ringkasan menghitung sesi yang benar-benar tersedia. UTS dan UAS memiliki filter serta empty state sendiri. Pilihan pekan/tanggal bertahan antar tiga tampilan dan direset saat periode berubah; tab Kalender lama tetap terpisah.
- **Waktu dan integritas 4A:** menggunakan `AcademicSnapshot.now` dan konversi WIB yang sudah ada; tidak membaca jam perangkat sebagai acuan status dan tidak menambah timer/RPC. Refresh/resume milik halaman akademik tetap. Status terjadwal/berlangsung/lewat dihitung dari interval terhadap snapshot server; realisasi hanya ditampilkan sebagai tercatat bila teks dan waktu pencatatan tersedia serta tidak di masa depan. Dibatalkan dipisahkan. Realisasi tidak diklaim sebagai presensi; data demo tetap diberi label halaman yang sudah ada. KRS Dante 19 SKS, histori dan transaksi tidak disentuh. Tombol ekspor memakai callback/pemeriksaan ulang lama; tidak mengimplementasikan perubahan kalender perangkat atau `.ics` Planning 4B.
- **Bukti 4A:** **14 tes unik PASS, 0 kegagalan tersisa**: 13 tes baru mencakup pergantian pekan UTC/WIB, batas mulai/akhir, realisasi bertanggal, pembatalan, interval lintas tengah malam, benturan blok, pemisahan ujian, 14 sesi fixture, filter tanggal/server, navigasi tanpa RPC tambahan/write, empty state dan immutabilitas data (`build/m2-planning4a-ui.log`). Satu regresi lama menolak ekspor ketika revisi jadwal berubah (`build/m2-planning4a-calendar-regression.log`); tes membuka tab Kalender sebelum mensimulasikan revisi. Run awal gagal kompilasi karena helper nama hari terlepas saat pemisahan; dipulihkan sebelum 13 tes dijalankan. Tiga layout mingguan diulang setelah penyempurnaan isi blok pendek dan PASS (`build/m2-planning4a-grid-final.log`), bukan tambahan tes unik. Layout diuji pada lebar 320, 390 dengan teks 200%, dan 1100; render di `build/m2-ui-schedule/` diperiksa, tanpa overflow terdeteksi. Analisis akhir **No issues found** di `build/m2-planning4a-final-analyze.log`. Full suite/build/browser automation/SQL/cloud tidak dijalankan. M1 AT-006/008/044/057 tetap pengecualian.
- **Manual 4A / batas penerimaan:** (1) Dante **20240801001**: cocokkan kelas, dosen, ruang, nomor pertemuan, tanggal WIB dan UTS/UAS dengan jadwal backend; KRS sah tetap 19 SKS. (2) Periksa pekan sebelumnya/berikutnya/ini, geser ke akhir pekan, ketuk blok; bandingkan dengan filter harian, buka/tutup accordion dan pilihan tanggal kosong. (3) Periksa refresh/resume, pergantian periode, realisasi yang benar-benar tercatat serta jadwal dibatalkan; jangan menyimpulkan kehadiran dari tanggal lewat. (4) Periksa HP/tablet/desktop, rotasi, keyboard/fokus, teks 200%, scroll panjang dan nama mata kuliah panjang. Tes menggunakan fixture, bukan bukti runtime Supabase/perangkat nyata atau penerimaan seluruh M2. Tidak ada perubahan database, seed, migrasi, commit atau push. **Berhenti setelah 4A; kalender perangkat/ekspor 4B dan data ekivalensi Planning 5 belum dikerjakan.**

- **Checkpoint Planning 3B.3 — 23 November:** berkas terdampak `lib/features/academic/academic_page.dart`, `lib/features/academic/academic_notification.dart`, tes baru `test/m2_information_ui_test.dart`, dan dokumen ini. Penyajian notifikasi memakai kategori, judul, tanggal WIB, status baca dan badge Aktif/Selesai/Informasi. Badge mengikuti status entitas terkait dari snapshot, bukan status baca; pesan historis dibedakan dari status terkini. Metadata presentasi tambahan tidak mengubah kontrak backend, resolver identitas, otorisasi, RPC baca, perlindungan sesi atau draf KRS hasil Planning 1/2A. Detail lintas periode tetap memakai pemeriksaan akses yang ada.
- **Registrasi dan kurikulum 3B.3:** kartu semester/status/jalur dan tahapan pemilihan–pembayaran–aktivasi dipisahkan dari pilihan Reguler/Karyawan/Cuti serta riwayat cuti. Handler, payload, tenggat dan predikat izin lama tetap. Kurikulum memakai mata kuliah yang tersedia dalam snapshot, dikelompokkan menurut semester; ringkasan SKS katalog menyertakan pilihan/alternatif dan jelas dibedakan dari SKS yang diambil. Kode/nama/SKS/sifat serta kelompok agama tetap bersumber dari backend. Tidak menambah semester/mata kuliah, impor ekivalensi, multi-kurikulum atau perubahan KRS Dante 19 SKS. Navigasi bersama 3A dan pemilik state tetap; halaman lain tidak dirombak.
- **Bukti 3B.3:** **20 tes PASS, 0 gagal** (`build/m2-planning3b3-tests.log`): 11 tes presentasi/layout/kontrak registrasi baru dan 9 regresi notifikasi 2A, termasuk perlindungan draf lintas periode, akses detail serta kegagalan penandaan baca. Layout tiga halaman diuji pada lebar 320, 390 dengan teks 200%, dan 1100; tidak ada overflow terdeteksi. Render di `build/m2-ui-information/` diperiksa pada HP, desktop dan teks 200%. Fixture katalog empat mata kuliah/10 SKS hanya untuk tes komponen, bukan data Dante. Dua lint gaya `if` pada analisis awal diperbaiki dengan kurung blok tanpa perubahan perilaku; analisis akhir **No issues found** di `build/m2-planning3b3-final-analyze.log`. Tidak mengulang full suite/build/browser/SQL/cloud. Pengecualian M1 AT-006/008/044/057 tetap.
- **Manual 3B.3 dan batas verifikasi:** periksa ketiga halaman di HP/tablet/desktop, rotasi dan teks besar; kategori/status baca terpisah dari Aktif/Selesai, detail terkait dan lintas periode, refresh serta logout/login nyata untuk persistensi baca. Tes otomatis memakai repository fixture sehingga bukan bukti sesi Auth/cloud nyata. Periksa registrasi aktif Dante tetap terkunci dan data/KRS sah 19 SKS tetap; uji pilihan registrasi yang diizinkan hanya pada fixture terisolasi yang diotorisasi. Cocokkan daftar kurikulum, alternatif agama dan total katalog dengan snapshot; jangan menyamakan total katalog dengan SKS KRS. Full analyze/test/build dan UI perangkat/cloud masih manual. Implementasi siap tanpa kegagalan tes terarah yang diketahui; belum merupakan penerimaan akhir M2. **Berhenti setelah 3B.3; Planning 4/5 belum dimulai.**

- **Checkpoint Planning 3B.2 — 23 November:** perubahan hanya `lib/features/academic/academic_page.dart`, tes baru `test/m2_payment_krs_ui_test.dart`, dan dokumen ini. Referensi visual dibatasi screenshot pembayaran 1209 dan KRS 1195 dari ZIP; identitas, rekening, biaya kanal dan data akademik referensi tidak disalin ke aplikasi. Kartu pembayaran membedakan nominal pokok/terbayar/sisa, status invoice dan cicilan, serta transaksi QRIS/BCA pending/review/paid/rejected/expired/cancelled. Label simulasi ditampilkan dekat instruksi dan QR; ukuran QR mengikuti ruang tersedia. Skema 1×/3×/6×, nominal preview, tenggat, referensi demo dan keputusan verifikasi memakai kontrak backend yang sudah ada. Handler `preview_plan`, `plan`, `create_payment`, bukti/cancel/gagal, idempotency key, aturan kanal dan otorisasi tidak diubah.
- **Perlindungan KRS 3B.2:** ringkasan status/SKS/batas/jumlah dan tahapan aktivasi–pemilihan–pengajuan–pengesahan dipisahkan dari kartu mata kuliah/kelas/dosen/ruang/jadwal. Pesan draf/konflik memakai feedback bersama; judul/materi KRS sah tetap terbaca dengan warna eksplisit meski checkbox nonaktif. `_selected`, versi asal, penyimpanan sebelum pengajuan, konflik lintas sesi, guard keluar dan seluruh callback simpan/ajukan tetap. Revisi memakai prosedur/status yang tersedia; tidak menambahkan RPC atau tombol pembatalan/pembukaan KRS sah oleh mahasiswa. Pembuangan perubahan lokal tetap melalui konfirmasi lama. Pembayaran dan KRS memakai judul/entry fitur 3A dalam satu pemilik state, bukan membuat repository/rute ganda yang membuang draf.
- **Bukti 3B.2:** total **21 tes unik PASS, 0 kegagalan tersisa**: 10 regresi state KRS, 1 perlindungan draf ketika membuka notifikasi lintas periode, serta 10 tes UI/kontrak pembayaran-KRS baru. Run awal `build/m2-planning3b2-tests.log` 12 PASS/8 gagal akibat fixture mengakses konten daftar yang belum digulir/dibangun; helper navigasi tes diperbaiki. Sembilan tes UI baru PASS pada `build/m2-planning3b2-ui-retry.log`. Setelah perbaikan kontras teks baca-saja dan label QR, empat layout relevan serta satu tes baru invoice lunas/batal PASS (`build/m2-planning3b2-final-ui.log`); pengulangan tidak menambah hitungan unik. Cakupan UI 320, 390 dengan teks 200%, dan 1100; skema preview 1/3/6 dan konfirmasi, batal sebelum membuat transaksi QRIS/BCA, installment/channel/request_key tanpa nominal kiriman klien, status transaksi dan referensi panjang. Analisis bersih pada `build/m2-planning3b2-final-analyze.log`; render di `build/m2-ui-payments/` diperiksa. Fixture KRS menggunakan satu mata kuliah/3 SKS untuk pengujian komponen, bukan perubahan atau bukti data Dante. Tidak menjalankan full suite, build, browser automation atau SQL/cloud. M1 AT-006/008/044/057 tetap pengecualian.
- **Manual 3B.2 dan tahap berikutnya:** (1) Dante NIM **20240801001** tetap KRS sah 19 SKS, pilihan terkunci, tagihan/transaksi sah tetap; cocokkan nilai dan tenggat dengan backend. (2) Pada fixture terisolasi yang diotorisasi, tinjau skema 1×/3×/6×, Batal/Konfirmasi, QRIS/BCA, referensi bukti, status verifikasi, kedaluwarsa, tagihan lunas/batal serta limit kanal; jangan transfer uang nyata atau mereset tagihan Dante. (3) Pada draf KRS yang dapat diedit, ubah pilihan, refresh/pindah layanan, simpan/ajukan dan uji konflik dua sesi; pilihan terbaru/konfirmasi keluar tetap. (4) Periksa HP/tablet/desktop, teks 200%, keyboard dialog, scroll transaksi panjang dan keterbacaan QR/VA. Runtime cloud/perangkat, transaksi melalui petugas nyata, konflik dua sesi aktual dan full analyze/test/build belum diulang; dijalankan manual oleh pengguna. Tidak ada overflow pada ukuran fixture yang diuji. 3B.3 menyempurnakan detail Notifikasi/Registrasi/Kurikulum/navigasi; Planning 4 khusus tampilan Jadwal/Kalender; Planning 5 data Ekivalensi. **Berhenti setelah 3B.2 sampai instruksi berikutnya.**

- **Penutupan validasi 3B.1:** fixture Dashboard memuat `MaterialIcons` agar render tidak menampilkan kotak pengganti ikon. Tiga tes render Dashboard diulang dan PASS (`build/m2-planning3b1-render.log`); bukan tambahan tes unik, total tetap 13 PASS. Analisis tes terakhir bersih (`build/m2-planning3b1-final-analyze.log`). Render Dashboard HP setelah koreksi font serta Biodata tablet/teks 200% sudah diperiksa. Implementasi siap untuk validasi manual, tanpa klaim regresi penuh atau penerimaan akhir M2.

- **Checkpoint Planning 3B.1 — 23 November:** enam berkas implementasi/tes terdampak: `lib/features/dashboard/dashboard_page.dart`, `lib/features/dashboard/profile_panel.dart`, `lib/features/profile/profile_page.dart`, `lib/features/profile/biodata_form.dart`, `test/dashboard_widget_test.dart`, `test/profile_widget_test.dart`; ditambah dokumentasi ini. Dashboard memakai kartu ringkasan semester/pembayaran terpisah, pengingat dan navigasi dari snapshot yang sama, tanpa pembacaan tambahan. Widget/logika countdown 2B tetap. Biodata menampilkan Prodi/Fakultas bersama identitas, foto 64 pada layar ringkas/96 desktop, ringkasan akademik yang dapat dibuka dan menu bagian bersama 3A; handler perpindahan bagian tetap meminta konfirmasi perubahan belum disimpan. Form menggunakan `StatusMessage` untuk hasil simpan/error; validasi, repository, konflik versi dan otorisasi tidak berubah.
- **Bukti 3B.1:** `build/m2-planning3b1-retry.log` mencatat **13 PASS, 0 gagal**: tiga layout Dashboard M2 (390/820/1280), tiga layout Dashboard kosong (320/820/1280), teks 200% dan resize, tiga tes profil/editor (320/800/1440, termasuk konfirmasi draf, kegagalan simpan serta konflik profil), dan dua regresi integrasi countdown (batas pembacaan, resume, respons lama). Run awal `build/m2-planning3b1-tests.log` berhenti saat kompilasi karena argumen `runSpacing` duplikat; diperbaiki sebelum 13 tes tersebut lulus. Analisis enam berkas bersih (`build/m2-planning3b1-analyze.log`). Render fixture tersedia di `build/m2-ui-details/` dan `build/profile-verification/`; fixture tidak menulis data cloud. Tidak menjalankan full suite, build atau browser automation. Status M1 dan pengecualian AT-006/008/044/057 tetap.
- **Manual/batas 3B.1:** pada Dashboard periksa identitas, ringkasan semester, tagihan/countdown WIB, pengingat serta akses utama pada HP/tablet/desktop, rotasi dan teks 200%. Pada Biodata buka/tutup Informasi akademik, pilih seluruh bagian melalui menu HP/chip tablet/sidebar desktop, lalu uji Edit/Batal, validasi input, konfirmasi sebelum berpindah/keluar, hasil simpan dan pemulihan kegagalan koneksi menggunakan akun/fixture yang diotorisasi. Jangan mengubah data resmi Dante hanya untuk uji tampilan. Data kosong tetap ditampilkan sebagai belum tersedia, bukan nilai buatan. Runtime UI cloud/perangkat, keyboard fisik/perangkat serta regresi penuh masih perlu pengguna; lakukan analyze/full test/build pada checkpoint. Pada teks 200% dan nama panjang, tinggi kartu/gulir bertambah untuk mempertahankan aksesibilitas; kepadatan nyata dan posisi tombol dengan keyboard perlu ditinjau manual. Tidak ada overflow terdeteksi pada ukuran yang diuji. **Berhenti setelah 3B.1; halaman Pembayaran/KRS/Notifikasi/Jadwal/Kalender/Ekivalensi tidak dikerjakan dalam tahap ini. 3B.2 menunggu instruksi.**

- **Checkpoint Planning 3A — 23 November:** pemeriksaan referensi hanya screenshot ZIP M2, terutama 1353 (Biodata), 1354 (Chatbot), 1355 (Akademik), serta struktur informasi SIAKAD web pada lembar kontak. Tidak membaca PDF akademik atau mengadopsi data screenshot sebagai data mahasiswa. `AppTheme` menjadi sumber tipografi/header/kontrol: merah #BD2134, biru #174C8A, tinta #08142A, kertas #EEF9FB, putih, aksen hijau #22D866. Space Mono 12/11/14 untuk isi/keterangan/judul; PressStart2P yang sudah ada tetap untuk identitas pixel. Kontrol minimal 48, border input 2, panel pixel 3 dengan bayangan yang sudah ada, padding halaman 16 dan lebar fitur maksimal 1100. Tidak menambah dependency atau mengubah transisi.
- **Implementasi 3A:** `lib/core/app_theme.dart`; `lib/shared/pixel_widgets.dart` menambah `CampusPageBody` dan `CampusSectionNavigation`; `lib/features/profile/profile_page.dart` menghapus tema input lokal serta memakai panel/latar/ukuran bersama; `lib/features/academic/academic_page.dart` memakai judul fitur, menu responsif dan feedback error bersama; `lib/features/dashboard/dashboard_page.dart` menambah akses eksplisit ke layanan yang sebelumnya tersembunyi. Kunci tujuan Registrasi/Pembayaran/KRS/Jadwal Kuliah/Kurikulum/Ekivalensi/Notifikasi tetap, demikian pula handler state, periode, draft/version, simpan/ajukan, snapshot dan repository. Menu mengganti presentasi konten dalam state yang sama; pemisahan arsitektur rute independen belum dilakukan. Tidak ada perubahan RPC, RLS, migration, cloud, data Dante, atau pembayaran.
- **Bukti 3A:** `build/m2-planning3a-tests.log` mencatat **27 PASS, 0 gagal** dari seleksi tes layout/navigasi baru, profil/editor, Chatbot saat rotasi, alur Izin Online, regresi KRS, perlindungan draf saat membuka notifikasi, dan integrasi dashboard akademik. `test/m2_ui_foundation_test.dart` menguji tujuh tujuan pada lebar 320, 390 (teks 2×), dan 1100; perpindahan layanan tidak menambah pembacaan repository atau command, KRS sah fixture tetap baca-saja. `test/m2_academic_test.dart` menyesuaikan ekspektasi judul tujuan Notifikasi. Analisis tujuh berkas terkait bersih (`build/m2-planning3a-analyze.log`). Render fixture akademik HP/desktop di `build/m2-ui-foundation/` dan Biodata desktop di `build/profile-verification/` diperiksa visual; data fixture bukan perubahan Dante di cloud. Tidak melakukan full suite, build atau browser automation. M1 AT-006/008/044/057 tetap pengecualian.
- **Manual/lanjutan 3A:** jalankan analyze/full test/build pada checkpoint pengguna. Login Dante NIM **20240801001**, bandingkan Dashboard, Biodata/editor, Chatbot, Izin Online dan tujuh layanan; uji HP/tablet/desktop, rotasi, teks besar, keyboard, kembali dan menu aktif. Pada fixture KRS dapat diedit, pindah layanan lalu kembali: draf harus tetap; keluar/logout harus tetap meminta konfirmasi. Dante tetap KRS sah 19 SKS. Periksa detail notifikasi/status baca, countdown WIB/resume, pembayaran simulasi tanpa transaksi nyata, serta feedback loading/error/kosong. Runtime UI cloud/perangkat dan regresi penuh belum terbukti. **Planning 3B yang masih memerlukan penyempurnaan khusus:** kepadatan data dan hierarki Dashboard/Biodata pada HP, tata letak rincian tagihan/cicilan/QRIS serta formulir KRS dengan data panjang, detail/notifikasi dan navigasi per halaman bila diperlukan. Tampilan harian/mingguan/kalender tetap Planning 4; data ekivalensi tetap Planning 5. Jangan melanjutkan tahap tersebut tanpa instruksi.

- **Checkpoint Planning 2B — 23 November:** berkas baru `lib/features/dashboard/payment_countdown.dart` menghitung tampilan berdasarkan snapshot backend dan Stopwatch monotonic (bukan jam kalender perangkat), memilih tenggat terdekat tanpa tanggal statis, mengecualikan invoice batal/cicilan terbayar, dan membekukan jam fixture. `dashboard_page.dart` memasang widget pada panel akademik, mempertahankan polling satu menit yang sudah ada, melewati polling akademik saat background/permintaan masih berjalan, serta mengabaikan respons sebelum background ketika resume memuat snapshot baru. Ticker detik tidak mengakses repository atau memanggil command pembayaran. Setelah kembali aktif, waktu disinkronkan ulang; kegagalan pemuatan memakai pesan gagal/retry dashboard yang sudah ada. Angka countdown merupakan estimasi berjalan sejak snapshot diterima; latensi jaringan dapat menyebabkan selisih kecil, sedangkan keputusan tenggat/status tetap mutlak di backend.
- **Bukti Planning 2B:** `test/m2_payment_countdown_test.dart` mencakup tenggat awal tanpa invoice, cicilan terdekat, lunas, kosong/batal, tanggal belum tersedia, batas nol tanpa angka negatif, WIB, jam fixture, tidak memutasi snapshot, ticker/resume, jumlah baca repository, respons lambat sebelum background, serta layout 320 px dengan skala teks 2. Run awal `build/m2-planning2b-tests.log`: 8 PASS, 3 gagal akibat tipe map fixture, diperbaiki dengan fixture hasil JSON seperti payload server. `build/m2-planning2b-retry.log`: ketiga kasus tersebut dan dua tes baru PASS; total **13 tes unik PASS, 0 kegagalan tersisa**. Analisis terarah bersih (`build/m2-planning2b-analyze.log`, `build/m2-planning2b-test-analyze.log`). Tidak menjalankan full suite, build, browser automation atau operasi cloud. Pengujian ini tidak membuktikan seluruh regresi M1–M2; pengecualian M1 AT-006/008/044/057 tetap.
- **Manual Planning 2B:** login Dante NIM **20240801001** dan pastikan tagihan sah yang lunas menampilkan lunas, tanpa mereset data. Untuk countdown berjalan/cicilan/terlewat/tanpa tagihan, gunakan fixture terisolasi atau akun uji yang diotorisasi. Cocokkan tenggat WIB dengan backend, amati detik bergerak, pindah background lalu resume, serta ubah jam/zona perangkat: acuan tetap server. Periksa layar HP/web dan teks besar; putus koneksi saat refresh/resume lalu pulihkan untuk memastikan retry dan sinkronisasi. Periksa jaringan: tidak ada RPC setiap detik; baca berkala satu menit saat aktif, resume/manual refresh sesuai aksi, tanpa command pembayaran dari countdown. Full analyze/test/build dan runtime UI cloud/perangkat dilakukan pengguna. **Berhenti pada 2B; Planning 3 memerlukan instruksi berikutnya.**

- **Checkpoint Planning 2A — siap diuji manual, 23 November:** perubahan terbatas pada `lib/features/academic/academic_notification.dart` (resolver detail berdasarkan kontrak event_key yang sudah aktif), `lib/features/academic/academic_page.dart` (kategori, detail, konfirmasi baca dan penanganan kegagalan), `test/m2_notification_test.dart`, serta dokumen ini. Detail mengambil snapshot periode terkait dan memeriksa keberadaan notifikasi sebelum memakai RPC `read_notification`; kegagalan akses/penyimpanan tidak menghasilkan status baca optimistis atau dialog berisi cache pribadi. Detail tagihan/cicilan/transaksi, jadwal terbaru/batal, KRS, registrasi dan cuti berasal dari data terkait; referensi tidak tersedia ditangani eksplisit. Riwayat peristiwa tetap ditampilkan sebagai riwayat, dengan status tagihan terkini agar pembayaran lunas/dibatalkan tidak diperlakukan sebagai kewajiban aktif.
- **Bukti Planning 2A:** `build/m2-planning2a-tests.log` mencatat 16 PASS dan dua kegagalan awal (indikator loading masih aktif di belakang dialog sehingga pumpAndSettle timeout). Indikator dihentikan setelah pekerjaan jaringan selesai. `build/m2-planning2a-retry.log` mencatat kedua tes tersebut PASS serta satu tes tambahan PASS untuk mempertahankan draf KRS saat membuka notifikasi lintas periode. Total unik akhir **19 PASS, 0 kegagalan tersisa: 9 notifikasi + 10 regresi state KRS**. Cakupan mencakup pemetaan detail, status pembayaran terkini, periode silang, kegagalan penyimpanan baca, penolakan akses, dan persistensi baca saat refresh/pembuatan ulang halaman dengan repository fixture. Analisis ketiga berkas Dart bersih (`build/m2-planning2a-analyze.log`); format tidak mengubah berkas. Tidak menjalankan full suite, build, browser automation, SQL atau perubahan cloud.
- **Manual Planning 2A:** (1) Login Dante NIM **20240801001**, buka notifikasi tagihan, jadwal, KRS dan periode lampau; cocokkan detail/kategori/periode dengan data terkait. (2) Tandai dibaca atau buka detail, refresh, logout lalu login ulang: status baca dan jumlah belum dibaca harus tetap konsisten. Tes fixture pembuatan ulang halaman bukan bukti logout/login Auth nyata. (3) Buka riwayat jatuh tempo/gagal pada tagihan yang kini lunas/dibatalkan: status terkini tidak meminta pembayaran ulang. (4) Pada fixture KRS yang dapat diedit, ubah pilihan lalu buka/tutup detail notifikasi periode lain; pilihan lokal tetap. Jangan mengubah KRS sah Dante 19 SKS untuk pengujian. (5) Uji koneksi gagal/sesi kedaluwarsa saat membuka detail atau menandai dibaca: tampilkan kegagalan tanpa keberhasilan semu. UI cloud/perangkat dan full analyze/test/build dilakukan manual oleh pengguna; RLS dan kontrak RPC tidak diubah. M1 AT-006/008/044/057 tetap pengecualian. **Berhenti setelah 2A; 2B dan Planning 3 menunggu instruksi.**

- **Checkpoint Planning 1 — KRS siap diuji manual:** berubah hanya `lib/features/academic/academic_page.dart`, adapter `krs_unload_guard.dart`/`krs_unload_guard_web.dart`, `test/m2_krs_state_test.dart`, dan dokumen ini. Refresh bersih mengikuti server; refresh saat draf berubah mempertahankan pilihan/versi asal dan periode, termasuk pada transisi semester. Respons refresh lama diabaikan setelah penulisan. Konflik lintas sesi, perubahan antara simpan dan baca, respons simpan tidak pasti, serta penolakan pengajuan tidak memicu submit/retry otomatis atau menimpa draf diam-diam. Jika simpan berhasil tetapi pengajuan ditolak, pilihan tetap tersimpan sebagai draf. KRS sah tetap baca-saja; aturan SKS, waktu, sesi dan otorisasi tetap ditegakkan RPC cloud yang ada.
- **Bukti Planning 1:** delapan tes state KRS PASS pada `build/m2-planning1-krs-state.log`; dua skenario balapan tambahan PASS pada `build/m2-planning1-krs-race.log`; sepuluh regresi akademik PASS pada `build/m2-planning1-krs.log` (run awal ini juga mencatat kegagalan kompilasi fixture baru akibat `await` pada metode lifecycle void, kemudian diperbaiki dan delapan tes state lulus). Satu tes navigasi diulang dan PASS setelah pemasangan adapter browser, `build/m2-planning1-navigation.log`; bukan tambahan hitungan tes unik. Analisis hanya halaman/tes baru serta adapter bersih pada `build/m2-planning1-final-analyze.log` dan `build/m2-planning1-unload-analyze.log`. Tidak menjalankan full suite, build atau browser automation; tidak mengulang SQL karena kontrak/backend tidak diubah.
- **Manual Planning 1:** gunakan fixture KRS yang masih dapat diedit, bukan mereset KRS sah Dante. (1) Ubah pilihan lalu tunggu >30 detik, refresh dan resume; pilihan harus tetap. (2) Ubah pilihan lalu langsung Ajukan; server harus menyimpan pilihan terbaru sebelum status diajukan. (3) Dari dua sesi, ubah draf yang sama; sesi lama harus menampilkan konflik tanpa menimpa perubahan sesi lain, tombol simpan/ajukan terkunci sampai konflik diselesaikan. (4) Uji Batal/Buang perubahan saat kembali, logout dan pindah periode; kegagalan pemuatan tidak membuang draf. (5) Pada web, ubah pilihan lalu reload/tutup tab: periksa dialog browser, batalkan dan pastikan pilihan tetap; sesudah simpan dialog tidak diperlukan. (6) Putus koneksi saat simpan atau lewati tenggat saat mengajukan: jangan terjadi pengajuan/percobaan ulang otomatis; cek hasil server sebelum melanjutkan. (7) Dante tetap KRS sah 19 SKS tanpa tombol edit aktif. Setelah itu jalankan analyzer/full test/build pada checkpoint pengguna.
- **Batas perlindungan Planning 1:** draf belum disimpan tetap berada di memori halaman; tidak menyimpan data akademik ke localStorage. Konfirmasi browser menggunakan [beforeunload](https://developer.mozilla.org/en-US/docs/Web/API/Window/beforeunload_event); browser mengendalikan dialog dan penghentian paksa aplikasi/OS tidak menjamin peringatan. Sesi yang dicabut tetap harus keluar sesuai keamanan M1. Runtime dialog browser, Android back gesture dan konflik dua sesi cloud belum diuji pada perubahan ini. M1 AT-006/008/044/057 tidak berubah; jangan melanjutkan Planning 2 tanpa instruksi pengguna.

- **22 November — waktu server cloud AKTIF:** migrasi dan verifikasi selesai; hanya pengaturan clock dua registrasi Dante berubah. Helper seed diperbarui tanpa dijalankan. Berikutnya pengguna menjalankan analyzer/full test/build serta uji UI label Waktu server, KRS/lunas, pertemuan 9, tenggat dan kalender. Notifikasi tetap dievaluasi saat snapshot/command/refresh; push latar belakang dan autosync kalender tidak ditambahkan. Rincian bukti dan batas verifikasi di awal `docs/m2_academic_workflow.md`.

1. **Amankan kesinambungan source sebelum pindah akun/komputer.** Periksa `git status`, seluruh file untracked, perubahan penghapusan demo, konfigurasi publik vs rahasia, dan diff. Lakukan commit/push hanya pada tugas yang diotorisasi pengguna; jangan mengira master sudah memuat working tree ini. Bukti utama: root, `lib/core/config/`, `lib/features/profile/`, `supabase/`, `test/support/`.
2. **Sebelum memakai data produksi, hentikan asumsi bahwa semua modul sudah nyata.** Tetapkan lingkungan development dan ruang lingkup demo; jangan menjalankan simulasi izin sebagai pengiriman resmi. Periksa `main.dart`, `dashboard_repository.dart`, `leave_repository.dart` dan `resolve_student_login`.

### HIGH

1. Rekonsiliasi isi/versi migrasi lokal dengan ledger remote **sebelum DDL berikutnya**: `supabase/migrations/`, metadata Supabase, `supabase/config.toml`.
2. Pertahankan bukti penerimaan M1 dan empat pengecualiannya di `docs/m1_account_foundation.md`. Tambah pengujian relevan saat source/lingkup berubah; jangan mengulang tes lulus atau mengklaim runtime perangkat yang dikecualikan.
3. Selesaikan verifikasi M2 cloud: identitas petugas, UI keputusan, dua akun nyata, race transaksi baru, serta kalender/perangkat sesuai laporan M2. Periksa `dashboard_models.dart`, `dashboard_repository.dart`, `profile_answers.dart`.
4. Jika prioritas layanan adalah izin, selesaikan akun/peran staf dan backend izin sebelum notifikasi/PDF resmi: `supabase/functions/login-with-nim/index.ts`, `student_profile.dart`, seluruh `features/leave/`.
5. Tindak lanjuti keamanan sebelum rilis: leaked-password protection, pemulihan akun, akses dua pengguna, retensi/backup, dan arsitektur AI jaringan. Periksa migrasi, config platform dan `tool/local_ai/firewall.ps1`.

### MEDIUM

1. Salinan source bersih M1 sudah terverifikasi. Setelah commit/push diotorisasi, sinkronkan clone tim dengan paket tersebut; konfigurasi SDK/AI per host tetap mengikuti README dan panduan startup.
2. Sediakan katalog wilayah dan template dokumen resmi setelah sumber disetujui: `biodata_fields.dart`, `biodata_form.dart`, `profile_records.dart`.
3. Perbarui dokumentasi/komentar yang tertinggal dan label simulasi; pertahankan fakta bahwa profil nyata dan akademik kosong adalah dua kondisi berbeda.
4. Tambah CI serta tes integrasi yang relevan, matriks platform, error upload dan cleanup Storage. Periksa `.github/`, `test/`, `supabase/tests/`.
5. Evaluasi chatbot dengan pesan nyata yang dianonimkan, tingkatkan pola berdasarkan bukti, lalu integrasikan data berotorisasi. Jangan memberi akses SQL langsung pada model.
6. Uji visual terhadap referensi dan konsistensi navigasi; perubahan UX harus mempertahankan aksesibilitas dan fungsi yang sudah diuji.

### LOW

1. Perbaiki lint `allowed()` pada Edge tanpa mengubah scope secret/client atau semantik rate limit.
2. Audit tema alternatif, nama package/platform lama dan aturan `.gitignore` berulang; lakukan perubahan terpisah yang mudah ditinjau.
3. Lengkapi komentar yang membantu pemahaman alasan kode; jangan hanya menambah komentar yang mengulang sintaks.

Urutan langsung yang direkomendasikan: **handover source → rekonsiliasi migrasi → verifikasi profil/recovery → kontrak data/peran → implementasi modul berikutnya → integrasi AI data → hardening/release**.

## O. Project Handover — New Codex Account

**Handover mutakhir:** mulailah dari Ringkasan eksekutif dan **Bagian Q** (status 27 November), lalu baca modul yang dibutuhkan. Contoh/identitas/state lama pada bagian O adalah catatan historis dan tidak boleh menimpa implementasi Planning 6–7.


> Pada setiap chat Codex baru, patuhi `AGENTS.md` dan gunakan bagian relevan dari `project_progress.md` sebagai referensi. Periksa source aktual secara terarah sebelum implementasi. Jangan mengulang fitur selesai, mengubah arsitektur tanpa alasan teknis, atau menganggap rencana sebagai implementasi yang sudah terverifikasi.

### O.1 Ringkasan mandiri untuk penerus

Anda melanjutkan Flutter Campus App, SIAKAD FASILKOM Esa Unggul, pada branch kerja `marcell-works` saat audit. Tujuannya layanan mahasiswa dengan profil, akademik, izin, dan chatbot. Source saat audit lebih baru daripada HEAD yang sudah di-commit. Pengguna mengutamakan komentar Indonesia yang mudah dipahami, organisasi file menurut tanggung jawab, UI konsisten, dan komunikasi singkat tanpa mengurangi mutu implementasi.

Login/profil menggunakan **Supabase nyata**, bukan auth dummy. Sesi aplikasi absolut 30 menit dan token tidak dipersistenkan. Tabel/bucket profil memiliki RLS dan pembatasan kolom. Profil mempunyai tujuh bagian; data resmi read-only. Foto dikonversi sebelum disimpan, telepon 08 diterima melalui normalisasi, email kampus/kontak/Auth berbeda fungsi. Pertahankan validasi, deteksi konflik dan cleanup berkas.

Source dashboard M2 memakai `SupabaseAcademicRepository`; schema/RPC/seed sudah aktif di cloud dengan izin 17 November. Lanjutkan verifikasi M2 sesuai laporan; tidak perlu meminta ulang izin migrasi/seed yang sama. `EmptyDashboardRepository` tetap untuk tes/default eksplisit. Izin Online M1 masih workflow memori dengan penerima contoh; jangan mengaku sudah mengirim ke unit kampus. Chatbot lokal menggunakan `qwen2.5:1.5b`; aturan aplikasi menjawab pesan singkat dan profil, model membantu tutor/penulisan. Integrasi chatbot jadwal tetap M3. Auto-install/start merupakan hook host Windows, bukan perilaku semua shell atau perangkat.

Per 2 November, penamaan teknis sudah seragam menjadi `campus_app`; ID Apple `com.example.campusApp`. Emulator `Medium_Phone` berhasil menampilkan login/keyboard setelah konfigurasi cold boot. Enam tes startup/login lulus, analyze setelah revisi nama bersih, dan build Windows debug berhasil. Bukti ini tidak menggantikan uji login nyata/persistensi pada emulator maupun uji runtime Windows. Jangan mengulang diagnosis dengan asumsi bahwa runner masih hilang; periksa kondisi terbaru dan baca bagian J/K serta `docs/android_emulator.md`.

### O.2 Pemeriksaan awal sebelum mengubah kode

1. Baca Ringkasan eksekutif, prioritas aktif (N), dan keputusan kritis (O.6) terlebih dahulu. Buka bagian D/E/F/J/K/M serta dokumentasi tambahan hanya sesuai kebutuhan tugas. Jangan membaca seluruh `project_progress.md`, `README.md`, atau folder `docs/` secara otomatis.
2. Jalankan pemeriksaan baca `git status --short`, `git branch --show-current`, `git rev-parse HEAD`. Jangan menimpa perubahan pengguna, menghidupkan kembali file yang sengaja dihapus, atau berpindah branch otomatis.
3. `AGENTS.md` sudah tersedia pada root proyek sebagai aturan kerja permanen. Gunakan skill/plugin Caveman, Supabase, dan Resend hanya ketika relevan. Catatan ketersediaan plugin pada 3 November bersifat historis; periksa status aktual sebelum menggunakan koneksi eksternal.
4. Temukan file, class, fungsi, dan pemanggil yang relevan menggunakan pencarian terarah seperti `rg`. Buka `main.dart` atau seluruh lapisan aplikasi hanya jika perubahan memang melibatkan startup, navigasi global, atau integrasi antarmodul. Jangan mengganti arsitektur atau state management tanpa kebutuhan teknis.
5. Jika menyentuh database, pastikan proyek/lingkungan yang benar, tinjau schema/RLS, dan selesaikan selisih versi migrasi. Jangan menjalankan seed development pada akun/lingkungan lain tanpa kebutuhan jelas.
6. Gunakan akun uji yang dibuat pemilik. Jangan meminta password di chat, membaca token untuk dilaporkan, atau memasukkan service-role key ke Flutter.

### O.3 Persiapan lingkungan

- Host pengujian 2 November memakai Flutter 3.47.5/Dart 3.13.4. Constraint proyek tetap `^3.13.3`; periksa versi dan `flutter doctor` pada komputer tujuan. Hasil pada host ini tidak menjamin setiap kombinasi SDK/toolchain anggota tim sudah teruji.
- Buka root `campus_app` di VS Code atau `campus_app.code-workspace`, agar pengaturan terminal proyek berlaku. Membuka induk `Repositories` saja dapat menyebabkan konfigurasi nested tidak digunakan.
- Sediakan Chrome untuk web. Android memerlukan SDK/emulator atau perangkat; Windows desktop memerlukan toolchain C++ yang sesuai. Peringatan toolchain Windows tidak sama dengan error build Chrome.
- Deno dan ekstensi resmi Deno dibutuhkan untuk pemeriksaan/editor Edge Functions; `.vscode/settings.json` membatasi Deno ke `supabase/functions`. Deno bukan pengganti Flutter SDK.
- Supabase proyek sudah ada. Config client menggunakan URL/publishable key, bukan secret. Backend memerlukan migrasi, Edge dan akun/profil yang benar; jangan membuat proyek baru bila proyek yang sama masih menjadi target.
- Ollama otomatis saat ini berorientasi Windows amd64, membutuhkan internet untuk instalasi pertama, disk/RAM memadai, dan port 11435 yang bebas atau milik runtime proyek. Model tidak ikut clone.
- Jangan memasang package/toolchain tanpa kebutuhan atau kewenangan yang sesuai pada tugas berikutnya. Perintah di bawah merupakan panduan, bukan tindakan yang telah dijalankan selama audit dokumentasi.

### O.4 Menjalankan aplikasi

Dari root proyek setelah source lengkap tersedia:

```powershell
flutter pub get
flutter run -d chrome --web-port 3000
```

Gunakan terminal **Campus App (AI otomatis)** untuk pemulihan/start model sebelum Flutter. OTP tidak membutuhkan port web tetap; allowlist redirect hanya untuk alur tautan Auth lama. Untuk target lain:

```powershell
flutter devices
flutter run
flutter run -d <device-id>
```

`<device-id>` harus diganti hasil `flutter devices`; `flutter run -d` tanpa nilai perangkat bukan perintah lengkap. Emulator tidak otomatis berarti model berjalan di emulator; ia menghubungi host.

Jika AVD mengalami layar hitam seperti kasus `Medium_Phone`, tutup semua emulator lalu terapkan pengaturan sekali pada host yang bermasalah:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\android\configure_emulator.ps1 -AvdName Medium_Phone
```

Ganti nama AVD sesuai Device Manager. Buka emulator kembali dan tunggu Android selesai boot, kemudian gunakan `flutter run -d <device-id>`. Skrip menyimpan cadangan sebelum mengubah pengaturan; petunjuk rollback ada di `docs/android_emulator.md`. Jangan menganggap merge otomatis mengubah konfigurasi AVD komputer teman. Setelah perubahan identitas native, hentikan run lama dan build ulang; hot reload tidak mengganti identitas Android.

Jika terminal tidak memuat hook, alternatif manual yang sudah tersedia:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\local_ai\start.ps1 -RequireModel -Repair
flutter run -d chrome --web-port 3000
```

`setup.ps1` tetap tersedia untuk bootstrap; `install_autostart.ps1` berkaitan dengan pemasangan pengait lingkungan dan harus ditinjau sebelum mengubah profil shell. Pull Git saja tidak mengeksekusi salah satunya. Jangan menyarankan bahwa semua anggota tim cukup mengetik perintah yang sama tanpa memastikan hook/SDK/jaringan mereka.

Setelah selesai memakai server lokal, skrip penghentian tersedia:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\local_ai\stop.ps1
```

HP nyata perlu berada pada jaringan yang dapat menjangkau host, host tetap hidup, dan firewall sesuai. Endpoint manual dapat diatur pada koneksi chatbot bila deteksi tidak sesuai. Alamat hasil build dapat kedaluwarsa ketika jaringan host berubah; jalankan startup/bundling ulang atau perbarui pilihan koneksi sesuai kebutuhan.

### O.5 Memeriksa kualitas dan penerimaan

1. Jalankan tes yang berhubungan dengan perubahan, lalu `flutter analyze` dan `flutter test` untuk penerimaan. Bukti terbaru 248 tes pada salinan bersih M1 tidak otomatis berlaku setelah source berikutnya berubah.
2. Gunakan `dart format --output=none --set-exit-if-changed lib test` untuk pemeriksaan tanpa penulisan; formatter penulisan hanya pada tugas perubahan kode yang diizinkan.
3. Periksa Edge dengan `deno check` dan konfigurasi Deno yang benar. Satu lint pemindahan deklarasi fungsi tidak sama dengan error runtime.
4. Uji SQL `supabase/tests/profile_access.sql` hanya pada development dengan pemahaman bahwa script membuat fixture dan rollback; jangan menjalankannya secara otomatis pada produksi.
5. Jalankan `tool/local_ai/smoke.dart`/`evaluate.dart` hanya saat perlu memverifikasi model nyata. Bedakan keberhasilan routing aplikasi dari ketepatan jawaban LLM.
6. Untuk profil, jalankan checklist manual. Penerimaan minimal: simpan data/foto/berkas, muat ulang, login ulang, batal edit, konflik dua jendela, gagal jaringan, akses akun lain ditolak, dan sesi habis benar.
7. Reset/login OTP, revocation, batas percobaan, cooldown/resend/replay sudah diuji 10–11 November; lihat laporan M1. TTL terisolasi dan runtime perangkat termasuk pengecualian pengguna, bukan hasil lulus. Callback Auth lama diuji terpisah bila tetap digunakan.
8. Saat mengubah startup/platform, gunakan enam tes terarah `flutter test test/app_startup_test.dart test/widget_test.dart` dan build target yang relevan. Periksa juga tampilan nyata; build Windows berhasil tidak membuktikan login atau callback desktop berjalan.
9. Bukti lama di `build/` dapat hilang saat pembersihan. Tiga log audit 1 November sudah tidak tersedia pada pembaruan ini. Catat tanggal, perintah, hasil dan batas verifikasi baru tanpa mengubah hasil historis menjadi klaim pengujian ulang.

### O.6 Keputusan yang tidak boleh hilang

- **MODE IMPLEMENTASI HEMAT TOKEN — instruksi pengguna 22 November 2026:** tetap GPT-6 Astra High. Prioritaskan implementasi M2 yang belum selesai; jangan mengulang fitur atau tes yang sudah lulus. Pengguna menjalankan `flutter analyze`, suite `flutter test`, dan build secara manual pada checkpoint; agen tidak menjalankan suite penuh/build otomatis per perubahan. Untuk perubahan autentikasi, pembayaran, RLS, transaksi atau migrasi, lakukan hanya validasi terarah yang diperlukan. Perbaiki error dari log/screenshot pengguna tanpa otomatis mengulang seluruh suite. Setelah kelompok fitur siap, laporkan file berubah, langkah manual dan batas verifikasi. Setelah seluruh implementasi siap, berhenti dan serahkan checklist akhir; jangan menyatakan COMPLETED sebelum penerimaan terpenuhi atau pengguna menerima pengecualian secara eksplisit.

- **Petugas M2, 18 November:** Herman, NIDN **0221028503**, Auth/profil lecturer, izin `academic` + `validator`; Yanto, NIP demo **112233**, Auth/profil bap, izin `finance` + `reconcile`. Keduanya tanpa baris mahasiswa, dengan `email_delivery_enabled=false` karena email dummy. Pengguna membuat Auth/password sendiri; tidak ada email uji dikirim. Email Yanto: yantokurniawan7@gmail.com. Seed idempoten ada di `supabase/seed_m2_staff.sql`. **Saat meminta login, selalu sertakan NIDN Herman atau NIP Yanto; pengguna tidak menghafalnya.**

- **Uji tambahan yang diizinkan dan selesai 18 November:** ruang UAS General English 9 Januari 2027 diubah sementara lewat UI Herman lalu dikembalikan ke `Ruang Ujian Demo`; revisi 3, dua audit/notifikasi tersimpan, waktu tetap. Fixture `m2-verify-20261117` pada Dante dipakai untuk dua permintaan pembayaran bersamaan: mulai 0,2/1,5 ms, selesai 113,2/109,6 ms, keduanya HTTP 200/ID sama; hanya satu transaksi dibuat. Seluruh fixture dibersihkan, data awal diverifikasi. Ini membuktikan permintaan penciptaan serentak/idempotensi, bukan race verifikasi alokasi oleh dua petugas.

- **Uji UI penuh 19 November:** login Dante, Yanto 112233, dan Herman 0221028503 pada konteks browser terpisah berhasil. Dante mengirim bukti simulator, Yanto memverifikasi Rp17,5 juta; cloud mencatat `paid`, tepat satu alokasi dan verified_by Yanto, UI Dante otomatis menjadi lunas/aktif. Pada fixture yang sama, tujuh penawaran sementara dari mata kuliah Kurikulum 2026 dipilih (19 SKS/MKU102), draf disimpan, diajukan dan disahkan Herman. Sebelum sah jadwal kosong; setelah sah jadwal muncul. Semua data fixture `m2-verify-20261117` (termasuk penawaran/slot/acara, KRS, pembayaran, notifikasi/audit fixture) sudah dibersihkan. Pemeriksaan akhir: 3 Auth, 1 mahasiswa, 2 registrasi, 1 invoice/alokasi asli, 7 KRS, 0 ekivalensi; dua audit perubahan ruang yang diizinkan tetap ada. Uji Android 19 November pada emulator Medium_Phone: APK terpasang tanpa reset, login Dante/dashboard/KRS 19 SKS/jadwal UTS-UAS serta dialog ekspor kalender tampil. Log AndroidRuntime:E/flutter:E kosong pada pemeriksaan itu. Emulator tidak memiliki penerima ACTION_INSERT kalender. Pengujian berhenti sebelum tombol Lanjut, sehingga fallback berbagi .ics, impor dan alarm belum terbukti.

- **Perbaikan sesi browser:** SDK menyiarkan sesi antar-tab walau persistSession=false. UI lama bisa membawa profil Herman tetapi token Dante; server menolak akses staf 403. SupabaseAuthService kini mengikat profil ke user/session/generation, membuang state lama saat sesi berganti, mempertahankan refresh token sesi sama, dan tidak mencabut sesi tab lain. Tiga tes regresi menambah suite penuh menjadi 264 PASS. Gunakan konteks browser terisolasi untuk pengujian akun paralel. Login NIP Yanto melalui UI sudah berhasil; analyzer/build web/APK NIP final PASS dan suite penuh 265 PASS. Uji verifikasi pembayaran dan KRS UI lintas tiga akun lulus 19 November; fixture sudah dibersihkan.

- **Preferensi dan otorisasi pengguna, 17 November 2026:** pekerjaan backend SIAKAD FASILKOM menggunakan Supabase cloud `campus-app` (`taqmosufhapstehgeonz`) sebagai target langsung. Pengguna mengizinkan penerapan migrasi, seed, dan perubahan data M2 yang diperlukan; jangan berhenti pada implementasi lokal atau meminta ulang izin untuk lingkup yang sama. Source/migrasi dan tes tetap disimpan di repository untuk reproduksibilitas. Pertahankan data M1, akun Dante, RLS, dan pembayaran simulasi; tidak ada izin commit/push atau pembayaran nyata. Catatan ini menjadi memori proyek untuk chat berikutnya.

- M2 Dante menggunakan Kurikulum 2026 semester 1, tujuh mata kuliah **19 SKS**, agama **MKU102** pilihan pengguna, ekivalensi kosong. Tarif konfigurasi pengguna 16 November: Rp140 juta dibagi rata semester 1–8 (Rp17,5 juta/semester), semester 9+ Rp10 juta. Belum ada rincian tarif resmi; jangan menambah biaya/SKS fiktif. Migrasi/seed M2 sudah aktif di Supabase cloud sejak 17 November. **Instruksi 22 November:** waktu operasional harus mengikuti server Asia/Jakarta, jam simulasi hanya fixture terisolasi. Pengguna kemudian mengizinkan sinkronisasi migrasi/konfigurasi M2 yang aman ke Cloud Development; migrasi waktu `20261122081130` sudah aktif dan diverifikasi. Tidak perlu meminta ulang izin untuk sinkronisasi yang telah selesai. Izin tidak mencakup reset, migration repair, perubahan destruktif atau seed otomatis Dante; hentikan jika riwayat tidak cocok atau ada risiko data baru. Jangan mengubah riwayat Dante atau menjadikan pembayaran nyata.

- Penamaan periode milestone: pekerjaan sebelum M1 masuk **Milestones Oktober 2026**; Penutupan Fondasi Akun adalah **M1 November 2026**. Pertahankan tanggal historis aktual dan jangan menggabungkan kedua periode.
- M1 November 2026 berstatus ACCEPTED WITH TEST EXCEPTIONS sejak serah terima 15 November: 56 PASS dan 4 pengecualian AT-006/008/044/057. Jangan mengubah pengecualian waktu/perangkat menjadi PASS tanpa bukti baru. Snapshot paket 15 November memuat patch lokal yang belum di-commit/push; salinan bersih diuji dengan dependency cache baru, tetapi SDK/JDK host sudah tersedia.

- Pertahankan Supabase/PostgreSQL sebagai backend aktual sampai ada keputusan perubahan yang eksplisit; MySQL Workbench bukan komponen aktif.
- Pertahankan sesi absolut, RLS pemilik+sesi, privilege kolom, private Storage, dan pemisahan identitas resmi dari preferensi.
- M1 memakai versi mentah asal editor dan RPC transaksi profil/Biodata; jangan fallback ke penulisan lama atau menghapus unggahan ketika hasil metadata tidak pasti. RPC dan koreksi PT409 sudah aktif di development. Foto/dokumen harus melalui `private-file` (Auth.getUser + metadata RLS + cek sesi sesudah fetch); jangan fallback ke URL Storage/signed URL. Cloud lain perlu seluruh migrasi dan fungsi sebelum klien ini dipakai.
- Jangan mengembalikan login dummy atau menanam contoh nilai/jadwal untuk menyamarkan data kosong. Fixture tes boleh tetap ada; penerima izin contoh harus dikenali sebagai simulasi.
- Jangan kirim seluruh profil/dokumen ke model; akses akademik berikutnya harus melalui API yang membatasi pemilik dan peran.
- Jangan menyatakan AI menyetujui surat atau mengirim layanan jika hanya menghasilkan draf/objek lokal.
- Pertahankan seluruh kebutuhan SIAKAD, komentar yang jelas, desain yang sudah disetujui, dan struktur file seimbang.
- Jangan memperbarui dependency, database, branch, atau konfigurasi host tanpa kaitan jelas dengan tugas yang diminta.
- Pertahankan nama teknis `campus_app`, ID Android/Linux `com.example.campus_app`, dan ID Apple `com.example.campusApp`. Skema callback `campusapp` bukan salah penamaan dan tidak perlu diganti hanya untuk menyeragamkan underscore.
- Perbaikan layar hitam yang terbukti memakai cold boot pada host AVD; renderer Flutter bawaan tetap digunakan. Jangan menghapus data emulator atau mematikan Impeller tanpa diagnosis baru.

### O.7 Pekerjaan pertama yang direkomendasikan

Mulai dari peninjauan working tree dan penyelarasan sumber untuk tim, lalu cocokkan migrasi remote/lokal. Setelah itu selesaikan verifikasi profil terbaru menggunakan checklist yang sudah ada. Jangan membangun ulang formulir/profil dari nol. Tentukan bersama pemilik apakah modul berikutnya adalah jadwal akademik atau backend izin; keduanya membutuhkan sumber data dan otorisasi yang belum lengkap.

Dokumen ini harus diperbarui ketika ada implementasi atau bukti pengujian baru, dengan tanggal/commit yang sesuai. Tandai rencana sebagai rencana sampai source, backend, dan verifikasi benar-benar mendukung status selesai.

## P. Prosedur Manajemen Token — GPT-6 Astra High

**Ditetapkan:** 4 November 2026. Prosedur ini menjadi pedoman pengembangan dan serah terima lintas sesi maupun akun Codex. Efisiensi token tidak boleh mengurangi kelengkapan kebutuhan SIAKAD, keamanan, akurasi, kualitas implementasi, atau validasi penting.

### 1. Model dan Efisiensi

- Model utama yang ditetapkan pengguna adalah **GPT-6 Astra High**. Jangan mengganti model tanpa instruksi pengguna. Ketentuan ini merupakan preferensi pengguna; pencatatan di dokumen tidak mengubah konfigurasi model pada antarmuka Codex atau membuktikan model yang sedang aktif.
- Minimalkan token dari input, output, pembacaan file, dan pemanggilan tools dengan memilih informasi yang langsung mendukung tugas.
- Gunakan instruksi singkat. Hindari analisis dan penjelasan berulang yang tidak menambah bukti atau keputusan.
- Prioritaskan ketepatan dan kualitas hasil dibanding sekadar mengurangi token. Dokumentasi atau penjelasan detail yang diminta pengguna tetap harus lengkap.

### 2. Manajemen Konteks dan Sesi

- Pada chat baru, baca Ringkasan eksekutif, prioritas aktif (N), dan keputusan penting (O.6). Baca bagian lain secara selektif sesuai fitur. Jangan membaca ulang dokumentasi yang tidak berubah dan masih tersedia dalam konteks. Verifikasi kondisi penting terhadap repository terbaru.
- Baca bagian dokumentasi tambahan dan source code hanya jika berhubungan dengan tugas. Hindari membaca ulang file yang tidak berubah dan masih tersedia dalam konteks.
- Setelah satu fitur atau milestone selesai, perbarui bagian progres yang terdampak, termasuk hasil validasi dan pekerjaan yang belum selesai.
- Setelah milestone selesai, terverifikasi, dan progres terdokumentasi, pertimbangkan New Chat jika percakapan sudah panjang atau cakupan pekerjaan berubah. Jangan otomatis memulai chat baru setelah setiap perubahan kecil. Gunakan `/clear` hanya jika antarmuka mendukungnya.
- Untuk sesi panjang yang masih memerlukan konteks sebelumnya, gunakan `/compact` apabila tersedia. Ketersediaan perintah harus diperiksa pada antarmuka yang digunakan, bukan diasumsikan sama di semua akun.
- Jangan menghapus konteks ketika tugas masih berjalan atau pekerjaan belum diverifikasi. Catat status sementara bila sesi harus terputus.

### 3. Pembatasan Pembacaan File

- Cari nama file, fungsi, class, atau simbol sebelum membuka source code; utamakan `rg --files` dan `rg -n` untuk mempersempit lokasi.
- Baca bagian yang diperlukan terlebih dahulu. Lakukan pemeriksaan seluruh repository hanya jika cakupan tugas atau bukti masalah memerlukannya.
- Kecualikan cache, hasil build, dependensi, file model AI berukuran besar, dan log yang tidak relevan dari pencarian rutin. Buka artefak tersebut secara terarah hanya ketika dibutuhkan untuk diagnosis.
- Jangan membuka dokumentasi atau memanggil plugin/MCP yang tidak berkaitan dengan tugas. Pilih alat yang memberi bukti paling langsung.
- Jangan mengulang operasi yang sudah berhasil kecuali ada perubahan, hasil kedaluwarsa, kegagalan baru, atau kebutuhan verifikasi yang jelas.

### 4. Perubahan Source Code

- Terapkan perubahan sekecil mungkin melalui edit atau patch terarah. Jangan menulis ulang seluruh file jika perubahan lokal sudah mencukupi.
- Pertahankan arsitektur, fitur, desain yang telah disetujui, dan perilaku yang tidak berkaitan dengan permintaan.
- Jangan melakukan refactoring tambahan atau membuat file baru tanpa kebutuhan teknis. Pertahankan pembagian tanggung jawab file yang seimbang dan komentar yang mudah dipahami.
- Hemat token dengan membatasi cakupan perubahan, bukan dengan menghilangkan validasi, penanganan error, kontrol akses, atau kebutuhan pengguna.

### 5. Pengujian dan Validasi

- Untuk M2 sejak 22 November, pengguna menjalankan analyzer, suite Flutter penuh, dan build secara manual pada checkpoint. Agen tetap melakukan validasi terarah untuk perubahan kritis autentikasi, pembayaran, RLS, transaksi, dan migrasi; jangan menjalankan ulang pengujian tanpa perubahan relevan. Ikuti MODE IMPLEMENTASI HEMAT TOKEN di O.6.
- Jangan mengulang pengujian yang telah lulus tanpa perubahan baru, kegagalan, atau persoalan yang belum terjawab.
- Batasi keluaran log ke hasil dan bagian relevan, terutama error serta warning. Simpan rincian bila diperlukan sebagai bukti tanpa menyalin seluruh log ke percakapan.
- Jangan mengorbankan validasi penting demi penghematan token. Bedakan hasil pengujian aktual, bukti historis, dan skenario yang belum diuji.
- Untuk pembaruan dokumentasi saja, cukup periksa perubahan teks, struktur, tautan internal, dan whitespace; jangan menjalankan suite aplikasi tanpa alasan terkait perubahan.

### 6. Format Respons

- Gunakan gaya Caveman: jawaban singkat, jelas, langsung ke hasil, tanpa pengulangan informasi yang sudah diketahui. Tetap gunakan penjelasan lengkap ketika pengguna memintanya.
- Jangan menampilkan seluruh source code yang sudah tersimpan. Untuk perubahan kode, laporkan nama file, ringkasan perubahan, hasil pengujian, dan batas verifikasi yang material.
- Tampilkan code diff hanya jika diminta pengguna atau diperlukan untuk menjelaskan perubahan.
- Jangan mengklaim pekerjaan selesai, integrasi aktif, atau pengujian lulus tanpa bukti yang sesuai.

### 7. Verifikasi Teknologi dan Plugins

Verifikasi penggunaan berdasarkan source code, konfigurasi, dan dokumentasi proyek. Ketersediaan plugin pada akun Codex tidak membuktikan integrasi aplikasi. Gunakan dokumentasi resmi atau skill yang relevan untuk API yang belum pasti; jangan menebak sintaks.

Gunakan status berikut secara konsisten:

- **Aktif:** penggunaan atau integrasi memiliki bukti; jelaskan cakupan dan batas verifikasinya.
- **Direncanakan:** tercatat dalam roadmap, tetapi implementasi belum tersedia.
- **Tidak Digunakan:** hasil pemeriksaan menunjukkan teknologi tidak dipakai dalam cakupan yang dinilai.
- **Belum Terverifikasi:** bukti belum cukup; jangan menyimpulkan aktif maupun tidak digunakan.

| Teknologi/skill | Status | Bukti dan batas penggunaan |
| --- | --- | --- |
| Flutter/Dart | **Aktif** | `pubspec.yaml` menetapkan package `campus_app` dan Flutter SDK; `lib/main.dart` menjadi titik masuk aplikasi. |
| Supabase | **Aktif** | Dependency `supabase_flutter` pada `pubspec.yaml` dan penggunaan `SupabaseAuthService(Supabase.instance.client)` pada `lib/main.dart` mendukung integrasi Auth/profil yang dijelaskan di bagian F dan I. Status ini tidak berarti seluruh modul akademik sudah mempunyai data nyata. |
| Resend | **Aktif** | `supabase/functions/password-reset/index.ts` membaca `RESEND_API_KEY`; `services.ts` menggunakan endpoint `https://api.resend.com/emails`. Bukti pengiriman nyata terakhir bertanggal 3 November ada di bagian J; tidak dilakukan pengiriman ulang pada pembaruan dokumentasi ini. |
| Ollama lokal | **Aktif** | `lib/features/chatbot/ollama_service.dart` memuat model `qwen2.5:1.5b` dan endpoint `/api/chat`. Integrasi source tersedia; server/model tetap harus siap pada host. Status proses dan koneksi runtime tidak diperiksa ulang pada 4 November. |
| Caveman | **Aktif** | Skill tersedia dan dibaca dari `C:/Users/Marcell/.agents/skills/caveman/SKILL.md` pada sesi ini. Fungsinya mengatur gaya komunikasi Codex yang ringkas; bukan framework aplikasi atau dependency Flutter. |

**Batas pemeriksaan 4 November 2026:** pemeriksaan source/configuration dan dokumentasi secara baca-saja. Tidak ada pemeriksaan cloud langsung, instalasi, migrasi, atau pengujian fungsional baru. Status historis pengujian tetap memakai tanggal aslinya. Pada akun/sesi baru, periksa kembali ketersediaan skill Caveman, plugin Supabase, dan plugin/skill Resend beserta aksesnya; jangan menganggapnya ikut terpasang melalui clone Git. Jika tidak tersedia, beri tahu pengguna tanpa menyatakan integrasi aplikasi otomatis hilang.

### 8. Dokumentasi dan Serah Terima

- Perbarui bagian terkait dalam `project_progress.md` setelah perubahan fitur signifikan atau milestone selesai. Hindari penulisan ulang dokumen secara keseluruhan.
- Pertahankan informasi historis dan roadmap yang masih relevan. Tandai keputusan yang diganti dengan status terbaru agar sejarah tetap dapat ditelusuri.
- Catat fitur selesai, keputusan teknis, file/modul terkait, bukti validasi beserta tanggal, masalah tersisa, dan pekerjaan berikutnya.
- Bedakan perubahan lokal, commit/push, migrasi database, deploy Edge Function, dan konfigurasi layanan eksternal. Satu tahap tidak otomatis membuktikan tahap lainnya selesai.
- Pastikan akun Codex berikutnya dapat menemukan tujuan aktif, batas pekerjaan, status source/backend, dan langkah validasi tanpa membaca ulang seluruh percakapan. Jangan menyimpan password, API key, OTP, atau nilai secret dalam dokumen serah terima.
- Pembaruan 4 November ini hanya menambahkan prosedur dan catatan verifikasi teknologi. Tidak mengubah source aplikasi, memasang dependency, memigrasikan database, menjalankan pengujian menyeluruh, atau melakukan commit/push. Pekerjaan produk berikutnya tetap mengacu pada bagian N dan O.

## Q. Penutupan Implementasi M2 November 2026 — Planning 1–7

**Tanggal pencatatan:** 27 November 2026, Asia/Jakarta. **Bahan pemeriksaan:** paket source pengguna `campus_app_review_20261127_210103.zip`, terutama `project_progress.md` sebelumnya, `AGENTS.md`, `docs/m2_*`, source Flutter, migrasi SQL, fungsi Supabase, konfigurasi dependensi, dan tes; ditambah screenshot hasil terminal terakhir yang diberikan pengguna. **Pembaruan ini hanya dokumentasi** — tidak menjalankan aplikasi/tes baru, tidak membaca data privat Cloud secara langsung, tidak melakukan migrasi, commit, push, atau mengubah source/database.

### Q.1 Definisi status dan keputusan penutupan

- **M2 Planning 1–7 = 100% SELESAI PADA SISI IMPLEMENTASI YANG DIRENCANAKAN.** Fitur dan integrasi bersangkutan telah dikembangkan hingga checkpoint final; bukti pengujian terminal yang dilaporkan ditulis pada Q.5. Ini adalah status ruang lingkup pengembangan, **bukan angka cakupan kode 100%, jaminan bebas bug, sertifikasi keamanan, atau status rilis produksi**.
- **Planning 8 = PENDING.** Pengujian langsung aplikasi pada perangkat/browser, end-to-end lintas empat akun, responsivitas aktual, screenshot, regresi penuh, build final, dan penerimaan sistem harus dikerjakan secara terpisah. Hasil Planning 8 dapat memunculkan bug yang tetap perlu diperbaiki tanpa membatalkan pencapaian implementasi 1–7.
- **Status sumber:** source yang diberikan adalah *snapshot ZIP*; checkpoint Cloud/deployment berdasarkan dokumen `docs/m2_permission_backend.md`, `docs/m2_academic_workflow.md`, `docs/m2_chatbot_checkpoint.md`, dan laporan pengguna. Tindakan cloud tidak diuji ulang saat penyusunan dokumen ini.
- **Aturan pembacaan:** pernyataan pada Bagian A–P dengan tanggal lebih tua, misalnya "izin masih in-memory", "chatbot belum terhubung akademik", "79 diagnostic", "Yanto 112233", atau "Andika belum dapat login", merupakan kondisi historis sebelum implementasi akhir. Gunakan status Q dan dokumen checkpoint paling mutakhir. Jangan hapus kronologi tersebut.

### Q.2 Matriks penyelesaian Planning M2

| Planning | Status per 27 November | Implementasi/hasil yang tercakup | Bukti/lokasi utama |
|---|---|---|---|
| **1 — Stabilitas KRS** | **100% implementasi** | Draf KRS bertahan pada refresh/pergantian periode; konflik versi server ditangani; pengajuan/simpan mengikuti status backend dan jendela akademik. | `lib/features/academic/academic_repository.dart`, `academic_page.dart`, tes `m2_krs_state_test.dart`; riwayat pada Ringkasan lama. |
| **2A — Notifikasi** | **100% implementasi** | Notifikasi status akademik/pembayaran dengan baca/belum baca, detail sesuai entitas/periode, serta pembaruan dari backend. | `lib/features/academic/academic_notification.dart`, `m2_notification_test.dart`. |
| **2B — Countdown Pembayaran** | **100% implementasi** | Tenggat invoice/cicilan dengan `server_now` dan tampilan waktu WIB; hitung mundur UI tanpa menulis status ke Cloud. | `lib/features/dashboard/payment_countdown.dart`, `m2_payment_countdown_test.dart`. |
| **3A — Fondasi UI/UX** | **100% implementasi** | Tema, tipografi, panel, komponen pixel, transisi, penanganan layout responsif diseragamkan. | `lib/core/app_theme.dart`, `lib/shared/`, `test/m2_ui_foundation_test.dart`. |
| **3B.1 — Dashboard/Biodata** | **100% implementasi** | Ringkasan mahasiswa, identitas, profil, kartu semester dan akses layanan dengan gaya konsisten. | `lib/features/dashboard/`, `lib/features/profile/`. |
| **3B.2 — Pembayaran/KRS** | **100% implementasi** | Rincian skema 1×/3×/6×, simulasi QR/transfer BCA, riwayat/status pembayaran, KRS serta tahapan dan 19 SKS demo. | `lib/features/academic/academic_page.dart`, `m2_payment_krs_ui_test.dart`, `docs/m2_academic_workflow.md`. |
| **3B.3 — Registrasi/Notifikasi/Kurikulum** | **100% implementasi** | Registrasi dan tahapan sesuai backend; notifikasi dibedakan kategori; kurikulum per semester dan alternatif pilihan. | `lib/features/academic/`, `m2_information_ui_test.dart`. |
| **4A — Jadwal Harian/Mingguan** | **100% implementasi** | Grid dan rincian per kelas/pertemuan, filter tanggal, dosen, ruang, realisasi, serta pemisahan jadwal UTS/UAS. | `academic_schedule.dart`, `m2_schedule_ui_test.dart`. |
| **4B — Kalender Bulanan/Ekspor** | **100% implementasi** | Kalender bulanan, detail tanggal, navigasi bulan/tahun, WIB, ekspor `.ics`/dialog kalender dengan konfirmasi. Alarm perangkat/hasil impor eksternal tetap diuji pada Planning 8. | `academic_calendar.dart`, `m2_month_calendar_test.dart`, `docs/m2_academic_workflow.md`. |
| **5A — Audit Referensi** | **100% audit** | Pemetaan 6 PDF + 45 screenshot, sumber/halaman, observasi, benturan kode, cakupan/ketidakpastian dokumen. | `docs/m2_5a_mapping.md`, `docs/m2_5a/`. |
| **5B — Katalog Berversi Cloud** | **100% implementasi** | Katalog lintas tahun dengan provenance, pilihan agama, staging/bukti, pembatasan ekivalensi; desain additive tanpa merusak KRS operasional. | `supabase/migrations/20261124161345_m2_reference_catalog.sql`, `tool/m2_catalog_*`, dokumentasi 5A. |
| **5C — UI Referensi/Ekivalensi** | **100% implementasi** | Katalog per tahun/semester dan kategori belum ditetapkan; pembandingan ekivalensi dari bukti yang ada, tanpa membuat aturan otomatis. | `academic_reference_catalog.dart`, `academic_equivalence_compare.dart`, tes `m2_reference_*` dan `m2_equivalence_compare_ui_test.dart`. |
| **6 — Surat Izin Online Nyata** | **100% implementasi** | Pengajuan Supabase, persetujuan berurutan PA→pengampu, pemantauan BAP, alasan/audit/notifikasi, lampiran privat dan mode demo recovery. | `lib/features/leave/permission_*`, `supabase/migrations/20261126*`–`20261127*`, `supabase/functions/permission-file/`, `docs/m2_permission_backend.md`. |
| **7 — Smart Chatbot SIAKAD** | **100% implementasi** | Percakapan khusus data SIAKAD yang boleh diakses pengguna, pembacaan Supabase read-only, intent/pilihan interaktif, sesi/role guard, pesan data belum tersedia. | `campus_chat_repository.dart`, `campus_chat_answers.dart`, `chat_controller.dart`, `chat_widgets.dart`, `docs/m2_chatbot_checkpoint.md`. |
| **8 — Full Testing & Acceptance** | **BELUM DIMULAI** | Seluruh pengujian langsung aplikasi, lintas akun, build dan regresi menyeluruh serta bukti screenshot/keputusan penerimaan. | Checklist Q.7; tidak boleh diklaim PASS dari tes terminal yang terarah saja. |

### Q.3 Database, data demonstrasi, dan otorisasi

- **Backend utama:** Supabase Auth, PostgreSQL, Row Level Security (RLS), fungsi Remote Procedure Call (RPC), Edge Functions, dan Storage privat. Sesuai laporan checkpoint, target cloud development adalah proyek `campus-app`. ZIP menyimpan source migrasi, bukan dump/verifikasi live terbaru.
- **Akademik:** registrasi Reguler/Karyawan/Cuti, status periode dan jam server/WIB, tagihan serta pembayaran **simulasi**, KRS, jadwal dan ujian, notifikasi. QR pembayaran memakai payload simulasi — **bukan transaksi bank/QRIS riil**. Katalog contoh Dante tetap tujuh mata kuliah semester 1 dengan **19 SKS**; jangan memperlakukan skenario demo sebagai data resmi kampus.
- **Kurikulum/referensi:** migrasi `20261124161345_m2_reference_catalog.sql` memisahkan katalog berversi dari tabel operasional serta menyimpan bukti sumber, kelompok pilihan, dan aturan ekivalensi yang tervalidasi. Checkpoint Cloud 24 November melaporkan **309** mata kuliah referensi dari lima tahun (2012, 2017, 2019, 2022, 2026) dan **442** bukti sumber; *kelengkapan kurikulum 2026 tidak otomatis terbukti*. Sebanyak **19** mata kuliah 2026 pada katalog operasional lama tidak diubah menjadi 309 mata kuliah KRS. Ketidakjelasan semester/rule tetap eksplisit.
- **Ekivalensi:** pemetaan otomatis berdasarkan nama/kode **tidak diperbolehkan** tanpa referensi sah; jika belum ada aturan/riwayat untuk Dante, aplikasi menyatakan belum tersedia, bukan mengarang pengakuan SKS.
- **Izin:** `20261126132050_m2_class_permissions.sql` menambah relasi privat peran, pengajuan, keputusan/audit/notifikasi; `20261127002839_m2_permission_evidence.sql` menyediakan metadata RLS, bucket privat `permission-evidence`, dan gateway `permission-file`. Dokumen checkpoint melaporkan migrasi dan gateway aktif di Cloud, dengan pemeriksaan Auth/RLS, MIME/ukuran (PDF/JPEG/PNG, maksimal 512 KiB/berkas), nomor versi, serta pencegahan akses langsung. **Pengunggahan/unduhan aktual dari perangkat belum diuji di Planning 8.**
- **Alur izin yang dirancang dan diimplementasikan:** mahasiswa (Dante) menyimpan draf/mengirim → **Herman (PA)** memeriksa dan memutuskan → **Andika (dosen pengampu CSF101/DEMO-R)** memutuskan sesudah tahap PA sesuai aturan → **Yanto (BAP)** memantau sesuai hak baca, bukan menyetujui sebagai PA atau pengampu. Jika dosen tidak mempunyai penugasan kelas yang sah, pengajuan ke kelas tersebut tetap dibatasi. Konfirmasi UI end-to-end multi-akun masih pending.
- **Identitas demo:** akun dosen pengampu Andika menggunakan NIDN `0314119001`, Herman `0221028503`, dan Yanto login dengan alias `bap-demo-1` (bukan NIDN; alias numerik lama `112233` sudah tidak digunakan). Resolver Cloud dilaporkan aktif melalui migrasi `20261127061337_m2_bap_demo_login.sql` dan `20261127132940_m2_permission_login_resolver.sql`; UUID akun/hak peran tidak diperluas. **Bukti resolver SQL/Cloud tidak menggantikan tes login aktual setiap akun pada Planning 8.**
- **Recovery untuk akun dummy:** UI "Mode Demo" tidak mengirim email OTP asli dan tidak mengubah password Auth; pemulihan riil tetap memerlukan proses administrator yang berwenang. Keamanan email/password untuk akun nyata tidak boleh dilemahkan agar demo dapat login.

### Q.4 Smart Chatbot Planning 7: perilaku akhir yang diharapkan

- **Hanya SIAKAD:** jalur chatbot produksi membaca informasi kampus melalui `SupabaseCampusChatRepository` dan menyusun jawaban deterministik berbasis data yang tersedia dengan izin sesi aktif. Prompt umum/tutor/Ollama lama tetap tercatat sebagai legacy, **bukan sumber jawaban akademik pada jalur chatbot utama**. Source lama dapat tetap ada untuk kompatibilitas atau fitur terpisah.
- **Interaktif:** kata seperti "jadwal" menyediakan pilihan jadwal hari ini, mingguan, bulanan, dan UTS/UAS. Kategori relevan lain meliputi KRS, pembayaran/cicilan/riwayat, registrasi, profil, kurikulum/ekivalensi, izin dan informasi studi. Setiap pemilihan memicu pembacaan data terbaru, bukan replay jawaban personal lintas akun.
- **Batas data:** nilai KHS/IPK dan presensi resmi yang belum disediakan backend **harus dinyatakan belum tersedia**; realisasi pertemuan tidak disamakan dengan kehadiran individual. Tidak menebak informasi eksternal, kebijakan resmi yang tidak terdokumentasi, atau hasil akademik.
- **Keamanan:** jalur baca memakai RLS dan validasi sesi/role, tidak menggunakan service-role key di Flutter, dan tidak memanggil RPC `m2_snapshot` untuk chatbot karena dapat memicu rekonsiliasi/penulisan. Permintaan lama yang kembali setelah logout/pergantian sesi dibuang. Uji isolasi akun nyata tetap Planning 8.

### Q.5 Bukti tes yang tersedia dan batas klaim

| Sumber bukti bertanggal/kelompok | Hasil tercatat | Keterangan batas |
|---|---|---|
| **Screenshot terminal pengguna, 27 November (terbaru sesudah migrasi Material)** | `flutter analyze` → **No issues found** | Bersih secara analyzer pada snapshot lokal yang diuji; bukan bukti build/runtime. |
| **Screenshot terminal pengguna, 27 November** | `flutter test test/m2_ui_foundation_test.dart` → **3 PASS** | Setelah perbaikan finder untuk ListView lazy; ukuran/scale tertentu diuji sebagai widget test. |
| **Screenshot terminal pengguna, 27 November** | `flutter test test/material_pdf_compatibility_test.dart` → **1 PASS** | Tes kompatibilitas/raster PDF dengan kanal tiruan; belum menguji cetak, share, atau preview perangkat nyata. |
| **Screenshot terminal pengguna, 27 November — checkpoint sebelum migrasi akhir** | `siakad_chat_test.dart` → **18 PASS**, `tool/m2_login_resolver_sql_test.ts` → **18 assertion PASS** | SQL di memori, bukan login HTTP multi-akun nyata; tidak dijumlahkan dengan suite lain. |
| **Screenshot terminal pengguna, 27 November — checkpoint chatbot** | 15 + 46 = **61 tes chatbot PASS** pada dua kelompok terarah | Hasil historis sebelum perubahan kompatibilitas terakhir; ada cakupan yang tumpang tindih dengan pengujian baru. |
| **`docs/m2_permission_backend.md` dan konfirmasi pengguna** | **27 widget tests**, **87 SQL assertions**, **7 gateway tests** PASS pada checkpoint izin 6.3 | Fixture SQL/gateway, tidak membuktikan upload/download dan keseluruhan workflow akun nyata. |
| **`docs/m2_chatbot_checkpoint.md`** | **117 tes kompatibilitas PASS** sebelum perbaikan akhir Material | Bukti historis; jangan menganggap semua subset dijalankan ulang setelah perubahan file baru. |
| **`docs/m2_academic_workflow.md` (22 November)** | **265 Flutter tests PASS**, build web/APK dan SQL/cloud smoke sesuai tanggalnya | Baseline lebih lama, sebelum fitur 6–7 dan migrasi SDK; bukan full-suite/build final. |

**Disiplin laporan:** hasil di atas tidak dijumlahkan sebagai total tes unik dan tidak menyatakan cakupan 100%. Pengujian dari screenshot/riwayat pengguna tidak dijalankan ulang dalam penyusunan dokumen ini. Klaim "0 issues" mengacu pada analyzer di screenshot terakhir, bukan pada seluruh pengujian runtime.

### Q.6 Migrasi Flutter 3.50.1 dan kompatibilitas PDF

- Flutter SDK yang dilaporkan setelah upgrade adalah **3.50.1**; `pubspec.yaml` masih memakai nama aplikasi `campus_app` versi `1.0.0+1`, constraint Dart `^3.13.3`. Ini **tidak** berarti APK/Windows/iOS sudah di-build ulang di SDK baru.
- Migrator resmi mengganti **79 import** `package:flutter/material.dart` yang telah deprecated menjadi `package:material_ui/material_ui.dart`; `pubspec.yaml` menggunakan `material_ui: 1.11.1`. Perubahan yang semula menimbulkan 79 diagnostic telah ditangani.
- Dua pratinjau PDF sempat menggunakan `MaterialUiCompatibilityBridge` sementara. Checkpoint akhir `docs/m2_chatbot_checkpoint.md` menyatakan bridge dihapus dan paket `printing 5.15.1` dipasok sebagai salinan lokal di `third_party/printing` dengan migrasi Material, dicatat di `third_party/printing/LOCAL_CHANGES.md`. `pubspec.yaml` menggunakan path dependency lokal; ini **tanggung jawab pemeliharaan fork/vendor lokal**, bukan pembaruan resmi package upstream.
- Tes UI foundation pernah gagal karena finder mencari widget pada `ListView` lazy yang belum dibangun. Tes diperbaiki dengan scroll/finder yang mempertahankan assertion dan tanpa mengubah aturan KRS produksi. Bukti akhir 3 PASS dan 1 PASS PDF tercatat di Q.5.
- Jangan mengulangi migrasi/import massal, memasang bridge lagi, atau meng-upgrade semua dependensi tanpa alasan. **Planning 8 harus memeriksa rendering PDF, cetak/share, build Android/Web, dan kesesuaian visual**, karena unit/widget tests belum menggantikannya.

### Q.7 Planning 8 — checklist full testing dan penerimaan

Planning 8 **belum dimulai**. Laksanakan dengan bukti screenshot, log terminal, waktu/versi, akun/role, hasil yang diharapkan vs aktual, dan keputusan PASS/FAIL per kasus. Hindari mengirim password, OTP, token, foto dokumen privat, atau data pribadi ke screenshot laporan.

1. **Baseline dan build:** `flutter doctor -v`, `flutter pub get`, `flutter analyze`, `flutter test` (suite penuh), `flutter build apk` dan `flutter build web` (target desktop lain bila memang didukung). Catat SDK, warning, perangkat, build artifacts dan kegagalan. Gunakan perintah aktual sesuai environment.
2. **Login multi-akun:** Dante/mahasiswa, Herman/PA (`0221028503`), Andika/pengampu (`0314119001`), Yanto/BAP (`bap-demo-1`). Uji login valid/salah, logout, sesi 30 menit, ganti akun, refresh/restart, pemulihan demo vs akun nyata, akses role/route dan data silang. Tidak boleh ada penyimpanan password terang.
3. **Dashboard/profil/biodata:** tampil semua informasi tersimpan; foto/avatar, form edit dan guard sesi, notifikasi/status baca, orientasi/teks besar, error/loading/kosong, navigation back/refresh dan perubahan akun.
4. **Akademik inti:** registrasi Reguler/Karyawan/Cuti, simulasi invoice/cicilan 1×/3×/6×, QR simulasi/BCA, hitung mundur WIB, KRS 19 SKS Dante beserta konflik/refresh, jadwal harian/mingguan/UTS/UAS, ruang/pertemuan, kalender bulanan, `.ics` impor/berbagi pada aplikasi kalender nyata dan perilaku alarm yang bergantung pada aplikasi tujuan.
5. **Referensi:** filter katalog 2012/2017/2019/2022/2026, semester tak ditetapkan, sumber/bukti, grup agama, perbandingan ekivalensi, kasus data/rule kosong, perbedaan katalog referensi versus mata kuliah KRS aktif.
6. **Surat Izin Online Cloud (prioritas tinggi):** mahasiswa draf→lampiran→ajukan; PA memutuskan→pengampu memutuskan; BAP hanya memantau; alasan tolak/approve, notifikasi/perubahan status, otorisasi kelas, konflik dua sesi, retry/idempotensi, bukti tidak bisa diubah setelah submit. Uji file PDF/JPEG/PNG sah, format/ukuran tak sah, pembatalan, koneksi putus, download/preview, kebocoran akses langsung dan logout saat file diakses.
7. **Chatbot SIAKAD:** ketik "jadwal", klik pilihan hari/minggu/bulan/UTS/UAS; permintaan KRS, pembayaran, izin, katalog, profil, kehadiran/nilai belum tersedia, pertanyaan di luar SIAKAD, prompt injection dan pergantian sesi. Bandingkan isi jawaban dengan data Cloud yang diizinkan, pastikan tidak ada operasi tulis/akses mahasiswa lain.
8. **Keamanan dan stabilitas:** uji RLS positif/negatif dengan sesi nyata, anon, staf tanpa izin, token kadaluarsa/invalid, direct Storage, rate limit, session race/duplicate submit, ketahanan jaringan, observabilitas tanpa secret, dan validasi invariansi data demo setelah tes. Tidak mengklaim audit keamanan formal dari checklist ini.
9. **UI/UX serta bukti:** HP/tablet/desktop atau browser, lebar 320/390/820/1280 bila tersedia, portrait/landscape, skala teks, overflow, contrast, navigasi/animasi, waktu respons, screenshot setiap fitur; catat isu terklasifikasi dan status perbaikan sampai penerimaan.
10. **Penutupan:** buat matriks kasus, artefak screenshot/log tanpa data rahasia, temuan dan retest, ringkasan PASS/FAIL. Baru sesudah itu tetapkan apakah **M2 tervalidasi end-to-end** dan siap diserahkan sebagai demonstrasi; jika ada FAIL, perbaiki dan tes ulang sebelum penutupan Planning 8.

### Q.8 Tindak lanjut, keterbatasan, dan arahan sesi berikutnya

- **Prioritas kerja tunggal berikutnya: Planning 8.** Jangan ulang Planning 1–7 atau audit ZIP David; kontribusi chatbot David sudah dipakai selektif sebagai referensi tanpa merge (detail `docs/m2_chatbot_checkpoint.md`). Jika ditemukan regresi saat Planning 8, lakukan patch terbatas pada penyebabnya.
- **Yang belum dapat dinyatakan lengkap/nyata:** transaksi bank/QRIS sesungguhnya, nilai KHS/IPK resmi, kehadiran individual resmi, aturan ekivalensi tanpa sumber resmi, alarm kalender otomatis lintas perangkat, pengiriman email reset akun dummy, verifikasi PDF/perangkat pada SDK baru dan seluruh alur izin live. Penyesuaian ini adalah batas produk/bukti, bukan pekerjaan Planning 1–7 yang otomatis harus dikembangkan tanpa keputusan scope baru.
- **Keamanan pra-produksi:** dokumen `docs/m2_permission_backend.md` mencatat perlindungan kata sandi bocor (*leaked-password protection*) di Supabase belum aktif; perlu keputusan dan hardening terpisah sebelum data produksi. Objek privat sisa upload gagal belum memiliki garbage collection otomatis. Perlindungan RLS/gateway yang ada belum menggantikan audit eksternal atau uji penetrasi.
- **Rahasia:** file lokal `USERS.md` berisi data kredensial demo dan tercantum dalam `.gitignore`; **jangan masukkan ke Git, dokumen serah terima, screenshot, ZIP publik, atau log**. Dalam ZIP yang diperiksa file ini memang ada, sehingga paket yang dibagikan harus disanitasi terlebih dahulu. Jangan menyalin password ke `project_progress.md`.
- **Git dan Cloud:** penyusunan dokumen ini tidak commit/push dan tidak mengeksekusi SQL; lakukan verifikasi status Git serta ledger migrasi Cloud saat Planning 8 dengan hak akses yang sah. Nama/versi migrasi tersedia di source; aktivitas deployment terbaru hanya didukung catatan checkpoint yang sudah ada.
- **Handover efisien:** untuk sesi berikutnya cukup baca Ringkasan eksekutif → Q.1, Q.5, Q.7–Q.8 → `AGENTS.md`; buka `docs/m2_permission_backend.md`, `docs/m2_chatbot_checkpoint.md`, `docs/m2_academic_workflow.md` atau file source relevan jika kasus tes membutuhkannya. Tetapkan batas tes manual per checkpoint, tampilkan perintah terminal agar pengguna yang mengeksekusi, dan gunakan screenshot hasil sebagai bukti.

**STATUS CHECKPOINT HISTORIS 27 NOVEMBER 2026 (DIGANTIKAN OLEH BAGIAN R): M2 PLANNING 1–7 — 100% IMPLEMENTED sesuai cakupan; PLANNING 8 — PENDING FULL MANUAL/END-TO-END VALIDATION.**

---

## R. Checkpoint final koreksi SRS M2 — 28 November 2026

> **STATUS OPERASIONAL TERBARU / DASAR HANDOVER KE PLANNING 8.** Bagian R menambahkan hasil audit SRS setelah revisi F-02 dan pemeriksaan sanitasi F-03. **Jangan menggantikan status ini dengan checkpoint historis pada bagian sebelumnya.** Semua pernyataan CLOSED berlaku hanya untuk *scope implementasi, dokumentasi dan bukti yang diperiksa*; tidak berarti perangkat, build dan alur lintas akun sudah diterima. **Planning 8 belum dijalankan secara penuh.**

### R.1 Keputusan akhir dan referensi

- **Keputusan:** **GO untuk memulai Planning 8**. F-01–F-06 **CLOSED sesuai cakupan koreksi**; F-07 **PENDING / NOT TESTED** sebagai validasi akhir. **M2 keseluruhan belum berstatus ACCEPTED/100% end-to-end**.
- **Acuan audit:** `Final_Comprehensive_SRS_Audit_M2_20261128(1).md`, tanggal **28 November 2026**, terhadap paket source `campus_app_review_F02_R01_SCROLL_FIX_SANITIZED_20261128(2).zip`, SRS Revisi 4 dan konsolidasi Revisi 5. Laporan audit dibuat read-only; tidak mengubah source, Cloud, akun, Git atau dokumen progres.
- **Batas kesimpulan audit awal:** F-03 pada laporan tertulis masih PARTIAL karena `.git` tidak ada dalam ZIP. **Bukti tambahan setelah laporan:** pengguna menjalankan `git ls-files -- ...` dan `git log --all --format=%h -- ...` untuk pola berkas sensitif yang diminta; keduanya dilaporkan **tanpa hasil** dan Sol 6.1 menyetujui **F-03 CLOSED sesuai cakupan audit**. Ini merupakan bukti pemeriksaan lokal yang dilaporkan pengguna, **bukan** audit independen atas seluruh remote/fork atau seluruh nama file arbitrer.
- **Periode dan batas sistem:** simulasi akademik, memakai database Supabase sungguhan untuk data demo; **tidak** melakukan pembayaran bank/QRIS nyata, mengklaim nilai/presensi resmi, atau membuat ekivalensi tanpa sumber. Akun demo tetap dibutuhkan untuk pengujian, namun kredensial **tidak** boleh dibagikan.

### R.2 Matriks koreksi F-01 sampai F-07

| Temuan | Status akhir 28 November | Implementasi / dasar keputusan | Batas yang masih diuji pada Planning 8 |
|---|---|---|---|
| **F-01 — keamanan event / jadwal** | **CLOSED** | Akses `SELECT` langsung tabel/kolom `m2_events` untuk anon/authenticated ditutup; RPC jadwal baca-saja memvalidasi sesi, kepemilikan KRS, publikasi dan penyamaran realisasi masa depan. Audit Cloud mendukung RLS/GRANT/fungsi. | Login HTTP negatif, pergantian sesi, publikasi/realisasi dan pengujian multi-akun nyata. |
| **F-02 — aturan registrasi/pembayaran dan detail notifikasi** | **CLOSED** | Koreksi aturan jendela dan tenggat sudah di Cloud; Flutter mengenali `f02-window-review` dan `f02-legacy-review` dengan status terbaru, guard ID/periode/penerima, tindakan sesuai kebijakan, serta tes scroll/finder yang mempertahankan assertion. | Kedua notifikasi pada **web dan Android** asli, refresh, sesi, status baca dan perubahan server live. |
| **F-03 — sanitasi distribusi** | **CLOSED dalam cakupan bukti** | ZIP audit mengeluarkan `USERS.md` dan konfigurasi/cache lokal sensitif; pemeriksaan pola secret PASS; `.gitignore` mengecualikan file sensitif. Dua perintah pemeriksaan tracking dan riwayat path sensitif **dilaporkan kosong**, diterima Sol 6.1 sebagai dasar penutupan. | Tetap verifikasi `git status`, staged diff dan paket sebelum **setiap** commit/push/distribusi; jika ditemukan secret yang pernah publik, nilai risiko dan rotasi secret tersebut. |
| **F-04 — pengampu demo** | **CLOSED** | Enam akun dosen tambahan dibuat dan ditautkan ke kelas; bersama Andika menjadi **7 mapping aktif / 7 dosen pengampu** untuk kelas Dante, tanpa memperluas hak staf global. | Login tujuh dosen, keputusan pada kelas yang tepat, larangan lintas kelas dan hak BAP hanya memantau. |
| **F-05 — konteks profil chatbot** | **CLOSED** | Chatbot SIAKAD mengambil konteks mahasiswa sendiri melalui RPC Supabase *read-only* dengan validasi sesi/kepemilikan; tidak mengarang PA/registrasi dari format NIM dan tidak menggunakan RPC mutasi sebagai sumber bacaan. | Jawaban live saat pindah akun/periode, data kosong, koneksi gagal, perubahan sesi dan penolakan informasi rahasia. |
| **F-06 — konsolidasi dokumentasi** | **CLOSED** | README/panduan operasional SRS Rev. 5 diperbarui; alur izin Cloud dan batas 512 KiB dipisahkan dari fitur lokal historis; dokumentasi lama diarsipkan. | Pemeriksaan operasional saat demo dan penyesuaian dokumentasi **jika** Planning 8 menemukan perbedaan nyata. |
| **F-07 — pengujian penerimaan akhir** | **PENDING / DEFERRED ke Planning 8** | Belum ada bukti final menyeluruh untuk regresi penuh, build, UI browser/perangkat, izin dan penyimpanan privat, autentikasi multi-akun, kalender/PDF, serta skenario negatif keamanan. | **Satu-satunya tahap utama yang tersisa.** |

**Catatan F-03:** kategori aplikasi sebagai proyek simulasi **bukan pengecualian untuk keamanan kredensial**. File `USERS.md` boleh disimpan lokal dan diabaikan Git, tetapi tidak untuk dikirim dalam ZIP audit/publikasi atau commit. Hasil kosong dua perintah berbasis pola path tidak mengesampingkan pemeriksaan isi file lain atau remote yang tidak tersedia.

### R.3 Bukti verifikasi terbaru dan kondisi Cloud

| Bukti / objek | Hasil yang tercatat | Batas keabsahan |
|---|---|---|
| `flutter analyze` — 28 November | **No issues found** | Source lokal yang dijalankan pengguna; bukan build/perangkat. |
| `flutter test test/m2_notification_test.dart` | **14/14 PASS** | Resolver dan widget termasuk scroll pada 390×900 dan 1200×1000; bukan tes Chrome dan Android asli. |
| `flutter test test/m2_academic_test.dart` | **11/11 PASS** | Tes akademik terkait dan fixture; bukan seluruh alur dari login sungguhan. |
| `flutter test test/m2_payment_countdown_test.dart test/m2_krs_state_test.dart` | **23/23 PASS** | Countdown dan status KRS; tidak sama dengan tes pembayaran bank ataupun concurrency multi-koneksi. |
| **Total tes Flutter terarah terbaru** | **48 PASS, 0 gagal** | Tiga eksekusi terarah; **jangan** dijumlahkan dengan checkpoint historis sebagai total tes unik aplikasi. |
| Supabase Cloud `campus-app` | **23 migrasi** tercatat sesuai baseline audit; 18 body fungsi penting cocok dengan bukti audit sebelumnya. | Kecocokan metadata/source; audit ulang tidak menjalankan transaksi end-to-end. |
| Data mahasiswa demo | Dante **approved 7 mata kuliah / 19 SKS**, periode relevan tetap utuh. | Data aktual saat baca; jangan mereset agar tes terlihat berhasil. |
| Penugasan dan Auth | **7 mapping pengampu aktif**; **10 pengguna Auth** tercatat. | Tidak berarti semua akun telah login sukses di aplikasi. |
| Izin/lampiran | Bucket bukti privat; batas **524288 byte (512 KiB)** per file. | Uji unggah, akses/revokasi, PDF dan preview nyata belum PASS. |
| Pemeriksaan distribusi | ZIP audit PASS, aturan `.gitignore` PASS; dua command Git tracking/history **dilaporkan kosong** dan diterima untuk penutupan F-03 sesuai scope. | Bukan jaminan absolut semua representasi secret atau history remote sudah diperiksa. |

**Perubahan akhir F-02 yang relevan:** `lib/features/academic/academic_notification.dart`, `test/m2_notification_test.dart`, `docs/f02_r01_notification_detail_closeout.md`. Tidak perlu mengubah aturan SQL/tenggat atau migrasi Cloud kembali hanya untuk tes notifikasi. Perbaikan finder scrolling tidak memakai `skip`, tidak mematikan assertion, dan tidak mengubah bisnis KRS atau pembayaran.

**Perubahan status F-06:** catatan dan panduan F-06 (termasuk `docs/m2_rev5_operasional_aktif.md` dan arsip historis) merupakan dokumentasi terbaru. Jalur Ollama/chatbot lokal serta izin berbasis memori proses pada bagian audit awal dokumen ini adalah **riwayat**, bukan perilaku SIAKAD Cloud yang digunakan sekarang.

### R.4 Checklist penerimaan F-07 / Planning 8 — BELUM DILAKSANAKAN

Semua kasus di bawah **PENDING / NOT TESTED pada baseline final** kecuali subtes terarah yang secara eksplisit tercantum di R.3. Gunakan fixture yang terisolasi, otorisasi yang sah, dan **jangan mengubah data operasional Dante, KRS approved, akun, atau jam server hanya demi meloloskan tes**.

1. **Baseline dan regresi menyeluruh:** catat commit/hash versi final, Flutter/Dart, lockfile; `flutter doctor -v`, `flutter pub get`, `flutter analyze`, `flutter test` suite penuh, tes SQL/gateway yang relevan. Periksa dependency, format dan warning sebagai bukti tersendiri.
2. **Build dan smoke:** `flutter build apk`, `flutter build web`; instal/buka Android dan web/Chrome nyata. Cek layar login, navigasi, jaringan, login ulang, refresh/restart, error dan performa dasar. Jangan mengklaim iOS/Windows build jika belum diuji.
3. **Autentikasi dan privasi:** sepuluh akun demo sesuai penugasan bila relevan; login benar/salah, logout, sesi absolut **30 menit**, expiry/revoke/disabled, pertukaran akun ketika request berjalan, data/cache tidak tercampur; uji `anon`, role negatif, RLS dan akses file privat.
4. **F-02 di dua platform:** `f02-window-review` **dan** `f02-legacy-review` pada Android serta web; buka detail, terapkan tombol aksi, status terbaru, `read_notification`, target periode/penerima, setelah pembayaran/cuti berubah, perubahan sesi, refresh dan offline. Widget 390/1200 bukan pengganti tes platform.
5. **Registrasi dan pembayaran simulator:** periode belum buka/buka/tutup, batas tanggal `t−ε/t/t+ε`, bulan pendek/kabisat, registrasi Reguler/Karyawan, cuti, *legacy deadline*, peninjauan petugas, auto-leave sekali; cicilan 1×/3×/6×, QRIS/BCA simulasi, nominal tidak sesuai, penolakan, transaksi duplikat, verifikasi terlambat, dua verifier/retry.
6. **KRS, kurikulum dan jadwal:** buat/edit/submit/approve/revisi KRS sesuai kewenangan, 19 SKS Dante, syarat/prasyarat/slot/satu agama, jadwal hari/minggu/UTS/UAS, kalender publikasi/revisi/cancel, dashboard konsisten; katalog versi berbeda dan ekivalensi kosong tidak dibuat menjadi data resmi.
7. **Surat Izin Online Cloud:** Dante mengirim → Herman sebagai PA memutuskan → pengampu yang benar memutuskan; Yanto/BAP **monitor saja**, cek tujuh kelas, pengampu tidak berwenang, salah tahap, reject terminal, race/duplikat/stale version, riwayat/status/notification dan persistensi saat restart.
8. **Lampiran privat, PDF dan kalender perangkat:** 0–3 bukti opsional, ukuran/tipe/timeout/hash, akses pihak lain, token kadaluarsa/revokasi, upload/download nyata dan preview PDF; import `.ics`, aplikasi kalender ada/tidak ada, WIB/durasi/all-day, cetak/share native, responsif 320/390/820/1280 dan teks besar.
9. **Smart Chatbot SIAKAD:** respons berbasis data terbaru yang diizinkan, pilihan interaktif, profil/PA/registrasi/pembayaran/KRS/jadwal, data nilai/presensi yang belum tersedia tidak dikarang; permintaan data orang lain, prompt injection, mutasi, session stale dan pergantian akun harus ditangani aman.
10. **Penutupan dengan bukti:** catat setiap kasus beserta **ID SRS dan M2-01–M2-32**, aktor tanpa password, versi/commit, waktu WIB, *expected vs actual*, hasil **PASS/PARTIAL/FAIL/NOT TESTED**, bukti screenshot/log yang telah disanitasi, issue dan hasil retest. Periksa seluruh FR/NFR dan kriterianya sebelum status M2 akhir diubah.

Jangan menandai M2-01–M2-32 **PASS end-to-end** berdasarkan code review atau 48 tes terarah. Jika uji manual menemukan bug, buat patch kecil dan lakukan pengujian ulang terhadap kasus terdampak, lalu perbarui hasilnya secara faktual.

### R.5 Pengendalian distribusi, Git dan dokumentasi

- Simpan `USERS.md` **hanya di komputer lokal** untuk penggunaan demo; `.gitignore` harus tetap mengecualikannya, dan ZIP sumber yang dibagikan harus **sanitized**. Jangan memasukkan password, token, OTP atau service-role key ke laporan, screenshot, issue ataupun commit.
- Sebelum commit/push, jalankan `git status --short`, `git diff --check` dan periksa file *staged*. Perubahan migrasi Supabase sudah diterapkan menurut baseline audit; **jangan menjalankan `db push` ulang tanpa migrasi baru yang sah dan review diff.**
- Bukti pemeriksaan dua perintah Git khusus F-03 **tidak** sama dengan audit semua konten seluruh history; jika kelak muncul indikasi secret pernah dibagikan, periksa paparan yang konkret lalu rotasi hanya kredensial yang terdampak.
- `project_progress.md` mencatat status dan bukti tanpa memuat kredensial. Dokumentasi `docs/m2_rev5_operasional_aktif.md` menjadi panduan aktif; README dan dokumen historis tetap dipertahankan untuk konteks, bukan dasar alur runtime baru.
- Seluruh perubahan pada bagian R adalah **pembaruan dokumentasi saja**; tidak ada perubahan Flutter, migrasi, akun, data Cloud, atau hasil pengujian yang dilakukan oleh penulisan progress ini.

### R.6 Keputusan handover dan milestone berikutnya

**Status pada 28 November 2026:** **M2 November — Implementasi Planning 1–7 beserta koreksi SRS F-01–F-06 telah CLOSED sesuai scope. F-07 / Planning 8 menjadi satu-satunya fase penerimaan yang PENDING. M2 keseluruhan belum 100% selesai / belum accepted end-to-end.**

**Urutan pekerjaan berikutnya:** lakukan pengujian penuh dari baseline terbaru → catat temuan dan retest → kumpulkan bukti penerimaan web + Android dan keamanan antarperan → audit hasil Planning 8 → **baru** ubah status keseluruhan M2 menjadi ACCEPTED jika setiap kriteria yang relevan telah lulus atau mempunyai pengecualian yang disepakati dan didokumentasikan. Tidak perlu mengulang F-01–F-06 tanpa bukti regresi baru.

**Keterangan versi:** M1 tetap **ACCEPTED WITH TEST EXCEPTIONS** untuk AT-006/008/044/057 sesuai audit sebelumnya. Status M1 tidak otomatis berubah oleh penutupan koreksi M2 ini.

## S. D26-M1-CP1 — Baseline Audit & Contract Freeze

> **Catatan pembaca (10 Desember):** Bagian S merupakan snapshot penutupan CP1 pada 9 Desember. Kalimat bahwa CP2–CP8 belum dimulai adalah riwayat pada tanggal tersebut. Untuk status CP8 terbaru, prioritaskan Bagian T.

**Tanggal baseline:** 5 Desember; **penutupan:** 9 Desember 2026 WIB. **Status: CP1 CLOSED — CONTRACT FROZEN (v1)** pada scope dokumentasi/kontrak dengan pengecualian teknis sesuai instruksi final pemilik. M1 Desember belum IMPLEMENTATION COMPLETE; CP2–CP8 belum dimulai. Pemeriksaan terminal/SQL read-only dan perbaikan .gitignore/dokumentasi diotorisasi; tidak ada perubahan fitur atau Cloud.

- **Baseline/delta:** branch `marcell-works`, HEAD `934a96d2c62689f0b552ac42fec3281cb0dd092d` (1 Desember). Tujuh hash source pada roadmap cocok dengan lokal; perbandingan seluruh ZIP 29 November belum tersedia. AGP kini 9.1.1, Kotlin 2.4.0, wrapper Gradle 9.3.1. Dua perubahan awal pengguna pada cache/lockfile printing dipertahankan.
- **Audit/kontrak:** 22 FR, 9 NFR, 31 AC, 14 BR dan DEC-01–16 dibekukan; isi 45 baris BR/FR/NFR, 31 RTM dan 27 rancangan tes identik roadmap. Source/schema/RPC/integrasi telah ditinjau. Tidak ada implementasi atau test attendance dibuat; AC fitur tetap NOT EXECUTED.
- **Cloud baca-saja:** target `campus-app / taqmosufhapstehgeonz`; 23 nama/versi migrasi cocok lokal. Snapshot 17:59:55 WIB: 10 Auth/profiles, satu mahasiswa, dua registrasi, approved KRS 7 MK/19 SKS, tujuh pengampu, satu PA dan satu monitor aktif; satu invoice/alokasi Rp17.500.000; nol izin, ekivalensi dan demo_now override. Tabel attendance/presensi tidak ditemukan pada pencarian nama. RLS/GRANT target ditinjau sebagai metadata, bukan tes caller/IDOR.
- **Risiko/batas closure:** /USERS.md dipulihkan pada .gitignore sesuai otorisasi final; file lokal dipertahankan dan staged removal pengguna tidak diubah. HEAD/history masih memuat kredensial; paparan/rotasi sesuai kebutuhan dan sanitasi paket wajib sebelum distribusi. Strix tidak menghasilkan review; Rev5 mandiri/ZIP penuh tidak tersedia; basis terbatas Rev4+matriks final+source dicatat. Runtime/JWT caller/race/build dan fixture terisolasi tetap gate CP2/CP3/CP8.
- **Bukti dan dokumen:** [SRS](docs/d26_m1_srs.md), [audit/keputusan/manifest](docs/d26_m1_decisions.md), [schema dan RPC](docs/d26_m1_schema_rpc.md), [verifikasi/RTM/handover](docs/d26_m1_verification.md). Read-only Git/hash/source dan metadata Supabase tersedia; analyzer, tests, builds dan probes tidak dijalankan agen.
- **Next action:** pekerjaan CP1 dihentikan setelah [handover final](docs/d26_m1_cp1_handover.md). CP2 dikerjakan pada chat baru dengan scope/otorisasi terpisah; belum membuat migrasi. November M1 exceptions, M2 Planning 1–7/F-01–F-06 historis dan F-07/Planning 8 PENDING tetap dipertahankan.

**Hasil final CP1 — 9 Desember 2026:** V01 PASS menggunakan bukti baseline sah + HEAD/source delta closure; V02/V03/V05 PASS pada lingkup spesifikasi/kontrak/rencana; V04 enam SELECT Cloud PASS pada 21:42 WIB (ledger23, KRS7/19, assignment/RLS/fungsi sesuai); V06 PASS dengan batas sumber; V07 PASS cakupan/review artefak; V08 PASS proteksi Git lokal dengan keamanan historis/Strix DEFERRED. E01–E12 dan bukti otomatis dicatat di verifikasi §8. Tidak ada blocker pembekuan kontrak; tidak mengklaim seluruh AC/runtime/security PASS. Tidak menjalankan test aplikasi/build/active scan atau mengubah Cloud, commit/push/deploy. Handover berisi gate wajib implementasi dan distribusi.


## T. D26-M1 — Pembaruan CP8 per 10 Desember 2026

> **Snapshot historis 10 Desember 2026:** bagian ini sengaja dipertahankan apa adanya sebagai kronologi kendala sebelum Tahap 1/2 dan STEP 3C/3D. Status terbaru ada di [Bagian V](#v-checkpoint-d26-m1-11-desember-2026), termasuk pengujian positif BAP yang kemudian berhasil.

### T.1 Identitas dan batas pembaruan

- **Milestone:** D26-M1, *Presensi Perkuliahan Terintegrasi dan Monitoring Akademik Berbasis Kelas* (simulasi akademik, **bukan** sistem presensi resmi universitas).
- **Periode pengujian:** `2026-1`; proyek Supabase yang tampak digunakan dalam rangkaian uji: `campus-app` / `taqmosufhapstehgeonz`.
- **Sumber bukti baru:** screenshot terminal PowerShell/VS Code dan Supabase SQL Editor yang dibagikan pemilik pada **10 Desember 2026**. Pengeditan laporan ini **tidak** menjalankan ulang perintah, melakukan login, membaca Cloud secara langsung, atau mengubah repository/server.
- **Dokumen acuan:** `docs/d26_m1_srs.md`, `docs/d26_m1_decisions.md`, `docs/d26_m1_schema_rpc.md`, `docs/d26_m1_verification.md`, roadmap M1 Desember 2026 dan checkpoint CP1 pada Bagian S. Kontrak dibekukan CP1: **22 Functional Requirements (FR), 9 Non-Functional Requirements (NFR), 31 Acceptance Criteria (AC), 14 Business Rules (BR), dan 27 rancangan tes teknis**. **Kecocokan seluruh implementasi terhadap 31 AC belum diaudit kembali dari file source terbaru dalam pembaruan dokumen ini.**
- **Prinsip status:** `implementation_status` (kelengkapan kode, Cloud, build, tes teknis) **terpisah** dari `validation_status` (uji manual perangkat, end-to-end pengguna dan final acceptance). Bukti negatif atau build berhasil tidak otomatis menutup semua persyaratan.

### T.2 Hasil checkpoint CP8 berdasarkan bukti yang benar-benar terlihat

| Pemeriksaan | Hasil per 10 Desember | Bukti dan batas kesimpulan |
|---|---|---|
| **STEP 8A–8B** | **PASS dilaporkan dalam riwayat percakapan** | Hasil rinci/log perintah belum dilampirkan pada pembaruan file ini; jangan menganggap keduanya membuktikan semua aspek CP8. |
| **STEP 8C — otorisasi negatif BAP** | **PASS sesuai screenshot terminal** | Akun BAP berhasil login dan role benar; `ACCESS DENIED [own_summary]: PASS` serta `ACCESS DENIED [instructor_worklist]: PASS`; mode simulasi `True`, periode `2026-1`. Ini membuktikan **dua penolakan spesifik**, bukan seluruh matriks izin. |
| **STEP 8D — monitoring BAP positif** | **PENDING — belum PASS** | `monitor_summary` dan `monitor_detail` mengembalikan HTTP **400 / SQLSTATE 22023** ketika `p_filters` kosong, kemudian kembali 400 saat diberi target tidak memadai. Belum ada respons monitoring positif dengan data sesuai scope. |
| **STEP 8D.1 — inspeksi kontrak source** | **INSPECTION PASS** | SQL lokal `supabase/migrations/20261209221500_d26_m1_attendance.sql` baris 176–200 menunjukkan mode dan filter yang diperbolehkan; Flutter `lib/features/attendance/attendance_page.dart` memiliki isian UUID mahasiswa dan ID kelas/offering. Inspeksi saja, tidak menguji Cloud secara positif. |
| **STEP 8D.2 — pencarian kelas** | **SELECT PASS** | SQL `SELECT ... FROM public.m2_offerings WHERE period_id='2026-1'` mengembalikan **24 baris**; beberapa `offering_id` sah terlihat, misalnya `2026-1-regular-CSF101`. Keberadaan kelas pada database **tidak dengan sendirinya membuktikan** penugasan BAP atas kelas tersebut. |
| **STEP 8E — Flutter technical verification** | **PASS 5/5** | `flutter analyze`, `flutter test`, `flutter build apk --debug`, `flutter build apk --release`, `flutter build web --release` berhasil pada mesin lokal, menurut screenshot terminal. Detail di T.4. |
| **CP8 sebagai keseluruhan** | **OPEN / NOT YET CLOSED** | Build/repository dan sebagian probe akses sudah ada, tetapi audit akhir cakupan FR/NFR/AC, pengujian akses positif BAP dan bukti teknis lain belum lengkap pada bukti yang tersedia. Tidak boleh diberi label 100%. |

### T.3 Diagnosis BAP — penjelasan singkat tanpa klaim kerusakan server

1. **Kredensial dan autentikasi bukan sumber kegagalan yang teramati.** Terminal menunjukkan `BAP LOGIN: PASS`, `AUTH SESSION: PASS`, `BAP ROLE: PASS`, `SIMULATION: PASS`.
2. **Permintaan pertama mengirim filter kosong (`p_filters = {}`).** Kontrak SQL menolak permintaan advisor/monitor tanpa `offering_id`, `session_id`, atau `student_id`, dengan pesan *"Pilih kelas atau mahasiswa yang ditugaskan"*. Ini penolakan validasi parameter, bukan bukti outage atau kerusakan backend.
3. **Percobaan berikutnya memasukkan `CSF101` (kode mata kuliah), bukan `offering_id` penuh.** Server menjawab `monitor_summary`: *"Mahasiswa wajib dipilih"*, dan `monitor_detail`: *"Session wajib dipilih"*. Artinya, masing-masing mode mempunyai persyaratan target tambahan yang harus dipenuhi. Jangan mengarang UUID mahasiswa/sesi atau mencoba target global yang tidak berhak.
4. **Tindakan selanjutnya:** hanya jika hendak menutup STEP 8D, gunakan filter sah dari kontrak aktual (`student_id` untuk ringkasan sesuai jalur yang dipilih, `session_id` untuk detail, serta `offering_id`/periode bila diperlukan). Buktikan respons sukses **dan** keterbatasan scope penugasan, termasuk penolakan target lain, tanpa memodifikasi presensi. **Hasil 8D tidak dinyatakan PASS dalam pembaruan ini.**
5. Proses ini tidak meminta perubahan password, migrasi, akun, atau hak global BAP. BAP berkapasitas **monitor baca-saja**; bukan pengampu, PA, atau validator presensi.

### T.4 STEP 8E — hasil analisis, pengujian dan build terbaru

| Perintah pada source lokal | Bukti hasil | Status |
|---|---|---|
| `flutter analyze` | `No issues found!` | **PASS** |
| `flutter test` | `+401: All tests passed!` — **401 tes Flutter** dalam suite ini | **PASS** |
| `flutter build apk --debug` | `build/app/outputs/flutter-apk/app-debug.apk` berhasil dibuat | **PASS** |
| `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` berhasil dibuat; output menampilkan **63,8 MB** | **PASS** |
| `flutter build web --release` | `Built build/web` | **PASS** |

**Lingkungan yang tercetak:** Windows, Flutter **3.50.1** stable, Dart **3.14.0**, DevTools **2.61.0**. Pesan kompilasi Android memperingatkan bahwa dukungan versi Gradle **9.3.1**, Android Gradle Plugin **9.1.1** dan Kotlin **2.4.10** akan dihentikan di masa mendatang; ada pula warning XML SDK. **Peringatan ini tidak menyebabkan kegagalan build yang dibuktikan**, sehingga tidak mengharuskan upgrade dependency spontan dalam milestone ini. Pesan *Wasm dry run succeeded* dan *tree-shaking icons* juga bukan error build web.

- Hasil **5/5** membuktikan build dan automated Flutter pada snapshot lokal yang diuji. **Tidak membuktikan** login/presensi di perangkat Android fisik, impor kalender, PDF native, interaksi Chrome nyata, keamanan semua RPC atau kelulusan seluruh 31 AC.
- Tidak ada bukti pemeriksaan `dart format --output=none --set-exit-if-changed lib test` pada STEP 8E; status **NOT VERIFIED** untuk format-check khusus tersebut.
- Command yang dijalankan menghasilkan artefak lokal. Tidak terlihat perintah commit, push, atau deploy Cloud pada STEP 8E.
- Screenshot tidak menyertakan hash SHA-256 artefak/source akhir, manifest rilis tersanitasi atau evaluasi ulang fingerprint Cloud. Catat sebagai **NOT VERIFIED**, bukan PASS.

### T.5 Git, migrasi dan kerahasiaan

**Snapshot Git terakhir (STEP 8E; source masih dirty):** branch dari riwayat pengerjaan `marcell-works`; screenshot `git status --short` menampilkan perubahan pada `.gitignore`, `academic_notification.dart`, `academic_page.dart`, `campus_chat_answers.dart`, `campus_chat_repository.dart`, `dashboard_page.dart`, `project_progress.md`, `pubspec.yaml`, `pubspec.lock`, dan lockfile Gradle milik salinan `printing`. File baru yang belum dilacak mencakup folder `lib/features/attendance/`, migrasi `supabase/migrations/20261209221500_d26_m1_attendance.sql`, test `test/attendance_request_key_test.dart`, dokumen `docs/d26_m1_*`, serta skrip inspeksi Cloud. **Daftar ini adalah manifest status dari screenshot**, bukan verifikasi diff baris-per-baris.

- `git status` memperlihatkan **`D USERS.md` dan `?? USERS.md` secara bersamaan**. Kondisi ini konsisten dengan penghapusan path terlacak dan keberadaan file baru yang diabaikan/belum ditambahkan pada state indeks berbeda, tetapi alasan tepatnya perlu diperiksa sebelum commit. **Jangan menghapus file demo secara otomatis.**
- **Aturan aktif proyek tentang `USERS.md`** (diputuskan pemilik) adalah **mempertahankan dokumentasi akun demonstrasi sebagai bagian repository**, dengan hak akses akun minimal dan **tanpa** kata sandi aktif, token, key rahasia atau kredensial produksi dalam file publik. Aturan ini **menggantikan anjuran historis R.5** yang pernah menyatakan file hanya boleh lokal; R.5 tetap disimpan sebagai catatan keputusan 28 November.
- Daftar kredensial demo pernah dibagikan dalam percakapan, tetapi **tidak disalin ke laporan ini**. Jika password yang tertera di file publik masih benar-benar dapat dipakai di Supabase Cloud, ganti/invalidasi kredensial yang terpapar dan pastikan dokumentasi publik memakai contoh nonaktif; kebijakan keamanan berlaku meskipun proyek hanyalah simulasi akademik.
- **Migrasi attendance baru ada pada working tree lokal** menurut status Git; source `20261209221500_d26_m1_attendance.sql` dapat dibaca. Akan tetapi **status applied Cloud, hash body, GRANT/RLS final serta preservasi data lama belum bisa dibuktikan sepenuhnya hanya dari screenshot STEP 8C–8E**. Jangan menyatakan applied hanya karena SQL source tersedia atau panggilan RPC sukses sebagian.
- Snapshot CP1 (9 Desember) memuat baseline Dante 7 KRS/19 SKS, 23 migrasi, dan assignment; **angka itu historis dan tidak boleh diklaim sebagai fingerprint data tanggal 10 Desember tanpa pemeriksaan ulang**.
- SQL Editor Supabase pada screenshot menampilkan branch `main` berlabel **PRODUCTION**; perintah yang dilakukan di sana adalah `SELECT` baca-saja. **Jangan menjalankan fixture mutasi, pembersihan/destructive migration, atau eksperimen perlindungan akses terhadap data nyata pada target itu tanpa isolasi dan otorisasi jelas.**

### T.6 Sisa kriteria implementasi dan status pembuktiannya

| Kelompok kewajiban D26-M1 | Evidensi tersedia | Status bukti terkini |
|---|---|---|
| FR-001–022 (22 kebutuhan fungsional) | Adendum/RTM dan source modul attendance terlihat; beberapa uji RPC akun nyata; suite Flutter 401 PASS | **Belum semua dipetakan satu per satu ke hasil aktual dan Cloud** dalam pembaruan ini. |
| NFR-001–009 (9 kebutuhan nonfungsional) | Analyzer, unit/widget suite dan tiga build PASS; beberapa pemeriksaan otorisasi negatif PASS | **Sebagian terverifikasi**; bukti privilege, rollback/race dua koneksi, read-only side-effect, query bounds, dan sanitasi rilis final belum lengkap dalam screenshot. |
| AC-001–031 (31 kriteria penerimaan teknis) | Roadmap, SQL/Flutter dan hasil terminal terkait | **RTM final serta evidence per AC belum diaudit menyeluruh dari source/bukti terbaru.** |
| Verifikasi positif role monitor BAP | Ada kontrak dan pesan validasi error | **PENDING** — belum ada successful scoped read. |
| Build Flutter (5 langkah STEP 8E) | Screenshot terminal, exit sukses | **PASS 5/5** — jangan diuji ulang tanpa alasan baru. |
| Manual E2E/UI/UX Android dan Chrome | Diperlakukan fase terpisah sesuai keputusan pemilik | **VALIDATION PENDING**; tidak menjadi syarat untuk mengklaim *implementation complete* jika semua gate teknis sudah terpenuhi, namun tetap wajib sebelum ACCEPTED. |
| Pengujian November F-07 / Planning 8 | Katalog pengujian November telah direncanakan dalam R.4 | **PENDING**, tidak ditutup oleh suite STEP 8E Desember. |

**Pekerjaan penutupan yang proporsional:** (a) gunakan bukti STEP 8A–8E yang sudah ada, jangan mengulang tes tanpa sebab; (b) jika ingin memutuskan `IMPLEMENTATION COMPLETE`, tuntaskan **hanya** bukti teknis wajib yang belum ada, terutama verifikasi positif BAP, data/izin/notifikasi/role scoping, integritas/race/read-only sesuai requirement, dan review migrasi/RTM; (c) audit satu kali SRS/CP8 akhir, catat `PASS / PENDING / BLOCKED` dengan bukti; (d) review source changes serta sanitasi `USERS.md`, baru lakukan commit/push jika pemilik secara eksplisit meminta. Tidak ada kebutuhan menambah fitur baru atau mengubah Cloud tanpa bukti defect.

### T.7 Keputusan progres / handover terbaru

```text
Milestone: D26-M1 — Desember 2026
Checkpoint saat pembaruan: D26-M1-CP8 (verifikasi teknis final/handover)
Tanggal bukti: 10 Desember 2026 WIB
implementation_status: IN PROGRESS
validation_status: VALIDATION PENDING
STEP 8A–8B: PASS (riwayat percakapan; bukti detail tidak dibundel)
STEP 8C: PASS (dua negative-access probe BAP yang diperlihatkan)
STEP 8D: PENDING (positive monitor_summary / monitor_detail belum PASS)
STEP 8D.1: INSPECTION PASS (kontrak SQL/Flutter)
STEP 8D.2: SELECT PASS (24 offering periode 2026-1)
STEP 8E: PASS 5/5 (analyze, 401 Flutter tests, APK debug/release, web release)
CP8 CLOSED: NO
IMPLEMENTATION COMPLETE (100%): NOT YET SUBSTANTIATED
MANUAL ACCEPTANCE: NOT EXECUTED / PENDING
M1 November: ACCEPTED WITH TEST EXCEPTIONS (AT-006/008/044/057)
M2 November: Planning 1–7 dan F-01–F-06 CLOSED pada scope historis;
              F-07 / Planning 8 tetap PENDING
Git commit/push/deploy by this documentation update: NONE
```

**Keputusan dokumen:** catat hasil nyata STEP 8E sebagai **PASS**, pertahankan STEP 8D sebagai **PENDING**, dan **jangan mengklaim M1 Desember 100%** sebelum semua gerbang implementasi yang benar-benar wajib sudah terbukti. Pengujian manual akhir tetap dipisahkan secara eksplisit. Semua bagian A–S dipertahankan sebagai riwayat/baseline; bila ada perbedaan waktu, **Bagian T merupakan status operasional terbaru per 10 Desember 2026**.

## U. D26-M1: Tahap 1 Koreksi SRS (A01/A02/A05/A10), 11 Desember 2026

> **Snapshot sebelum deployment dan verifikasi lanjutan pada tanggal yang sama:** kalimat "belum diaplikasikan" di bawah berlaku pada checkpoint awal paket Tahap 1, bukan kondisi setelah STEP 3B. Bukti mutakhir migrasi dan pengujian terdapat pada [Bagian V](#v-checkpoint-d26-m1-11-desember-2026).

**Status per paket ini: PATCH SOURCE PREPARED LOCALLY, NOT DEPLOYED, NOT RUNTIME VERIFIED.** Hasil audit final SRS tanggal 10 Desember menetapkan D26-M1 masih **IMPLEMENTATION IN PROGRESS / VALIDATION PENDING**. Capaian STEP 8E 5/5 dan 401 tes historis tidak otomatis berlaku untuk source setelah patch.

- **A01:** forward-fix mencegah koreksi final ke `null`, memeriksa invariant seluruh roster final; editor tidak menawarkan status null saat final. Tes penolakan dan rollback nyata belum dijalankan.
- **A02:** peninjauan izin approved A-ke-A, alasan/versi izin, event-review-only dan pemberitahuan peserta terdampak disiapkan. Pengujian Auth caller/Cloud dan konsistensi proyeksi A03 masih terbuka.
- **A05:** `safe_delta` diperluas menjadi perubahan status/reference before/after per peserta, roster, state dan event revision tanpa teks alasan/medis penuh. Audit isi transaksi nyata belum dibuktikan.
- **A10:** lock profile/app session/assignment/record dan permission approved, validasi ulang hak sebelum receipt/commit, serta canonical hash batch disiapkan. Race dua koneksi, KRS writer dan revoke interleaving belum dibuktikan.
- **Migrasi baru:** `supabase/migrations/20261211090000_d26_m1_attendance_stage1_forward_fix.sql` **belum diaplikasikan**. Migrasi applied `20261209221500` dan 23 migrasi historis tetap tidak diubah.
- **Source/UI:** `lib/features/attendance/attendance_page.dart` serta `attendance_stage1_rules.dart`; tes baru `test/attendance_stage1_rules_test.dart` **belum dijalankan**. Pemeriksaan statis (`python tool/d26_m1_stage1_static_check.py`) dijalankan lokal dan menghasilkan **18/18 PASS**, tetapi tidak menggantikan compile/SQL/caller tests.
- **Checkpoint:** lihat `docs/d26_m1_stage1_a01_a02_a05_a10.md`. CP2-CP8 dan acceptance milestone **tidak** diubah menjadi CLOSED. STEP 8D monitoring BAP tetap PENDING. Komit dan push tidak dilakukan.


## V. Checkpoint D26-M1 11 Desember 2026

> **Catatan kronologi:** Bagian V merekam hasil STEP 3A sampai STEP 3D sebelum Stage 4 pada hari yang sama. Hasil final 418 tes dan 27 migrasi terdapat pada [Bagian W](#w-checkpoint-final-stage-4-d26-m1-11-desember-2026), yang menjadi sumber status operasional terbaru.

### V.1 Identitas, bukti, dan keputusan status

- **Proyek:** `campus_app` / SIAKAD FASILKOM Esa Unggul, simulasi akademik; **branch kerja `marcell-works`**. Fondasi Oktober berasal dari sejarah pekerjaan `master`, dengan pengembangan/integrasi berikutnya pada `marcell-works`. Tidak ada merge yang diasumsikan dari dokumen ini.
- **Milestone:** D26-M1 Desember 2026, Presensi Perkuliahan Terintegrasi dan Monitoring Akademik Berbasis Kelas; periode pengujian `2026-1`.
- **Target Cloud:** Supabase `campus-app`, project ref `taqmosufhapstehgeonz`, cabang database `main` yang ditampilkan dashboard sebagai `PRODUCTION`. Ini tetap aplikasi simulasi; label lingkungan tidak mengubah perlunya kehati-hatian terhadap data aktif.
- **Waktu pembuktian:** 11 Desember 2026, berdasarkan screenshot terminal/SQL Editor dari pengguna, output Supabase Cloud yang diperiksa dalam rangkaian pekerjaan, dan inspeksi kontrak sebelumnya. Dokumen ini **tidak** menjalankan ulang aplikasi/skrip atau mengubah Cloud.
- **Kontrak acuan:** SRS D26-M1 hasil CP1 yang dibekukan: **22 FR (Functional Requirements), 9 NFR (Non-Functional Requirements), 31 AC (Acceptance Criteria), 14 BR (Business Rules)**; temuan koreksi bernomor **A01-A11**. Keterangan implementasi di sini belum merupakan audit final kesesuaian terhadap seluruh AC.

**Keputusan checkpoint:** perbaikan yang dikerjakan memiliki bukti teknis yang kuat dan **siap diserahkan untuk audit ulang SRS**. Status `IMPLEMENTED / READY FOR SRS RE-AUDIT` berlaku pada source dan migrasi yang diuji; **bukan** klaim bahwa semua risiko, uji manual, race dua koneksi, atau semua 31 kriteria penerimaan telah lulus. Status penerimaan akhir **PENDING**. Sebutan "integrasi 100%" bila dipakai oleh tim hanya mengacu pada cakupan implementasi yang dituju, **tidak sama** dengan `ACCEPTED`.

```text
milestone: D26-M1 Desember 2026
branch_work: marcell-works
technical_checkpoint: 2026-12-11 WIB
implementation_status: IMPLEMENTED / READY FOR SRS RE-AUDIT
technical_evidence: PARTIAL PASS (lihat matriks V.2)
validation_status: VALIDATION PENDING
srs_reaudit_status: PENDING
manual_end_to_end: DEFERRED
concurrent_two_connection_test: NOT VERIFIED
acceptance_status: NOT ACCEPTED YET
```

### V.2 Matriks verifikasi terbaru (tidak menjumlahkan suite historis)

| Checkpoint | Status bukti 11 Desember 2026 | Rincian dan batas kesimpulan |
|---|---|---|
| STEP 3A / tahap pengujian source | **PASS** | `flutter analyze`: `No issues found!`; `flutter test`: **407/407 PASS** pada pengujian terbaru setelah koreksi. Enam lint Flutter sempat muncul dari patch Tahap 2 dan diperbaiki; satu tes chatbot yang sempat gagal akibat pesan fallback sudah diperbaiki sebelum suite 407 PASS. |
| Build Android dan web pada source setelah patch | **PASS 3/3** | APK debug, APK release dan web release berhasil. Warning versi Gradle/Android Gradle Plugin/Kotlin dan XML SDK tidak membatalkan keberhasilan build; belum membuktikan pengujian aplikasi secara interaktif di perangkat. |
| STEP 3B / migrasi Cloud | **PASS berdasarkan output CLI** | Dua migrasi forward-fix di-*push* dengan persetujuan pengguna: `20261211090000_d26_m1_attendance_stage1_forward_fix.sql` dan `20261211120000_d26_m1_attendance_stage2_read_forward_fix.sql`. Output `migration list` sesudah push menunjukkan **26 versi lokal dan remote cocok**. Keberhasilan deploy tidak otomatis menutup kriteria transaksi/race. |
| STEP 3C / autentikasi dan otorisasi (read-only) | **PASS 18/18, gagal 0** | Pemeriksaan memakai akun demo BAP, mahasiswa, dosen pengampu, dan PA dengan sesi/token nyata; mode baca valid dan penolakan lintas peran berhasil. Tidak ada mutasi presensi. |
| BAP / monitoring dengan scope penugasan | **PASS untuk pemeriksaan yang dijalankan** | Akun BAP memiliki 7 target terotorisasi; `monitor_summary` scoped menghasilkan HTTP 200 (hasil boleh kosong karena belum ada presensi). Akses mahasiswa tak berhak ditolak HTTP 403/42501; detail tanpa `session_id` ditolak HTTP 400/22023; mode khusus mahasiswa dan limit tidak valid ditolak. Ini **menggantikan status PENDING di Bagian T**. |
| Mahasiswa / pembacaan dan isolasi | **PASS untuk pemeriksaan yang dijalankan** | Capability, `own_summary`, `own_history` berhasil HTTP 200 dengan hasil kosong yang sah; mode BAP ditolak HTTP 403/42501. |
| Dosen pengampu / roster dan isolasi | **PASS untuk pemeriksaan yang dijalankan** | Capability dan worklist HTTP 200; tidak ada event layak yang dikembalikan tetap dapat sah; mode khusus mahasiswa ditolak HTTP 403/42501. |
| PA / monitoring mahasiswa bimbingan | **PASS untuk pemeriksaan yang dijalankan** | Capability dan satu target bimbingan valid; `advisor_summary` scoped HTTP 200; mode BAP ditolak HTTP 403/42501. |
| STEP 3D / transaksi SQL strict | **PASS berdasarkan hasil satu eksekusi utuh** | Skrip SQL dengan pemeriksaan draf, roster, pengisian, replay idempoten, penolakan request key berbeda, finalisasi, notifikasi, penolakan status final kosong, koreksi sah, audit before/after dan redaksi berhasil sampai bagian hasil akhir **tanpa error pada screenshot**. |
| STEP 3D / rollback dan kondisi data | **PASS untuk kebersihan hasil uji** | SQL Editor mengembalikan **`sessions_after=0`, `records_after=0`, `audits_after=0`** setelah `ROLLBACK`; bukti bahwa perubahan uji tidak tertinggal pada tiga tabel tersebut. Ini **tidak sendirian** membuktikan semua skenario; keberhasilan skrip strict tanpa error menjadi bukti tambahan. |
| Race dua koneksi independen / revoke / konkurensi writer | **NOT VERIFIED** | Pengujian serial SQL Editor dalam satu transaksi bukan pengganti dua koneksi yang benar-benar bersamaan; jangan menandai A10 atau kriteria konkurensi sebagai PASS final tanpa bukti skenario tersebut. |
| Pengujian manual UI end-to-end, HP/Android/Chrome | **DEFERRED / PENDING** | Sesuai keputusan pengguna, pengujian manual komprehensif dilakukan pada fase terpisah. Keberhasilan build/widget tidak otomatis berarti alur UI dan transaksi melalui aplikasi lulus. |
| Audit ulang SRS 22 FR/9 NFR/31 AC/14 BR | **PENDING** | Semua temuan A01-A11, RTM (Requirements Traceability Matrix), hak akses, dan bukti per AC masih harus diperiksa auditor dari source/migrasi terbaru sebelum `CLOSED`/`ACCEPTED`. |

**Rekonsiliasi hitungan:** `401 PASS` pada STEP 8E tanggal 10 Desember adalah bukti historis; `407 PASS` tanggal 11 Desember adalah suite yang lebih baru. **Jangan menambahkan 401 + 407** karena cakupannya bertumpang tindih. `18/18` adalah pemeriksaan read-only Supabase yang terpisah dari tes Flutter, bukan tambahan 18 tes Flutter.

### V.3 Koreksi SRS Tahap 1 dan 2

| Kelompok | Temuan | Status implementasi dan pembuktian |
|---|---|---|
| **Tahap 1** | **A01, A02, A05, A10** | Patch ke source attendance, aturan/tes dan migrasi forward-fix dibuat; A01 penolakan koreksi final kosong serta A05 audit perubahan mempunyai bukti transaksi SQL strict. A02 penanganan peninjauan izin dan A10 interleaving/revoke/race memerlukan penilaian per sub-kriteria; **belum otomatis CLOSED**. |
| **Tahap 2** | **A03, A04, A06, A07, A08, A09, A11** | Patch delta pada kode Flutter, pengujian, dokumentasi, dan migrasi read forward-fix telah diterapkan di lingkungan kerja; 407 tes, tiga build, 18 pengujian role dan pemeriksaan SQL terkait telah berhasil. **Tiap temuan tetap perlu diverifikasi melalui matriks audit SRS**, bukan ditutup hanya dari jumlah tes. |
| **Dokumentasi patch** | `patch_manifest.json` dan dokumentasi per tahap | Manifest adalah catatan file yang ditambah/diubah, bukan file runtime. Pemilik memilih ZIP *delta* hanya berisi file baru/berubah, bukan seluruh proyek; jika revisi menyentuh 1-3 file, sediakan kode lengkap di chat. |

**Migrasi presensi yang tercatat pada rangkaian ini:**

```text
supabase/migrations/20261209221500_d26_m1_attendance.sql
supabase/migrations/20261211090000_d26_m1_attendance_stage1_forward_fix.sql
supabase/migrations/20261211120000_d26_m1_attendance_stage2_read_forward_fix.sql
```

**Aturan pengendalian:** migrasi lama yang sudah diterapkan **tidak** ditulis ulang; perubahan kontrak dilakukan dengan migrasi baru. Output SQL Editor yang sukses dalam transaksi rollback bukan perintah untuk mengubah data pengguna secara permanen.

### V.4 Diagnosis yang sudah selesai (jangan dibuka ulang tanpa regresi)

1. **STEP 8D monitoring BAP:** kegagalan HTTP 400 sebelumnya berasal dari filter yang tidak memenuhi kontrak (`offering_id` tidak lengkap / mahasiswa atau sesi belum dipilih sesuai mode). STEP 3C kemudian membuktikan `monitor_summary` dengan target sah **HTTP 200**, sehingga **pengujian monitoring positif untuk scope yang diperiksa sudah PASS**. `monitor_detail` dengan session sah dan data final belum menjadi bukti karena tabel presensi masih kosong.
2. **HTTP 401 mahasiswa pada STEP 3C awal:** input NIM Dante sempat salah, `202408010001`; nilai NIM yang cocok di Supabase adalah `20240801001`. Setelah koreksi, pengujian mahasiswa dan seluruh pengujian 18/18 lulus. Password tidak terbukti bermasalah; jangan membuat akun atau mereset password demi mengatasi typo lama.
3. **PSScriptAnalyzer menunjukkan tiga peringatan PowerShell:** `Record-Result`, `Call-Rpc` dan `Is-Denied` memakai verba tidak disetujui. Ini **peringatan penamaan fungsi skrip pengujian**, bukan kegagalan 18 pemeriksaan role, Flutter analyzer, atau migrasi. Refactor penamaan opsional bila memang diperlukan; hindari perubahan perilaku tanpa alasan.
4. **STEP 3D strict pernah `BLOCKED`:** sebelumnya tidak ditemukan kombinasi event, roster, dan sesi dosen aktif. Revisi skrip mengizinkan penyiapan sesi yang belum dicabut secara sementara **di dalam transaksi rollback**. Pengulangan sesudahnya mencapai hasil tanpa error 0/0/0. Tidak ada bukti perubahan permanen akun dosen.

### V.5 Integritas, keamanan, dan batas penerimaan

- **Tiga tabel attendance privat tetap kosong setelah tes rollback:** ini mendukung klaim uji tidak meninggalkan record, bukan klaim bahwa semua operasi di masa depan aman atau race-free.
- **Kontrol akses 18/18 PASS** menguji skenario yang tertulis pada STEP 3C. Jangan menggeneralisasikan menjadi seluruh matriks RBAC (Role-Based Access Control), seluruh filter tersembunyi, semua sesi kadaluarsa, atau semua jenis mutasi.
- **STEP 3D dijalankan dari SQL Editor**, bukan dari klien Flutter dengan JWT nyata. Aturan autentikasi/otorisasi diperlakukan sebagai fixture terkontrol dalam transaksi. Hasil read-only STEP 3C menggunakan sesi autentikasi nyata dan memberi bukti terpisah.
- **Race dua koneksi:** pengujian *idempotency replay* serial telah dilakukan dalam STEP 3D, tetapi masih berbeda dari dua permintaan serentak, perubahan izin saat commit, atau revocation interleaving. Jika dituntut SRS, lakukan hanya tes terisolasi dan berotorisasi; jangan meloloskannya tanpa hasil.
- **`USERS.md` wajib dipertahankan di repository** sebagai daftar akun simulasi, mengikuti keputusan proyek. Namun file publik **tidak boleh berisi kata sandi demo yang masih aktif**, token, atau kredensial server/administrator. Catatan NIM dan peran tetap boleh ditulis dengan data simulasi yang disetujui; informasi akses aktif harus disimpan privat. Periksa status staged/untracked/ignore sebelum commit.
- **Status Git:** source lokal masih memiliki banyak berkas baru/berubah pada `marcell-works` dari dua tahap koreksi. Keberhasilan build dan migrasi bukan bukti commit/push/merge. File ini tidak melakukan perubahan Git, Cloud, akun, password, atau data Dante.
- **Batas milestone lama:** M1 November tetap `ACCEPTED WITH TEST EXCEPTIONS` (AT-006/008/044/057); M2 November Planning 1-7 dan F-01-F-06 CLOSED sesuai cakupan historis, sedangkan F-07/Planning 8 tetap PENDING. Bukti CP Desember tidak otomatis mengubah keputusan November tersebut.

### V.6 Langkah berikutnya untuk auditor SRS dan pemilik proyek

1. **Bekukan snapshot pemeriksaan terakhir:** simpan hasil `407/407`, build `3/3`, daftar migrasi `26/26`, STEP 3C `18/18`, serta screenshot SQL STEP 3D tanpa error dan 0/0/0 sebagai indeks bukti. Sertakan commit/hash source nanti setelah ada keputusan Git; **jangan membuat hash dari data yang belum diperiksa**.
2. **Audit ulang SRS penuh secara proporsional:** periksa source dan SQL final Tahap 1/2, pencocokan FR/NFR/BR/AC, koreksi A01-A11, dan catat setiap item `PASS`, `FAIL`, `PENDING`, atau `EXCEPTION` bersama file dan bukti yang relevan. Tidak mengulang pemeriksaan PASS tanpa alasan teknis.
3. **Selesaikan hanya celah pembuktian yang benar-benar wajib:** terutama race dua koneksi sesuai A10 dan syarat concurrency lainnya, serta pengujian `monitor_detail` positif apabila diwajibkan AC. Uji manual antarmuka tetap fase terpisah dan tidak boleh dianggap telah dilaksanakan.
4. **Setelah hasil audit:** perbarui matriks penutupan dan status `project_progress.md` berdasarkan putusan SRS. Gunakan label `IMPLEMENTATION COMPLETE` hanya jika audit seluruh gate teknis wajib menerima bukti/pengecualian; `ACCEPTED` memerlukan fase validasi sesuai keputusan pengguna.
5. **Sebelum distribusi/commit:** periksa `git status`, diff, migrasi lokal/remote, `USERS.md` dan kemungkinan rahasia. **Tidak ada commit, push, merge, atau deploy yang dilakukan oleh pembaruan dokumen ini.**

**Keputusan serah terima 11 Desember:** source dan backend berada pada kondisi **siap audit ulang SRS** berdasarkan rangkaian bukti di atas. Pembaruan `project_progress.md` ini adalah pencatatan progres, **bukan** laporan kelulusan SRS maupun surat penerimaan milestone.

## W. Checkpoint Final Stage 4 D26-M1 11 Desember 2026

### W.1 Posisi milestone dan ruang lingkup

- **Proyek:** `campus_app` / simulasi SIAKAD FASILKOM Esa Unggul; pekerjaan fondasi berasal dari riwayat `master` dan pengembangan D26-M1 dilakukan pada `marcell-works`.
- **Milestone yang diperiksa:** M1 Desember 2026, presensi dan monitoring akademik. Tahap koreksi sebelumnya mencakup A01-A11; checkpoint ini melanjutkan Tahap 1/2, STEP 3A sampai STEP 3D, dan Stage 4, **bukan milestone baru**.
- **Dasar bukti Stage 4:** dua screenshot terminal pengguna 11 Desember 2026: hasil *targeted regression*, full suite, build dan migrasi via Supabase CLI. Pemeriksaan baca-saja Supabase Cloud selanjutnya memastikan keberadaan versi migrasi terakhir dan jumlah tiga tabel presensi. **Tidak ada perubahan source/database yang dibuat oleh pembaruan dokumen ini.**
- **Status yang diperbolehkan:** **TECHNICAL CHECKPOINT PASSED / READY FOR SRS RE-AUDIT** pada cakupan pengujian yang disebut. Tidak menyamakan *tests passed* dengan audit kepatuhan penuh, penerimaan pengguna, atau pembuktian semua skenario race.

### W.2 Matriks bukti Stage 4 paling mutakhir

| Pemeriksaan | Hasil yang terlihat | Interpretasi tepat |
|---|---|---|
| `flutter analyze` | **PASS, No issues found** | Tidak ada masalah yang dilaporkan analyzer pada snapshot source diuji. |
| Regresi terarah editor dan fungsi terkait | **11/11 PASS** | Kasus regresi terarah sudah diperbaiki dan lulus; bukan uji manual pengguna. |
| `flutter test` lengkap | **418/418 PASS** | Suite terbaru. Angka historis 401 dan 407 tidak ditambahkan ke 418. |
| Android debug build | **PASS** | Artefak build dihasilkan; pemasangan dan eksplorasi perangkat tidak ditunjukkan. |
| Android release build | **PASS** | Artefak APK release dihasilkan; signing/distribusi dan runtime tidak otomatis terverifikasi. |
| Web release build | **PASS** | Kompilasi Flutter web berhasil; bukan pengujian browser end-to-end. |
| Flutter build total | **3/3 PASS** | Warning kompatibilitas Gradle, Android Gradle Plugin dan Kotlin bukan error fatal pada build ini; ditindaklanjuti saat pemeliharaan toolchain. |
| `20261211153000_d26_m1_attendance_paged_scope_forward_fix.sql` | **APPLIED pada Cloud** | Output push berhasil dan daftar migrasi lokal/remote menunjukkan versi tersebut di kedua sisi. |
| Rekonsiliasi migrasi | **27/27 cocok** | Versi tersinkron; kesamaan versi saja bukan audit hash seluruh badan SQL. |
| STEP 3C akses lintas peran | **18/18 PASS pada checkpoint sebelumnya** | BAP/mahasiswa/dosen/PA dengan autentikasi nyata dan uji isolasi baca; tidak diulang pada Stage 4. |
| STEP 3D transaksi SQL strict dan rollback | **PASS pada checkpoint sebelumnya, 0/0/0 setelah rollback** | Draf, final, koreksi, audit dan rollback dalam SQL Editor; bukan uji konkurensi dua koneksi. |
| Pemeriksaan baca-saja Cloud setelah Stage 4 | **0 sessions / 0 records / 0 audits** | Kondisi tiga tabel privat presensi saat pemeriksaan; tidak membuktikan seluruh tabel lain atau seluruh state immutable. |
| Fungsi internal presensi | **read implementation: 1; command implementation: 1** | Dua fungsi privat terdeteksi di katalog PostgreSQL; keberadaan fungsi saja tidak membuktikan semua perilakunya. |

**Rekonsiliasi angka:** STEP 8E sebelumnya 401 tes, STEP 3A kemudian 407, Stage 4 menjadi **418 tes pada suite terbaru**; ketiganya adalah snapshot bertahap yang tumpang tindih. Angka **11** adalah subset regresi terarah, bukan tambahan yang dijumlahkan ke 418. Jumlah migrasi juga meningkat bertahap dari 26 menjadi **27** setelah forward-fix Stage 4.

### W.3 Migrasi presensi yang sudah terpasang

```text
20261209221500_d26_m1_attendance.sql
20261211090000_d26_m1_attendance_stage1_forward_fix.sql
20261211120000_d26_m1_attendance_stage2_read_forward_fix.sql
20261211153000_d26_m1_attendance_paged_scope_forward_fix.sql
```

Keempat migrasi di atas tercatat pada Cloud. Pada Stage 4, migrasi `paged_scope_forward_fix` ditampilkan sebagai **Applied**, lalu ada pemeriksaan list yang mencocokkan versi di kedua sisi. Jangan menjalankan ulang file yang telah diaplikasikan, mengedit migrasi lama, mereset database, atau menjalankan seed untuk alasan dokumentasi saja.

### W.4 Status tujuh kelompok temuan audit SRS sebelumnya

| Kelompok audit | Perbaikan / bukti yang dimiliki | Keputusan sementara |
|---|---|---|
| 1. Bug tombol rekonsiliasi setelah jadwal direvisi | Perubahan kode UI dan tes regresi masuk Stage 4; targeted 11 PASS | **IMPLEMENTED, SRS RE-AUDIT PENDING** |
| 2. Penanganan error retry atau respons transaksi tidak pasti | Kode presensi dan aturan percobaan ulang direvisi; pengujian otomatis lulus | **IMPLEMENTED, SRS RE-AUDIT PENDING** |
| 3. Preview perubahan roster dan paginasi monitoring | Perbaikan scoped pagination dan migrasi forward-fix terakhir applied | **IMPLEMENTED, SRS RE-AUDIT PENDING** |
| 4. Filter worklist dan konteks jawaban chatbot presensi | Patch Flutter/chatbot serta tes intent/regresi diuji | **IMPLEMENTED, SRS RE-AUDIT PENDING** |
| 5. Bukti khusus pengujian dua koneksi, widget dan skenario batas | Suite/regresi/widget bertambah dan lulus; bukti dua koneksi independen belum ditemukan | **PARTIAL EVIDENCE, CONCURRENCY NOT VERIFIED** |
| 6. Kredensial dokumentasi `USERS.md` | Kebijakan mempertahankan daftar akun demo telah diputuskan; file tidak disunting dalam pembaruan ini | **REVIEW REQUIRED sebelum distribusi publik**, terutama bila password tercantum masih aktif |
| 7. Empat hash manifest dan nama notifikasi | Patch, manifest dan dokumentasi tersedia menurut riwayat; audit konsistensi final belum tercatat | **SRS RE-AUDIT PENDING**, jangan menandai otomatis CLOSED |

Tabel ini adalah **status kerja untuk diserahkan kepada auditor**, bukan putusan final bahwa ketujuh kelompok atau sebelas temuan A01-A11 telah CLOSED. Setiap status final harus didukung bukti per kriteria dalam matriks ketertelusuran (*Requirements Traceability Matrix*, RTM).

### W.5 Pengecualian dan kontrol risiko yang tetap berlaku

1. **Manual UI end-to-end:** belum dijalankan sebagai validasi menyeluruh setelah patch Stage 4, dengan keputusan pemilik **DEFERRED / VALIDATION PENDING**. Tidak boleh ditulis sebagai PASS.
2. **Dua koneksi benar-benar serentak:** scenario idempotency replay, revocation interleaving, pergantian penugasan saat commit, dan writer conflict belum terverifikasi lengkap dari dua koneksi independen. Tes rollback satu transaksi tidak menggantikannya.
3. **`monitor_detail` positif untuk sesi final:** keberhasilan `monitor_summary` BAP scoped sudah ada (STEP 3C), tetapi detail dengan sesi final nyata tidak otomatis terbukti, terutama karena tiga tabel presensi masih kosong.
4. **`USERS.md`:** dokumentasi akun simulasi wajib dipertahankan dalam repository. Password yang masih aktif, key, token, atau informasi administrator tidak boleh ada pada dokumentasi publik, walaupun aplikasi hanya untuk pembelajaran.
5. **Peringatan build:** Flutter masih memperingatkan versi Gradle/Android Gradle Plugin/Kotlin yang akan kehilangan dukungan di masa depan. Ketiganya tidak menghalangi tiga build terakhir, tetapi masuk backlog kompatibilitas; jangan upgrade besar di tengah penutupan audit tanpa alasan.
6. **Git dan distribusi:** perubahan lokal pada branch `marcell-works` belum dibuktikan seluruhnya committed/merged/pushed. `patch_manifest.json` hanya indeks patch; jangan melakukan copy-replace seluruh project ketika yang diperlukan hanya delta. Periksa diff dan file untracked sebelum commit.
7. **Label Supabase `PRODUCTION`:** tetap berarti target Cloud yang harus dijaga; jangan menganggap data aman untuk dimutasi bebas hanya karena aplikasinya simulasi akademik.

### W.6 Keputusan teknis dan tahap berikutnya

```text
milestone: D26-M1 Desember 2026
branch_work: marcell-works
checkpoint: 2026-12-11 WIB, Stage 4 final
flutter_analyze: PASS, 0 issues
targeted_regression: PASS, 11/11
flutter_full_suite: PASS, 418/418
build_android_debug: PASS
build_android_release: PASS
build_web_release: PASS
cloud_migrations_local_remote: MATCH, 27/27
cloud_readonly_attendance_counts: sessions=0; records=0; audits=0
cloud_read_function: PRESENT
cloud_command_function: PRESENT
prior_step3c_auth_readonly: PASS, 18/18
prior_step3d_sql_rollback: PASS, 0/0/0
manual_application_e2e: DEFERRED / NOT VERIFIED
two_independent_connections_race: NOT VERIFIED
monitor_detail_positive_final_session: NOT VERIFIED
srs_reaudit_fr_nfr_ac_br: PENDING
srs_findings_a01_to_a11: FINAL DISPOSITION PENDING
implementation_checkpoint: READY FOR SRS RE-AUDIT
acceptance_status: NOT ACCEPTED YET
new_commit_push_from_document_update: NONE
new_cloud_mutation_from_document_update: NONE
```

**Tugas langsung berikutnya:** serahkan source/patch terakhir beserta laporan `project_progress.md` ini kepada auditor SRS; cocokkan 22 FR, 9 NFR, 31 AC, 14 BR dan A01-A11 terhadap kode, migrasi, hasil role/RPC, tes regresi, serta dokumentasi; putuskan **PASS, FAIL, PENDING, atau ACCEPTED EXCEPTION** *per butir*. Jangan mengulang tes dan build yang sudah lulus kecuali auditor menemukan revisi yang memerlukan regresi. Setelah audit, catat hasilnya sebagai checkpoint baru. **Tidak ada penetapan 100% ACCEPTED sebelum audit SRS dan validasi yang memang disyaratkan.**

