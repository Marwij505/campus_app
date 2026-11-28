> **STATUS TERBARU (F-06 / 28 November 2026): F-05 SUDAH DITERAPKAN KE CLOUD.** Migrasi `20261128160000_f5_chat_profile_context.sql` tercatat; fungsi konteks profil baca-saja tersedia untuk peran authenticated dan tidak dapat dieksekusi oleh anon. **Pemberian EXECUTE kepada authenticated bukan bukti akses ke data pihak lain**: implementasi tetap harus memvalidasi sesi/pemilik; tes live lintas akun masuk Planning 8. Instruksi instalasi/push dan status pending di bawah adalah **checkpoint pra-deployment**; jangan diulang pada Cloud yang sama. Baca [panduan chatbot aktif](smart_chatbot.md).

---

# F-05 — Konsistensi profil chatbot SIAKAD (P2)

**Scope audit (Audit SRS M2 Revisi 5, 28 November 2026):** profil chatbot masih membaca angkatan, semester, kampus, PA dari metadata M1 `students`; dashboard/halaman akademik memakai `m2_registrations`; penugasan PA izin memakai `private.m2_permission_advisors`. Jangan simpulkan angkatan dari nomor NIM atau menyamakan PA biodata dengan PA yang berwenang.

## Patch (hanya yang berubah)

1. `lib/features/chatbot/campus_chat_repository.dart` — profil mahasiswa melakukan satu RPC baca-saja `m2_chat_profile_context` untuk konteks M2 resmi. Tidak memanggil `m2_snapshot`, `m2_command`, atau menulis data.
2. `lib/features/chatbot/campus_chat_answers.dart` — menampilkan sumber/label periode, angkatan/semester/kampus registrasi M2, dan PA penugasan izin. PA biodata M1 ditampilkan sebagai konteks berbeda bila tidak cocok. Bila tidak ada registrasi M2, tidak mengarang nilai.
3. `test/siakad_chat_test.dart` — regresi profil M1 kosong/berbeda, tanpa registrasi, isolasi staf, serta RPC read-only.
4. `tool/f5_chat_profile_context.sql` — TEMPLATE migrasi SQL baru; **JANGAN** salin langsung ke root migrations tanpa `migration new`.
5. `tool/f5_chat_profile_cloud_audit.sql` — audit SQL baca-saja setelah deployment.

## Instalasi file

Ekstrak dan salin hanya file di atas ke root `campus_app`. Jika repo lokal sudah memiliki perubahan baru pada tiga file Dart, **review diff terlebih dahulu; jangan replace otomatis**. Patch disiapkan dari ZIP review 28 November pukul 12:49, bukan langsung dari workspace laptop saat ini.

## Pengujian yang pengguna jalankan

```powershell
flutter analyze
flutter test test/siakad_chat_test.dart
```

Kriteria: analyzer 0 issue; seluruh tes chatbot termasuk 3 tes F-05 PASS. Jika ada kegagalan, hentikan sebelum Cloud.

## Migrasi Cloud — hanya setelah tes PASS

```powershell
npx supabase migration new f5_chat_profile_context
```

Salin **isi** `tool/f5_chat_profile_context.sql` ke file migrasi yang baru dibuat. Pastikan timestamp migrasi lebih besar dari `20261128150000` (F-04) dan **jangan ada migrasi lain yang pending**.

```powershell
npx supabase db push --remote --dry-run
```

Kirim screenshot dry-run dan pemeriksaan isi untuk persetujuan sebelum `npx supabase db push --remote` sungguhan. Sesudah itu audit dari SQL Editor menggunakan `tool/f5_chat_profile_cloud_audit.sql`, lalu cek secara read-only melalui sesi user Dante.

## Penerimaan F-05

- Identitas dasar memakai profil `profiles` + `students` M1.
- Konteks semester, angkatan dan kampus aktif memakai registrasi M2.
- PA penanggung jawab izin bersumber dari penugasan periode yang aktif, bukan `students.advisor_name`.
- Tidak memproses permintaan milik mahasiswa lain, tidak ada akses anonim, data RLS/privasi tidak dilonggarkan.
- Status sumber + waktu baca WIB tetap muncul; KHS/IPK/IPS/presensi yang belum ada tidak ditebak.
- Semua hasil terminal PASS + migrasi Cloud dan verifikasi otorisasi; manual user flows tetap Planning 8.

**F-06 tidak otomatis dimulai oleh patch ini; `project_progress.md` belum diubah.**
