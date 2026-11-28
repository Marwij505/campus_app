# F-06 — Serah terima audit ulang SRS M2 (Sol 6.1)

**Baseline dokumen:** 28 November 2026, `campus_app_review_20261128_152151.zip`.  
**Tujuan:** audit independen SRS Revisi 5 atas implementasi terakhir, bukan deklarasi selesai M2.  
**Status F-06:** konsolidasi dokumentasi disiapkan tanpa perubahan source fungsional, Supabase SQL/Cloud, data, akun, `project_progress.md`, commit, atau push. Paket patch hanya dokumen. **Re-audit Sol 6.1 dan Planning 8 masih menunggu.**

## 1. Jejak implementasi, bukan penerimaan

| Item | Status implementasi/checkpoint | Bukti dan batas |
|---|---|---|
| F-01 | Cloud migrated | Migrasi `20261128054018_m2_event_visibility.sql`; SELECT langsung event dipersempit dan akses melalui RPC jadwal; tes role/Cloud terarah dilaporkan sebelumnya |
| F-02 | Cloud migrated | `20261128130900_m2_payment_registration_window.sql`; perbaikan jendela registrasi/tenggat; SQL in-memory dan baseline data diverifikasi, tes UI tanggal tepi menunggu |
| F-03 | Pengecualian scope fitur | Untuk proyek simulasi; **bukan izin berbagi password**. ZIP sumber mentah mengandung `USERS.md` sehingga wajib sanitasi. Tidak boleh dicatat sebagai *security closed* |
| F-04 | Cloud migrated | `20261128150000_f4_demo_instructor_bindings.sql`; 7 penugasan aktif, 7 kelas Dante/19 SKS; 14 assertion PGlite lokal sebelumnya PASS; UI lintas peran tetap menunggu |
| F-05 | Cloud migrated | `20261128160000_f5_chat_profile_context.sql`; 22 tes chatbot Flutter sebelumnya PASS; fungsi profil read-only, anon EXECUTE false; uji data personal live lintas akun menunggu |
| F-06 | Patch dokumentasi siap audit | README, panduan aktif, chatbot, izin, checkpoint historis, handoff; **tidak menyentuh code/Cloud**; verifikasi Markdown/tautan secara statis pada paket patch |
| F-07 | **Belum dilakukan** | Baseline SDK/Material/PDF, full regression, build dan tes perangkat merupakan cakupan Planning 8 |

**Baseline Cloud baca-saja saat menyiapkan F-06:** 23 migrasi, 10 Auth users demo, KRS Dante 7 mata kuliah/19 SKS, 7 mapping dosen aktif. Ini tidak membuktikan otomatis semua role permission end-to-end benar.

## 2. Item F-06 yang diperbaiki

1. `README.md` diselaraskan ke sistem aktif dan diberi batas status, dengan arsip README lama.
2. `docs/smart_chatbot.md` ditulis ulang untuk mode SIAKAD deterministik Supabase read-only; instruksi AI lokal disimpan dalam arsip.
3. `docs/izin_online.md` ditulis ulang untuk izin Cloud, peran PA → pengampu, BAP memantau, lampiran opsional ≤512 KiB ×3; alur lokal lama dipertahankan sebagai arsip.
4. `docs/m2_permission_backend.md`, `docs/m2_chatbot_checkpoint.md`, `docs/m2_academic_workflow.md` diberi penanda **riwayat**, termasuk koreksi alias lama `112233` → `bap-demo-1` pada panduan aktif.
5. `docs/local_ai_autostart.md`/`docs/chatbot_quality.md` diberi label **opsional/historis**, bukan dependency SIAKAD.
6. `docs/f4_instructor_onboarding.md` dan `docs/f5_chat_profile_context.md` diberi status **sudah deployed**, sehingga instruksi *pre-deployment* tidak diulang.
7. `docs/m2_rev5_operasional_aktif.md` menjadi sumber operasional utama dan memisahkan implementasi dengan penerimaan.
8. `project_progress.md` **tidak diubah**, sesuai permintaan pemilik proyek.

## 3. Paket yang diserahkan untuk audit

**Jangan kirim ulang ZIP mentah `campus_app_review_20261128_152151.zip` karena memuat `USERS.md` berisi password.** Sesudah menggabungkan patch dokumentasi, buat **ZIP review sanitasi** secara lokal: ambil source yang sudah diperiksa dan kecualikan `USERS.md`, `.env*`, `.local-ai`, `.git`, `.dart_tool`, `build`, `.supabase`, konfigurasi perangkat/host, token dan credentials, serta cache. Jangan berasumsi setiap nama file sensitif sudah dapat dikenali oleh glob; **periksa daftar ZIP sebelum dibagikan**. Audit tidak membutuhkan password nyata; gunakan label akun/ID demo saja.

Contoh langkah pemeriksaan lokal (PowerShell root `campus_app`):

```powershell
# Periksa perubahan dokumentasi yang akan dikirim.
git status --short
git diff --check
# Pastikan tidak ada USERS.md pada daftar yang akan dikirim.
# Jangan mengunggah source bundle sebelum sanitasi manual dan review file list.
```

Sertakan: source aktif pada baseline terbaru (tanpa rahasia), `pubspec.yaml`+`pubspec.lock`, migrasi F-01/F-02/F-04/F-05, tes dan dokumentasi F-06. Sertakan **audit SRS Revisi 5** dari chat Sol 6.1 secara terpisah jika tidak ada dalam repositori. Sertakan screenshot/log hasil terminal yang sudah disamarkan hanya jika relevan dan berasal dari pengujian sungguhan. Jangan mengklaim tes baru dilakukan saat membuat dokumen.

## 4. Permintaan audit untuk Sol 6.1 (tempel sebagai pesan)

> Tolong audit ulang kesesuaian SRS M2 Revisi 5 untuk source `campus_app` terbaru **setelah koreksi F-01/F-02/F-04/F-05 dan konsolidasi dokumen F-06**. Periksa seluruh kebutuhan terkait, termasuk keamanan privasi event/jadwal, batas jendela registrasi dan pembayaran simulasi, mapping tujuh pengampu beserta role BAP, konsistensi profil chatbot, dan konsistensi dokumentasi aktif. F-03 dikecualikan dari scope implementasi fitur oleh pemilik proyek karena simulasi akademik, tetapi kredensial dan ZIP yang dibagikan **harus tetap aman**. Bedakan *implemented*, *locally tested*, *Cloud verified*, dan *end-to-end accepted*. Jangan menganggap hasil fixture sebagai bukti UI/perangkat; verifikasi juga F-07/Planning 8 yang masih PENDING. Laporkan temuan F/P yang belum selesai, severity, file/line bukti, prioritas, kriteria PASS yang dapat diuji, serta GO/NO-GO bersyarat ke Planning 8. Jangan mengubah atau menyatakan `project_progress.md` final sebelum audit dan keputusan tindak lanjut.

## 5. Gerbang final sebelum update progress

- Audit ulang Sol 6.1 diselesaikan dan laporan/temuan dapat ditindaklanjuti.
- Temuan keamanan/akses serius yang masih berlaku diputuskan dan diperbaiki sesuai lingkup.
- Status yang belum diuji secara manual tetap **NOT RUN/PENDING**, bukan PASS.
- **Baru kemudian** perbarui `project_progress.md` dengan status yang akurat; Planning 8 menguji penuh dan mencatat penerimaan per kasus, bukan menganggap semua telah diterima.
