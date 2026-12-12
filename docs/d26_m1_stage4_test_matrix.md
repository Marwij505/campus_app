# Matriks Bukti Wajib R05 (manual UI tetap DEFERRED)

| Gate | Target pengujian otomatis | Status paket |
|---|---|---|
| R01 | draf stale 1 -> 2; worklist revisi 2; preview + refresh tampil | Test ditambahkan, belum dieksekusi |
| R02 | 42501/PT409/22023 PGRST202 vs timeout/5xx/lost response | Unit ditambahkan, belum dieksekusi |
| R03 | preview >50 added/removed, no skip/duplicate, cursor change PT409 | API fixture belum dieksekusi |
| R03 | PA/BAP 51+ final targets, detail >50, scope denial | API fixture belum dieksekusi |
| R04 | worklist review true/false, status new/draft/final | Backend/UI patch, belum dieksekusi |
| R04 | chat own_history/own_detail scoped, ambiguous course/meeting | Intent test ditambahkan, API belum dieksekusi |
| A02 | approved A->A, review event no status change, whole roster notice | NOT VERIFIED |
| A03 | cancel/unpublish/revise, snapshot masking, late izin | NOT VERIFIED |
| A04 | oracle H=3/I=1, coverage after changed KRS | NOT VERIFIED |
| A06/A07 | positive PA/BAP final detail and recipient-bound notice resolver | NOT VERIFIED |
| A10 | independent 2 writers same version, same-key race | NOT VERIFIED |
| A10 | independent revoke/login expiry/assignment/event/KRS writer interleave | NOT VERIFIED |
| NFR | read-only zero domain delta, fresh/upgrade, preservation fingerprint | NOT VERIFIED |
| Widgets | 320/390/820/1280 and text scale 2, pending/timeout/layout | Partial test added, not executed |

### Concurrency gate

Gunakan **dua koneksi PostgreSQL terpisah** dengan identitas sesi simulasi yang
sah, dan transaksi pendek pada lingkungan staging berdata dummy. Jangan memakai
satu koneksi SQL Editor atau 2 `SAVEPOINT` pada koneksi yang sama untuk
mengklaim race. Catat backend PID, waktu eksekusi, isi masing-masing respons,
versi, jumlah receipts, records, notices dan audit sebelum/sesudah. Ulangi
skenario dengan `pg_sleep`/barrier terarah (staging saja), untuk dua write
same-version, replay same-key, revocation role/sesi, perubahan KRS dan revisi
event. Satu harus menang atau kedua gagal secara aman; **tidak ada last-write-wins**
dan tidak ada dua receipt committed untuk key sama.

### Cloud release checklist

- Review migration diff dan backup.
- `npx --yes supabase@3.6.0 migration list --remote`
- `npx --yes supabase@3.6.0 db push --dry-run --remote`
- Deploy hanya setelah sesuai dan telah disetujui.
- Seluruh test CLI dan evidence screenshot disimpan pada checkpoint baru.
- Audit ulang SRS setelah bukti, bukan hanya jumlah test.
