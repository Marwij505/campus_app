# Planning 5A - Audit dan pemetaan kurikulum/ekivalensi

Tanggal pemeriksaan: 24 November 2026 (WIB). Status: **AUDIT SELESAI; integrasi belum dijalankan**. Lingkup hanya referensi dan pembacaan tabel relevan. Tidak ada perubahan Flutter, migrasi, data Cloud, seed, commit/push, atau Flutter analyze/test/build. Planning 1-4 tidak diaudit ulang.

## 1. Kesimpulan dan batas bukti

- ZIP aktual berisi **6 PDF (77 halaman) dan 45 screenshot**. Koreksi inventaris awal percakapan yang sempat menyebut 7 PDF: jumlah final adalah 6.
- Bukti katalog paling kuat: **Kurikulum 2022 - Teknik Informatika.pdf** (P2), mencakup semester 1-8, 57 mata kuliah utama, ditambah lima rincian alternatif agama. Dokumen menyatakan 118 SKS wajib, 51 SKS pilihan tersedia, 169 SKS katalog, dan 144 SKS lulus. Angka katalog bukan SKS mahasiswa yang telah diambil/lulus.
- PDF ekivalensi menampilkan **struktur kurikulum tujuan dalam konteks satu mahasiswa referensi**, bukan SK resmi aturan konversi. Semua kolom EKIV. pada baris hasil ekstraksi bertanda `–`; sisi mata kuliah lama kosong. Tidak ditemukan pasangan mata kuliah sumber-tujuan yang dapat dipublikasikan sebagai aturan ekivalensi sah.
- **Ekivalensi 2026.pdf tidak ada dalam ZIP aktual.** Screenshot 1210 membuktikan tampilan tujuan 2026, tetapi hanya empat baris dari kelompok 13 mata kuliah tanpa semester yang terlihat. Riwayat proyek menyebut PDF 2026 terdahulu; itu tidak menggantikan pemeriksaan berkas primer yang tidak tersedia sekarang. Jangan melabel ulang P1/P2/P6 menjadi 2026.
- Cloud Development `campus-app` (`taqmosufhapstehgeonz`, `ap-southeast-1`, ACTIVE_HEALTHY) telah diperiksa melalui SELECT. Dante tetap TI angkatan 2026, semester 1 aktif, Kurikulum 2026, KRS approved versi 1, tujuh mata kuliah/19 SKS, nol ekivalensi. Registrasi semester 2 masih inactive. Tidak ada perubahan data.
- Katalog Cloud berisi 19 baris, seluruhnya berlabel 2026: 12 baris semester 1 dan 7 semester 2; bukan katalog semester 1-8 lengkap. Validitas sebagai **data runtime yang ada** terverifikasi; kesesuaian seluruhnya dengan PDF resmi 2026 belum dapat diverifikasi dari ZIP ini.

## 2. Artefak dan cara melanjutkan tanpa ekstraksi ulang

| Artefak | Isi |
|---|---|
| [course_observations.csv](m2_5a/course_observations.csv) | 597 observasi: 593 baris PDF dan 4 baris screenshot 1210; kode, nama, SKS, semester, wajib/pilihan, sumber/halaman, jenis dan pengecualian. **Bukan seed siap impor.** |
| [cloud_catalog_20261124.csv](m2_5a/cloud_catalog_20261124.csv) | 19 baris katalog Cloud hasil pembacaan 24 November; tanpa profil, nilai atau transaksi pribadi. |
| [code_collisions.csv](m2_5a/code_collisions.csv) | Varian 53 kode yang muncul lintas tahun setelah memasukkan katalog Cloud; kesamaan kode **bukan** bukti ekivalensi. |
| [source_manifest.json](m2_5a/source_manifest.json) | Nama, ukuran, SHA-256 seluruh 51 entri ZIP, hash ZIP dan ID PDF. |
| `build/m2-5a/` | Cache ekstraksi sekali: PDF asli, teks/tabel per halaman dalam JSON, render 77 halaman, lembar kontak seluruh PDF dan screenshot. Berisi data pribadi referensi; jangan jadikan aset aplikasi atau unggah publik. |

