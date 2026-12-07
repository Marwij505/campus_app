# Dashboard Keuangan UKT (simulasi lokal)

Dashboard admin untuk staf keuangan. Seluruh data berada di memori proses aplikasi:
tidak terhubung ke bank, database, atau sistem akademik, dan hilang saat refresh/restart.

## Akun

| Kode | Password | Peran |
| --- | --- | --- |
| `KEU001` | `123456` | Staf keuangan |
| `KEU002` | `123456` | Staf keuangan kedua |

Dua akun disediakan karena pencatat dan pemverifikasi harus orang berbeda.

## Menu

1. **Ringkasan**: total tagihan, terverifikasi, sisa, lewat tempo, tingkat pembayaran, dan antrean tindakan.
2. **Tagihan UKT**: cari/filter tagihan, buat tagihan, buka rincian, catat pembayaran, ajukan keringanan.
3. **Verifikasi Pembayaran**: setujui atau tolak pembayaran yang sudah dicatat.
4. **Cicilan & Penundaan**: catat pengajuan dari surat permohonan, lalu setujui atau tolak.
5. **Rekap & Laporan**: sebaran status, rekap per program studi, salin CSV.

## Mencoba alur

1. Login `KEU001`, buka **Ringkasan**, pilih **Muat data simulasi**.
2. Buka **Tagihan UKT**, pilih satu tagihan, **Catat pembayaran**. Pembayaran berstatus menunggu verifikasi dan belum mengurangi sisa.
3. Di **Verifikasi Pembayaran**, tombol Verifikasi untuk catatan Anda sendiri nonaktif.
4. Keluar, login `KEU002`, verifikasi pembayaran tersebut. Status tagihan berubah menjadi Lunas.
5. Coba catat pembayaran sebagian: ditolak sampai cicilan tagihan itu disetujui di menu **Cicilan & Penundaan** oleh akun lain.

## Aturan yang diterapkan

- Nominal dalam rupiah bulat (`int`), tanpa pecahan.
- Satu mahasiswa hanya punya satu tagihan per periode.
- Pembayaran tidak boleh melebihi sisa; nomor referensi bank wajib untuk non-tunai dan tidak boleh dipakai dua kali (kecuali pembayaran sebelumnya ditolak).
- Pembayaran sebagian hanya diterima jika cicilan tagihan itu sudah disetujui.
- Pencatat tidak dapat memverifikasi pembayarannya atau memutuskan pengajuannya sendiri. Menolak (membatalkan) catatan sendiri diperbolehkan.
- Penundaan yang disetujui memindahkan jatuh tempo; jatuh tempo berlaku sampai akhir harinya.
- Sisa dan status hanya menghitung pembayaran **terverifikasi**.

## Batasan

- Belum ada sisi mahasiswa (melihat tagihan, mengunggah bukti, Virtual Account nyata).
- Aturan di atas hanya dijalankan di klien; backend wajib mengulang pemeriksaan sesi, peran, dan aturan ini di server.
- Daftar program studi ada di `financePrograms` (`finance_widgets.dart`); sesuaikan dengan data akademik.
