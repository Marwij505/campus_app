# D26-M1, Hasil Tahap A (dokumentasi dan manifest)

Tanggal: 11 Desember 2026. Branch wajib saat eksekusi: `marcell-works`.

## Perubahan lokal

- `USERS.md`: dipertahankan dan, bila sebelumnya terhapus, dipulihkan dari Git HEAD. Isi akun dan password **tidak dimodifikasi** oleh Tahap A.
- `.gitignore`: entri `USERS.md` dihapus. Pengecualian lama yang membuat file demo hilang dari repository dibatalkan.
- `users-sanitization.md`: dihapus hanya apabila benar-benar kosong.
- `docs/d26_m1_stage4_handover.md`: klaim placeholder yang salah dikoreksi, dengan addendum berdasarkan hasil Stage4.
- `docs/d26_m1_decisions.md`: ditambah keputusan preserve demo users dan rationale namespace notifikasi.
- `patch_manifest_final_20261211.json`: checksum dan ukuran sumber dihitung kembali saat eksekusi, **20 file** dalam indeks patch konsolidasi.

## Bukti yang tidak diklaim

- Tidak ada password yang diganti, dibuktikan nonaktif, atau disanitasi. Ini merupakan dokumentasi simulasi dengan risiko kredensial aktif/publik yang disadari.
- Hash akurat **bukan** bukti bahwa sistem aman, bukan eksekusi Flutter, dan bukan hasil tes koneksi database.
- Flutter Analyze 0 issues, 418/418 test, 3 build, dan 27 migrasi adalah bukti yang dilaporkan sebelumnya. Tahap A tidak menjalankan ulang semuanya.
- Kebutuhan pengujian F02 dan deviasi namespace BR-12 masih menunggu pembuktian/keputusan SRS.
- Pengujian manual aplikasi tetap DEFERRED.

Tidak ada commit, push, deploy, mutasi Cloud, atau reset akun yang dilakukan.