CSV dokumentasi sengaja tidak menyalin nama/NIM, nilai mahasiswa referensi, foto, rekening atau transaksi. Ejaan mata kuliah dipertahankan sesuai sumber. `semester` kosong berarti **Tanpa Semester/belum ditetapkan**, bukan semester 0 atau semester 1. `credits` kosong pada lima anak agama P2 memang kosong di sumber; P1/P6 secara terpisah menyebut masing-masing 2 SKS. Jangan mengisi nilai kosong diam-diam.

Metode: seluruh PDF diekstrak satu kali dengan pdfplumber; pemetaan memakai hasil cache. Jumlah baris tiap kelompok dicocokkan dengan angka MK Baru dokumen, seluruh halaman/screenshot ditinjau lewat lembar kontak, dan header/kelompok agama/semester 10/screenshot kurikulum diperbesar. Lima nama anak agama dan pemisahan wajib/pilihan P2 dikoreksi berdasarkan tabel asal. Jumlah utama P2 dihitung tanpa menggandakan alternatif agama. Ini pemeriksaan dokumen, bukan pengujian aplikasi.

## 3. Matriks sumber dan kurikulum

| ID | Referensi ZIP | Halaman | Cakupan yang ditemukan | Klasifikasi / batas |
|---|---|---:|---|---|
| P1 | Ekivalensi 2022.pdf | 11 | Konteks 2012 ke 2022; 71 kode tujuan | Laporan mahasiswa; 62 baris semester 1-8 termasuk alternatif agama + 9 tanpa semester. Bukan 71 aturan ekivalensi. |
| P2 | Kurikulum 2022 - Teknik Informatika.pdf | 8 | Struktur 2022 semester 1-8; 57 utama + 5 alternatif agama | Katalog lengkap **menurut isi dokumen yang tersedia**, bukan verifikasi SK terbaru kampus. |
| P3 | Ekivalensi dan Kurikulum 2012.pdf | 24 | Konteks 2012 ke 2012; 241 kode tujuan | 67 baris semester 1-8; 174 baris berlabel semester 10 memerlukan klarifikasi. Bukan beban kuliah 174 MK pada satu semester. |
| P4 | Ekivalensi dan Kurikulum 2017.pdf | 11 | Konteks 2012 ke 2017; 62 kode tujuan | Referensi tambahan yang memang ada: 59 baris semester 1-8 + 3 tanpa semester. Tidak otomatis memperluas lingkup impor ke 2017. |
| P5 | Ekivalensi dan Kurikulum 2019.pdf | 12 | Konteks 2012 ke 2019; 86 kode tujuan | 57 baris semester 1-8 + 29 tanpa semester; belum bukti katalog resmi lengkap/aturan pengambilan. |
| P6 | Ekivalensi dan Kurikulum 2022.pdf | 11 | Konteks 2012 ke 2022; 71 kode tujuan | Seluruh kode/nama/SKS/semester/sifat identik P1. Hash berkas berbeda; jangan mengimpor dua kali. |
| S1210 | Screenshot (1210).png | 1 | Konteks 2012 ke 2026; kelompok Tanpa Semester 13 MK | Empat baris terlihat; sembilan lainnya dan semester 1-8 tidak terlihat. |
| C1 | SELECT Cloud 24 November | - | 19 kode berlabel 2026; semester 1-2 | Runtime terverifikasi; bukan pengganti katalog primer lengkap 2026. |

Distribusi baris yang benar-benar tercantum:

