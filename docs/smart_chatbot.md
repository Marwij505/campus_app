# Smart Chatbot SIAKAD — Panduan Aktif M2, SRS Revisi 5

> **Dokumen aktif F-06, 28 November 2026.** Chatbot yang dipakai dalam sesi login Supabase adalah **chatbot deterministik, internal SIAKAD, read-only**; **tidak memerlukan Ollama** untuk jawaban akademik. Lihat [panduan operasional utama](m2_rev5_operasional_aktif.md). Riwayat chatbot hibrida lama disimpan utuh di [arsip](history/smart_chatbot_local_legacy.md).

## Cara menggunakan

1. Login memakai akun demo yang diprovisikan pada **Supabase Authentication**. Bukalah chatbot dari menu atau tombol chat yang muncul pada dashboard.
2. Ketik `jadwal`, `KRS saya`, `tagihan saya`, `profil saya`, `status izin saya`, `kurikulum`, atau `ekivalensi saya`.
3. Ketika mengetik `jadwal`, pilih **Jadwal hari ini**, **Jadwal mingguan**, **Jadwal bulanan**, atau **Jadwal UTS/UAS**. Tombol memuat ulang data sesuai kategori dan sesi saat itu; pilihan sebelumnya tidak dipakai sebagai jawaban permanen.
4. Data yang tidak tersedia akan diberi keterangan, bukan diisi dengan angka rekaan. Untuk mengajukan izin, membayar simulasi, atau mengubah KRS gunakan halaman fitur terkait, **bukan** chat.

## Sumber, keamanan, dan batasan

- Implementasi: `lib/main.dart` menghubungkan `SupabaseCampusChatRepository` pada sesi nyata; `lib/features/chatbot/chat_controller.dart` default `siakadOnly`; `campus_chat_answers.dart` menangani pertanyaan/pilihan dengan respons terstruktur. Jalur legacy hanya aktif untuk fixture/opsi eksplisit lama.
- Repositori hanya menggunakan API SELECT/RPC **baca-saja** dengan guard sesi/identitas (`AccountOperation`), seperti `m2_schedule`, `m2_chat_profile_context`, `m2_permission_inbox`, dan katalog referensi. **Tidak memanggil `m2_snapshot` untuk chat**, karena RPC tersebut dapat merekonsiliasi status akademik.
- Saat menjawab profil, **nama/NIM/prodi** berasal dari data profil M1; **angkatan/semester/kampus akademik** berasal dari registrasi M2; **PA untuk keputusan izin** berasal dari penugasan periode yang berlaku. Perbedaan metadata profil M1 dan penugasan PA dijelaskan alih-alih ditebak.
- Hak akses aktual ditentukan server (sesi, penugasan, RLS/RPC), bukan label tombol atau kata kunci. Pengguna tidak dapat menulis data, memerintahkan chat menyetujui izin, meminta password/akun lain, atau meminta jawaban di luar SIAKAD yang tidak ada sumbernya.
- Jawaban diberi label sumber dan waktu baca WIB. KHS/IPK/IPS/presensi resmi tanpa sumber dinyatakan **belum tersedia**; realisasi jadwal tidak sama dengan hadir; katalog mata kuliah bukan otomatis ekivalensi individual.
- Data chat sesi dan respons terlambat harus diuji lagi pada pergantian akun, logout dan kedaluwarsa dalam Planning 8. Ini bukan sertifikasi bebas kebocoran hanya karena fixture lulus.

## Lampiran, izin, dan AI lokal lama

- **Chat aktif tidak menerima/membaca lampiran untuk menjawab SIAKAD**. File izin dipilih/diunggah melalui **Izin Online Cloud**, opsional, maksimal 3 aktif, **512 KiB per file**, lewat gateway privat. Lihat [izin aktif](izin_online.md).
- Batas **5 MB** yang muncul pada `chat_models.dart`, `draft_page.dart`, atau `leave_widgets.dart` adalah bagian **jalur draf/izin lokal lama**, bukan ukuran maksimum bukti Surat Izin Cloud.
- `ollama_service.dart`, `draft_editor.dart`, dan [panduan autostart Ollama](local_ai_autostart.md) tetap ada untuk jejak versi terdahulu atau penyuntingan opsional, tetapi **bukan** mesin jawaban Smart Chatbot SIAKAD aktif. Terminal proyek Windows mungkin memiliki pengait startup terpisah; gunakan `$env:CAMPUS_SKIP_AI = '1'` untuk melewati persiapan AI ketika relevan.

## Pengujian terarah (bukan penerimaan final)

```powershell
flutter analyze
flutter test test/siakad_chat_test.dart
```

Baseline F-05 sebelumnya dilaporkan **22 tes chatbot PASS** dan `flutter analyze` tidak menemukan masalah. Migrasi Cloud `20261128160000_f5_chat_profile_context` sudah tercatat; peran `anon` tidak dapat mengeksekusi RPC konteks profil. Pengujian live semua akun dan perangkat tetap pending Planning 8. Baca [catatan F-05](f5_chat_profile_context.md).