| Sumber | Tanpa semester | S1 | S2 | S3 | S4 | S5 | S6 | S7 | S8 | S10 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| P3 / 2012 | 0 | 8 | 7 | 6 | 9 | 14 | 13 | 8 | 2 | 174 |
| P4 / 2017 | 3 | 7 | 12 | 7 | 8 | 7 | 7 | 8 | 3 | 0 |
| P5 / 2019 | 29 | 5 | 6 | 7 | 10 | 10 | 10 | 8 | 1 | 0 |
| P1/P6 / 2022, masing-masing | 9 | 12 | 7 | 7 | 9 | 9 | 9 | 8 | 1 | 0 |
| P2 / 2022 | 0 | 12* | 7 | 7 | 9 | 9 | 9 | 8 | 1 | 0 |
| C1 / 2026 | 0 | 12 | 7 | - | - | - | - | - | - | - |

`*` P2 semester 1 memiliki tujuh mata kuliah utama; lima anak UNV114 bukan lima kewajiban tambahan. Tanda `-` pada C1 berarti belum tersedia di katalog Cloud, bukan semester kosong resmi.

### Katalog 2022 dan perbedaannya dari laporan ekivalensi

P2 dan baris semester 1-8 P1/P6 cocok untuk kode, nama, semester dan sifat; SKS lima anak agama kosong pada P2 namun bernilai 2 pada P1/P6. P1/P6 menambah sembilan kode tanpa semester yang tidak masuk daftar utama P2: `CSF721`, `MBK001`, `MBK002`, `MBK003`, `MBK004`, `MBK005`, `MBK007`, `MBK015`, `UEU100`. Simpan sebagai observasi tambahan berstatus perlu penetapan, bukan otomatis menambah total wajib P2.

| Semester P2 | SKS wajib | SKS pilihan tersedia | Batas pilihan yang tertulis |
|---|---:|---:|---:|
| 1 | 19 | 0 | - |
| 2 | 19 | 0 | - |
| 3 | 21 | 0 | - |
| 4 | 18 | 9 | 6 |
| 5 | 15 | 12 | 9 |
| 6 | 9 | 18 | 15 |
| 7 | 11 | 12 | 13 |
| 8 | 6 | 0 | - |
| Total | 118 | 51 | Bukan penjumlahan batas menjadi kewajiban |

Batas pilihan semester 7 (13) melebihi pilihan tersedia (12); catat sebagai pernyataan sumber yang perlu klarifikasi, bukan alasan membuat mata kuliah baru. Aturan kelulusan 144 dan batas tersebut tidak diterapkan ke KRS Dante 2026 tanpa dokumen serta otorisasi yang sesuai.

### Bukti parsial 2026 dari S1210

| Kode | Nama terlihat | SKS | Semester | Sifat |
|---|---|---:|---|---|
| CAS101 | Introduction to Human Systems Engineering | 3 | Tanpa Semester | Pilihan |
| CAS201 | Introduction to Ethics | 3 | Tanpa Semester | Pilihan |
| CAS401 | Introduction to UNIX Utilities | 3 | Tanpa Semester | Pilihan |
| CAS402 | Technological, Social, and Sustainable Systems | 3 | Tanpa Semester | Pilihan |

Keempatnya tidak ada dalam katalog Cloud saat audit. Belum boleh ditambahkan ke KRS Dante atau ditempatkan pada semester tertentu. Screenshot 1359 menampilkan katalog demo Flutter, bukan bukti primer independen kurikulum kampus.

## 4. Matriks bukti ekivalensi

| Konteks terlihat | Sumber | Pasangan sumber-tujuan mata kuliah yang terbukti | Keputusan 5B |
|---|---|---|---|
| 2012 ke 2012 | P3 | Tidak ada; sisi lama kosong, EKIV. `–` | Struktur tujuan saja; bukan aturan identitas otomatis |
| 2012 ke 2017 | P4 | Tidak ada | Jangan membuat rule dari nama serupa |
| 2012 ke 2019 | P5, screenshot 1408 | Tidak ada | Jangan membuat rule dari posisi baris/semester |
| 2012 ke 2022 | P1/P6, screenshot 1407 | Tidak ada; angka MK terekuivalensi 0 | Nilai di sisi tujuan bukan bukti pemetaan dari mata kuliah lama |
| 2012 ke 2026 | S1210 | Tidak ada | Konteks tahun terlihat, rule belum tersedia |
| 2019/2022 ke 2026 | Tidak ada dokumen pasangan | Belum dapat diverifikasi | Butuh tabel/SK pemetaan dan syarat pengakuan resmi |

P1/P6 menampilkan 30 MK bernilai dan 86 SKS diakui pada mahasiswa referensi, sementara MK ekivalensi tetap 0. Itu tidak membuktikan Dante memiliki 86 SKS atau hasil ekivalensi. Tidak ada nilai/riwayat mahasiswa referensi yang dipindahkan ke CSV katalog atau Cloud. Data Dante tetap nol ekivalensi.

## 5. Pemeriksaan semua screenshot

Seluruh 45 screenshot masuk inventaris/hash dan ditinjau. Kelompok yang tidak berkaitan katalog/ekivalensi hanya diklasifikasikan; fitur Planning 1-4 tidak diaudit ulang.

| Nomor screenshot | Isi / nilai bukti untuk 5A |
|---|---|
| 1191-1194 | Kuesioner/keadaan kosong layanan mahasiswa; bukan katalog atau rule ekivalensi |
| 1195-1196, 1350-1351 | KRS mahasiswa referensi; jangan gunakan SKS/kelasnya untuk Dante |
| 1197-1198, 1212-1215, 1348, 1364-1366 | Jadwal/realisasi/ujian/grid kalender; bukan bukti konversi kurikulum |
| 1199-1203 | Hasil studi/nilai/presensi/riwayat mahasiswa referensi; bukan katalog dan bukan data Dante |
| 1204-1209, 1349 | Pembayaran pribadi referensi; tidak diekstrak ke pemetaan akademik |
| 1210 | Tujuan 2026 dan empat mata kuliah tanpa semester; dibaca diperbesar |
| 1211 | Katalog 2022, ringkasan 57/118/51/169/144 dan kelompok agama; menguatkan P2 |
| 1353-1363 | Biodata/chatbot dan demo Flutter/perbandingan SIAKAD; bukan sumber primer tambahan untuk SKS atau rule |
| 1407 | Konteks 2012 ke 2022; menguatkan pembedaan MK bernilai vs MK ekivalensi |
| 1408 | Konteks 2012 ke 2019, 29 MK tanpa semester; menguatkan P5 |

## 6. Pemetaan terhadap Cloud aktual

Pembacaan metadata memastikan tabel kurikulum/ekivalensi yang cocok hanya `public.m2_courses` dan `public.m2_equivalences`; belum ada tabel versi kurikulum atau aturan ekivalensi terpisah. Pemeriksaan RLS berikut adalah pembacaan konfigurasi, bukan uji penetrasi/isolasi akun baru.

| Tabel / komponen | Keadaan Cloud terverifikasi | Kesenjangan / rencana |
|---|---|---|
| `m2_courses` | PK `code`; curriculum/name/credits/semester/required/alternative_group/prerequisites. SKS 1-12; curriculum dan semester wajib terisi. 19 baris 2026; prerequisites seluruhnya kosong. | Kode global tidak bisa membedakan versi/tahun/prodi; semester null sumber belum dapat direpresentasikan; tidak ada bukti sumber/status kelengkapan. Array kosong tidak membuktikan kampus tidak memiliki prasyarat. |
| `m2_offerings` | FK course_code ke m2_courses; unique(period_id,course_code,track,class_code); prodi/kampus berada di offering | Menambah kode tahun lain pada tabel lama bisa mengganti arti KRS/jadwal. Jangan upsert berdasarkan code saja. |
| `m2_registrations` | Curriculum berupa teks; Dante 2026 semester 1 active dan semester 2 inactive | Pilihan katalog UI tidak boleh mengubah curriculum/semester registrasi. |
| `m2_krs` / `m2_krs_items` | Dante approved versi 1; item FK offering; tujuh item sah | Pertahankan ID offering/item, status dan versi; mapping tidak boleh menambah SKS/kelas otomatis. |
| `m2_equivalences` | PK(user_id,source_course,target_course); target FK m2_courses, sumber teks, decision teks. Semua baris 0, Dante 0 | Ini keputusan milik mahasiswa, **bukan tabel aturan lintas kurikulum**. Belum ada ID versi, bukti/penyetara, approver, grouping atau tanggal efektif. |
| RLS | Aktif pada courses, offerings, registrations, krs_items, equivalences | `catalog_read` memerlukan sesi valid; own_read mengikat auth.uid dan sesi valid. Offering dibatasi registrasi yang terlihat melalui prodi/kampus/track/periode. Pertahankan pola ini; tidak menambah akses ke riwayat mahasiswa lain. |

### Perlindungan Dante dan contoh benturan

| Kode | Referensi 2022 P2 | Cloud 2026 C1 | Perlakuan |
|---|---|---|---|
| CSF101 | Algoritma dan Pemrograman, 3 SKS | Dasar Sistem Informasi, 3 SKS | Dua versi berbeda; dilarang overwrite |
| CSF102 | Dasar Sistem Informasi, 3 SKS | Algoritma dan Pemrograman, 3 SKS | Dua versi berbeda; dilarang menukar data sah Dante |
| CSF103 | Aljabar Linier dan Matriks, 3 SKS | Nama/SKS sama | Kesamaan bukan bukti rule ekivalensi |
| CIE201 / CIE202 | Bahasa Pemrograman / Kalkulus 1, masing-masing 3 | Nama/SKS sama | Tetap identitas versi berbeda |

KRS Dante: CSF101 3 + CSF102 3 + CSF103 3 + CSF104 3 + MKU102 2 + MKU107 2 + MKU111 3 = **19 SKS**. Satu agama Kristen MKU102. MKU112 opsional tidak diambil. Paket semester 1 Cloud berisi lima alternatif agama; total mentah 12 baris **30 SKS** bukan beban sah mahasiswa. Tidak memaksakan 20 SKS, tidak meminjam UNV116 dari 2022, dan tidak membuat hasil ekivalensi.

## 7. Data valid, kurang dan karantina

| Tingkat | Data | Tindakan sebelum 5B |
|---|---|---|
| Terbaca konsisten | Kode/nama/SKS/semester/sifat pada 593 observasi PDF, dengan pengecualian eksplisit; empat baris S1210 | Pertahankan provenance dan konteks; valid terbaca tidak sama dengan disahkan untuk operasional |
| Kandidat katalog referensi | P2: 57 utama + 5 alternatif; P1/P6 menguatkan SKS anak agama | Rekonsiliasi parent UNV114 dan anak UNV115-119; jangan hitung parent + semua anak sebagai wajib terpisah |
| Duplikat sumber | P1 dan P6: 71 record akademik identik walau SHA-256 berbeda | Satu versi record dengan dua bukti sumber; deduplikasi isi terstruktur, bukan hanya nama/hash berkas |
| Risiko benturan | 48 kode lintas tahun pada PDF; 53 setelah menyertakan Cloud | Kunci komposit versi/prodi/kode atau surrogate ID; daftar lengkap di code_collisions.csv |
| Perlu klarifikasi | P3 semester 10 sebanyak 174 kode; PIL001-004 bernama `-` | Karantina sebagai observasi, jangan tampilkan sebagai kurikulum semester normal/kelas yang bisa diambil |
| Semester belum tersedia | 3 kode P4, 29 P5, 9 P1/P6, 4 baris terlihat S1210 | Nullable semester; tidak menebak dari digit kode |
| Kurang | Dokumen primer lengkap 2026, sembilan sisa baris kelompok S1210, semester 3-8 Cloud | Minta referensi lengkap ketika melanjutkan import 2026; pertahankan runtime 19 baris sebagai baseline yang belum direkonsiliasi ulang |
| Belum terbukti | Rule ekuivalensi lintas tahun, grade minimum, batas masa berlaku, kombinasi/pecahan MK, pembulatan/pengakuan SKS, otorisasi keputusan | Tabel rule tetap kosong/draft; tidak menghitung SKS diakui otomatis |
| Belum terbukti | SK resmi/revisi efektif katalog, cakupan kampus, prasyarat lengkap dan interpretasi batas pilihan semester 7 P2 | Tidak menambah pembatas KRS dari dugaan; gunakan aturan backend yang ada |

## 8. Rancangan Planning 5B (belum diimplementasikan)

Pilih desain aditif agar katalog referensi bisa diperkaya tanpa mengubah arti foreign key lama. Nama tabel berikut usulan, bukan tabel yang sudah aktif.

1. `academic_curricula(id, program, year, revision, completeness_status, publication_status)` dengan unique(program,year,revision). Pisahkan status terbaca dari status disetujui. Jangan memakai tahun saja sebagai ID global.
2. `academic_course_versions(id, curriculum_id, code, name, credits, semester nullable, requirement, verification_status)` dengan unique(curriculum_id,code). Prasyarat versi dan kelompok pilihan memakai relasi eksplisit; bukan array kode global yang ambigu. Aturan kredit semester/kelulusan disimpan terpisah beserta sumber, tidak mengganti max_credits operasional secara otomatis.
3. `academic_sources(id, sha256, source_type, filename, scope)` dan `academic_course_evidence(course_version_id,source_id,page,observed_fields,review_status)`. Arsip pribadi referensi tetap di storage privat; API katalog hanya memaparkan referensi halaman/dokumen dan data kurikulum yang sudah disanitasi. Unik sumber + halaman + fingerprint observasi untuk retry impor.
4. `academic_selection_groups` dan `academic_selection_members` untuk agama/pilihan. P2: UNV114 sebagai parent/representasi kelompok 2 SKS, UNV115-119 sebagai alternatif; hindari hitung ganda. Aturan pilih satu harus disetujui berdasarkan bukti kelompok, bukan sekadar nama mirip. Kelompok MKU agama 2026 yang sudah berjalan tetap.
5. `academic_equivalence_rules(id,source_curriculum_id,target_curriculum_id,status,effective_from,effective_to,evidence_id,approved_by)` dan members `(rule_id,side,course_version_id)` untuk 1:1, 1:banyak, banyak:1. Syarat/nilai minimum/pengakuan SKS wajib eksplisit bila berlaku. Signature set anggota terurut + arah + masa berlaku mencegah rule identik ganda. **Belum ada rule yang boleh diisi sebagai approved dari referensi sekarang.**
6. Keputusan mahasiswa tetap terpisah dari aturan. Untuk fase berikutnya, `academic_equivalence_decisions` mengikat student, rule/version, dokumen asal, mata kuliah hasil, SKS/nilai diakui, status, pemeriksa dan timestamp. Unik keputusan sumber/target aktif mencegah pengakuan ganda; revisi menyimpan audit. Jangan mengisi tabel lama `m2_equivalences` dengan semua pasangan katalog. Dante tetap kosong.
7. Jembatan legacy opsional: kolom FK nullable `catalog_course_id` pada courses/offerings atau tabel mapping terpisah, backfill hanya sesudah identitas 19 baris 2026 dipastikan. Jangan mengganti PK code lama atau mengubah offering/KRS sah. Fase awal 5B dapat menyajikan katalog referensi lintas tahun tanpa membuka penawaran/KRS tahun lama. Operasional multi-kurikulum sungguhan memerlukan transisi seluruh lookup/RPC ke ID versi; kolom tambahan saja tidak menyelesaikan FK course_code global. Tinjau dan minta izin perubahan itu secara terpisah sebelum diterapkan.

Urutan pekerjaan yang disarankan:

- **5B-1:** tinjau laporan ini, konfirmasi dokumen 2026 yang hilang dan batas data yang boleh dipublikasikan. Persetujuan pengguna untuk penerapan Cloud tetap diperlukan pada tahap implementasi yang relevan.
- **5B-2:** siapkan staging berbasis CSV dokumentasi, validasi program/tahun/kode, angka SKS, status wajib/pilihan, semester nullable, placeholder, bukti sumber dan hubungan agama. Hanya P2 yang menjadi kandidat katalog lengkap menurut sumber; yang lain berlabel parsial. Data semester 10/placeholder tetap karantina.
- **5B-3:** rancang migrasi aditif dan RPC baca katalog terpisah dari konteks registrasi. RLS katalog memerlukan sesi valid; staging/source privat dan perubahan hanya petugas berwenang. Riwayat keputusan hanya pemilik/petugas sesuai kewenangan; tidak mengandalkan klaim user_metadata.
- **5B-4:** preview jumlah insert/skip/conflict, deduplikasi byte dan record, lalu impor idempotent dalam transaksi setelah izin. Conflict tidak ditimpa diam-diam. Jangan seed Dante ulang; jangan membuat kelas/jadwal/KRS/transaksi dari katalog referensi.
- **5B-5:** setelah implementasi, validasi terarah retry impor, konflik lintas tahun, nullable semester, agama, izin baca/tulis, dan fingerprint sebelum/sesudah data Dante/KRS/transaksi. Ini rencana pengujian masa depan; **belum dijalankan pada 5A**.

## 9. Rancangan Planning 5C (belum diimplementasikan)

- Halaman **Kurikulum**: dropdown versi/prodi untuk eksplorasi katalog; default konteks mahasiswa 2026 tetap. Label "Kurikulum mahasiswa" dan "Katalog yang ditampilkan" berbeda. Mengganti filter tidak mengubah registrasi, offering atau KRS.
- Tampilkan semester, wajib/pilihan, parent/alternatif agama, kode/nama/SKS, kelengkapan dan bukti sumber. Kelompok "Tanpa Semester" terpisah. Semester 10 yang belum jelas tidak ditampilkan sebagai semester normal; data karantina hanya di panel pemeriksaan berwenang.
- Ringkasan memisahkan SKS katalog, pilihan tersedia, syarat kelulusan terdokumentasi, dan SKS mahasiswa. Untuk 2026, tampilkan "data tersedia semester 1-2; katalog belum lengkap" sampai sumber baru disetujui. Jangan menyebut daftar kosong sebagai kurikulum tidak ada.
- Halaman **Ekivalensi** memisahkan **Referensi aturan** dan **Riwayat saya**. Tampilan kiri/kanan tahun atau kursus tidak menyiratkan rule disetujui. Jika rule kosong: "Aturan ekivalensi belum tersedia"; untuk Dante: "Belum ada riwayat ekivalensi". Nilai mahasiswa referensi tidak ditampilkan.
- Setelah ada bukti resmi: tampilkan arah, anggota grup sumber/tujuan, kondisi, status keputusan, SKS diakui dan sumber. Jangan tampilkan tombol mengajukan/menyetujui sebelum backend dan otorisasi siap. Tidak ada auto-equivalence berdasarkan nama/kode yang sama.
- Gunakan fondasi UI Planning 3, kartu/accordion responsif, filter/pencarian kode-nama dan detail provenance. Tidak mengubah Jadwal/Kalender 4A/4B atau halaman pembayaran.

## 10. Checkpoint akhir

Seluruh referensi ZIP sudah diinventarisasi dan dipetakan, termasuk dokumen 2017 tambahan dan duplikat 2022. Tidak ada aturan ekivalensi sah yang dapat direkonstruksi dari sisi lama yang kosong. Rancangan integrasi siap ditinjau, dengan pemenuhan dokumen 2026 dan persetujuan cakupan impor sebagai pekerjaan sebelum penerapan. **Berhenti di Planning 5A; 5B/5C belum dimulai.**
