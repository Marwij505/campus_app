# D26-M1-CP1 — Verifikasi, traceability dan handover

Baseline 5 Desember; penutupan 9 Desember 2026 WIB. **CP1 CLOSED — CONTRACT FROZEN**. Hasil resmi terbaru ada di §8. Instruksi final pemilik mengizinkan pemeriksaan terminal dan SELECT Cloud oleh agen, perbaikan .gitignore/dokumentasi/skrip serta closure kontrak dengan pengecualian teknis eksplisit. Tidak ada test aplikasi/build, active probe, migrasi, perubahan Cloud, deploy, commit atau push. Penulisan dokumen bukan PASS untuk FR/AC fitur.

## 1. Gate awal CP1 — riwayat, digantikan kebijakan final §8

| ID | Kriteria CP1 | Bukti saat ini | Penutupan |
| --- | --- | --- | --- |
| CP1-V01 | Source/branch/dirty tree dan delta terkunci | HEAD, dua perubahan awal, manifest, tujuh hash roadmap cocok; delta AGP/sanitasi terklasifikasi | Verifikasi ulang identitas source oleh pengguna |
| CP1-V02 | Scope lengkap 22 FR/9 NFR/31 AC tanpa kehilangan | Tabel SRS dan RTM berikut disalin dari roadmap; DEC memperjelas perilaku | Review kelengkapan/kontradiksi oleh pengguna |
| CP1-V03 | Tidak ada ambiguity inti roster/izin/rumus/role | BR-01–14, DEC-01–16, schema/RPC/state/error/locking/cursor | Verifikasi kontrak; bukan tes implementasi |
| CP1-V04 | Target dan baseline backend diketahui | Project discovery; 23 ledger nama/versi; counts/GRANT/RLS/assignment read-only | Metadata tersedia; bukan PASS RLS caller |
| CP1-V05 | Fixture dan rencana bukti layak | Inventaris §2 dan T01–T27; fixture A/B dan dua koneksi belum tersedia | Pengguna menerima rencana isolasi; pembuatan fixture hanya nanti dengan izin |
| CP1-V06 | Batas November dan sumber SRS dipertahankan | Rev4 tersedia dengan nama lain; Rev5 lewat audit final; November tetap pending acceptance | Konfirmasi sumber proxy Rev5 atau lengkapi dokumen jika berbeda |
| CP1-V07 | Diff agen hanya dokumentasi/verifikasi, tanpa secret | Empat dokumen d26_m1, dua skrip dan update progress; cache pengguna dipertahankan | Bukti mekanis 5 Desember sudah diterima; review isi baru dan delta mitigasi V08 pengguna secara terpisah |
| CP1-V08 | Bukti mitigasi historis dan pengecualian risiko eksplisit | E09 membuktikan untrack/ignore saat itu; pemilik kemudian sengaja menghapus ignore dan memasukkannya ke penundaan risiko sesuai §6 | Tidak mengklaim ignore saat ini efektif atau keamanan PASS. Batas review/Strix dan gate lain masih perlu diselesaikan |

**Kebijakan final berlaku:** CP1 boleh CLOSED pada lingkup kontrak setelah audit dokumentasi, pemeriksaan tersedia dan perbaikan Git selesai, dengan PASS/FAIL/DEFERRED dilaporkan akurat. Pengecualian bukan bukti kelulusan teknis. Tes fitur attendance T01/T13/T24/T27 pada CP1 berupa pembekuan desain; tidak menuntut endpoint yang belum dibuat lulus tes. Komponen runtime T-ID tetap NOT EXECUTED sampai checkpoint implementasinya. Tidak menutup seluruh milestone atau November ketika CP1 CLOSED.

Tidak ada blocker untuk menulis/meninjau dokumen CP1. Masih ada gerbang verifikasi pengguna dan batas sumber/tool yang eksplisit. Risiko secret memblokir distribusi source, bukan alasan untuk mengubah password/history tanpa otorisasi.

## 2. Fixture dan bukti yang disiapkan untuk checkpoint berikutnya

| Fixture / bukti | Ada sekarang | Rencana / batas |
| --- | --- | --- |
| Dante dan tujuh kelas | Cloud 1 mahasiswa, KRS approved 7/19, tujuh pengampu | Hanya baseline protected; tidak dijadikan target mutasi negatif/backfill |
| PA/BAP assigned | Satu PA dan monitor aktif; profile sesuai | Role metadata tersedia; kredensial/caller session tidak dikumpulkan |
| Mahasiswa A/B, dua kelas, PA/BAP beda scope | Tidak lengkap di Cloud (mahasiswa B belum ada) | CP2 fixture ephemeral lokal; CP3 perlu rencana dan izin Cloud fixture terpisah sebelum dibuat |
| Roster 51+ dan dua event meeting sama | Belum tersedia sebagai fixture attendance | Uji batch/page, duplicate IDs, last page, no-loss, type slot fallback; bukan menambah 51 akun operasional |
| Izin approved/pending/reject/wrong owner/event | Cloud permission_requests=0 | Fixture lokal/integrasi terisolasi; tidak membuat keputusan izin Dante untuk memenuhi tes |
| Waktu start/end, future/cancel/unpublished | Jadwal existing ada; fixture clock belum disiapkan | Controlled clock hanya fixture, bukan demo_now operasional atau client input |
| Dua koneksi PostgreSQL/HTTP Auth | Belum dibuktikan siap | Race nyata CP3/CP8; PGlite single connection tidak cukup |
| Harness lokal existing | tool/m2_permission_sql_test.ts, f4_instructor_sql_test.ts dan suite Flutter relevan | Reuse pola, buat test attendance pada CP2+; jangan mengklaim file usulan sudah tersedia |
| Raw-table/IDOR/expired/revoked caller | Metadata administrator tersedia | Role JWT nyata, anon, invalid session, cross-student/class/program/campus; hanya scope lingkungan yang diotorisasi |
| Baseline before/after | Counts dan fingerprint terbatas CP1 tersedia | Sebelum apply, fingerprint UUID/profile/registration/KRS/items/payments/allocations/assignments/izin/events/clock pada fixture dan data protected; output hash/count saja |

Setiap bukti mencatat source HEAD+dirty manifest, command/exit code, role/capacity tanpa secret, target, fixture, WIB, expected/actual, hasil, log aman, cleanup/retensi. Tidak menaruh password/JWT/token dalam command yang dibagikan atau repo. Pembuatan akun, fixture persisten dan probe mutasi memerlukan otorisasi berikutnya.

Oracle kontrak untuk T13 (rancangan, **belum dijalankan**):

| Skenario | Expected |
| --- | --- |
| Tidak ada final; enam sesi elapsed | H/I/S/A=0, D=0, hadir=null; coverage=0/6, bukan enam Alpa |
| H=3,I=1, enam sesi elapsed | D=4, hadir=75%; coverage=4/6; dua sesi nonfinal tidak masuk D |
| H=3,A=1 lalu A mendapat approved izin baru | D=3, hadir=100% dari tiga final efektif; satu needs_review terpisah, bukan kehadiran semester 100% |
| Koreksi A→I pada contoh sebelumnya | D=4, hadir=75%; review selesai dan satu notice koreksi untuk peserta terdampak |
| Pengampu mempertahankan A dengan alasan dan acknowledgement izin | D=4, hadir=75%; approved permission yang sama tidak memunculkan review berulang |
| Event berubah revision setelah final | Seluruh record sesi keluar agregat efektif sampai explicit event review; status stored/audit tetap ada |
| Event unpublished/cancelled | Tidak dihitung; histori snapshot minimal saja, tidak mengeluarkan detail event unpublished terbaru |
| Dua event dengan meeting number sama | Dua unit sesi berdasarkan event ID; label waktu membedakan, tidak merge menjadi satu |
| Mahasiswa baru masuk tanpa snapshot sesi lama | Eligibility historis unknown; tidak menanam A/H atau mengklaim kewajiban hadir sebelum masuk |

Selain status attendance yang berubah, T08 wajib menguji interleaving dengan writer KRS M2, pencabutan assignment, perubahan event dan approval izin. T10/T11 menguji acknowledgement sebelum final, race approval setelah final, dan izin owner/event salah. T18 menguji login baru oleh user yang sama: receipt dari app session lama ditolak walaupun actor UUID sama.

## 3. Perintah CP1 untuk pengguna — read-only, tanpa test aplikasi

Jalankan dari root repository. Perintah berikut tidak menjalankan Flutter/Deno/SQL tests atau mengubah Cloud.

```powershell
Set-Location 'C:\Users\Marcell\Repositories\campus_app'
git branch --show-current
git rev-parse HEAD
git status --short
git diff --check
git diff --stat
git diff -- project_progress.md
git ls-files -- USERS.md '**/USERS.md'
git log -3 --format='%h %ci %s' -- USERS.md
```

Expected baseline 5 Desember: branch `marcell-works`, HEAD `934a96d2c62689f0b552ac42fec3281cb0dd092d`; dua perubahan awal tetap ada; perubahan agen hanya empat file `docs/d26_m1_*.md`, dua skrip dokumentasi `docs/d26_m1_cp1_readonly.ps1`/`.sql`, dan `project_progress.md`. `git diff --check` tidak mengeluarkan error. **git diff tidak menampilkan isi file untracked**; baca dokumen dan skrip baru secara terpisah. Output `USERS.md`/history pada bukti 5 Desember **tidak kosong**: itu temuan sanitasi, bukan PASS V08. Kondisi sesudah mitigasi mengikuti §6 V08; history tidak otomatis hilang. Jangan menjalankan `git show HEAD:USERS.md` atau membagikan isinya. Tidak perlu mengulang perintah §3 yang sudah memiliki bukti sesuai §7.

Pemeriksaan jumlah ID spesifikasi/RTM (hanya membaca dokumen):

```powershell
$cp1Srs = Get-Content -Raw 'docs/d26_m1_srs.md'
$cp1Rtm = Get-Content -Raw 'docs/d26_m1_verification.md'
$cp1Fr = [regex]::Matches($cp1Srs, '(?m)^\| D26-M1-FR-\d{3} —')
$cp1Nfr = [regex]::Matches($cp1Srs, '(?m)^\| D26-M1-NFR-\d{3} —')
$cp1Ac = [regex]::Matches($cp1Srs, 'D26-M1-AC-\d{3}:') | ForEach-Object Value | Sort-Object -Unique
$cp1TraceRows = [regex]::Matches($cp1Rtm, '(?m)^\| D26-M1-(?:FR|NFR)-\d{3} \|')
[pscustomobject]@{ FR=$cp1Fr.Count; NFR=$cp1Nfr.Count; AC=$cp1Ac.Count; RTM=$cp1TraceRows.Count }
Get-FileHash -Algorithm SHA256 'pubspec.yaml','pubspec.lock','lib/main.dart','lib/features/academic/academic_repository.dart','lib/features/chatbot/campus_chat_answers.dart','lib/features/chatbot/campus_chat_repository.dart'
```

Expected: FR=22, NFR=9, AC=31, RTM=31; enam hash cocok manifest keputusan. Hash progress berubah karena update CP1 yang memang diotorisasi. Hitungan ID tidak menggantikan review semantik setiap BR/DEC/AC.

Opsional untuk mengikat toolchain aktual, pengguna dapat menjalankan `flutter --version` dan `java -version`. Tidak perlu analyze/full suite/build pada perubahan dokumentasi ini. Flutter 3.50.1 adalah laporan baseline November, bukan hasil command baru CP1. Jangan upgrade SDK untuk menyamakan angka tanpa diagnosis.

## 4. SQL baca-saja opsional untuk verifikasi ulang pengguna

Target SQL Editor harus `campus-app / taqmosufhapstehgeonz`. Tidak ada RPC aplikasi, DDL, DML, fixture, role impersonation atau function side effect dalam query ini.

```sql
select version, name
from supabase_migrations.schema_migrations
order by version;

select k.period_id, k.status, count(*) as items, sum(c.credits) as credits,
       count(distinct i.instructor_id) as assigned_instructors
from public.m2_krs k
join public.m2_krs_items ki using (user_id, period_id)
join public.m2_offerings o on o.id = ki.offering_id
join public.m2_courses c on c.code = o.course_code
left join private.m2_permission_instructors i
  on i.offering_id = o.id and i.active
group by k.period_id, k.status;

select n.nspname as schema_name, c.relname as table_name, c.relrowsecurity as rls
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname in ('public','private') and c.relkind = 'r'
  and (c.relname like '%attendance%' or c.relname like '%presensi%');
```

Expected baseline CP1: 23 migrasi sampai F5; approved 2026-1 =7/19 dengan 7 pengampu; query nama tabel attendance/presensi kosong. Perbedaan dari perubahan pihak lain harus diaudit, bukan diperbaiki dengan reset/repair. SELECT administrator tetap bukan tes akses Auth mahasiswa.

## 5. Rancangan tes dan RTM lengkap

Tabel berikut mempertahankan ID, checkpoint, AC dan test plan H.2–H.3 roadmap. Status **NOT EXECUTED** berlaku untuk semua tes fitur; baris metadata/static CP1 dilaporkan secara terpisah pada §1. Tidak ada file test attendance dibuat dalam CP1.

### H.2 Katalog pemeriksaan teknis yang direncanakan

| ID | Target | Alat/level | Expected teknis |
| --- | --- | --- | --- |
| D26-M1-T01 | Migration baseline | PGlite/PostgreSQL lokal | Fresh install + upgrade baseline M1/M2 tanpa backfill presensi; constraint/index/grant benar. |
| D26-M1-T02 | Session dan role | SQL lokal + HTTP caller | Anon, invalid/revoked/expired/disabled serta setiap role; recheck sesi sebelum replay receipt. |
| D26-M1-T03 | Eligibility event | SQL + RPC | Class vs UTS/UAS, published future, cancelled, wrong offering, starts/ends server boundary. |
| D26-M1-T04 | Roster dan batch | SQL + API | Approved KRS only, snapshot roster, late enrollment/change conflict, >50 rows dan dua slot. |
| D26-M1-T05 | Draft records | SQL + repository | H/I/S/A/null, input enum/ID palsu, mahasiswa tidak menulis. |
| D26-M1-T06 | Publish atomik | PostgreSQL | Ends_at boundary, confirm_held, seluruh roster eksplisit, forced failure rollback record/audit/notification. |
| D26-M1-T07 | Idempotency | SQL + HTTP caller | Same key/same payload, same key/different payload, lost response/retry, actor dan session scope. |
| D26-M1-T08 | Concurrency dan versi | Dua koneksi PostgreSQL nyata/HTTP caller | Dua save/final/correction dengan versi sama → satu hasil sah, lainnya konflik; PGlite saja belum cukup. |
| D26-M1-T09 | Correction dan audit | SQL + RPC | Alasan 2/3/500/501, actor, versions, before/after dan notifikasi tepat. |
| D26-M1-T10 | Approved izin matching | SQL + integration | Same student+event approved required; pending/reject/wrong owner/wrong slot ditolak; no raw file copies. |
| D26-M1-T11 | Izin datang kemudian | Integration | Approved setelah final Alpa → review, bukan otomatis I/H; Hadir tetap faktual; tidak mutasi keputusan izin. |
| D26-M1-T12 | Schedule drift | SQL + read-only RPC | Revisi/cancel/unpublish sesudah final → status efektif/coverage berubah tanpa write dan tidak bocor publikasi. |
| D26-M1-T13 | Aggregate truth | SQL + model/widget | H/I/S/A count, denominator 0=null, review/unknown excluded, coverage terpisah, filter periode/slot. |
| D26-M1-T14 | Ownership dan raw tables | SQL policies + HTTP JWT caller | A/B/anon, IDOR, private table denial, draft roster/audit/receipt tak bocor ke mahasiswa. |
| D26-M1-T15 | PA BAP dan pengampu | SQL + HTTP caller | Penugasan berubah/inactive, cross-class/student/program/campus, role finance tidak menjadi presensi write. |
| D26-M1-T16 | Read-only side effects | SQL snapshots + API | Domain record/audit/read_at tidak berubah akibat read/monitor/chat; isolasi background writers. |
| D26-M1-T17 | Repository dan transport | Dart unit | Timeout, missing backend, invalid response, retry same key, period/role filters dan typed errors. |
| D26-M1-T18 | Stale response | Dart/widget + HTTP session | Logout/account switch/expiry/revoke, termasuk load/detail notification/chat yang masih berjalan. |
| D26-M1-T19 | Role UI dan navigasi | Flutter widget | Pengampu editor vs student/PA/BAP read-only, menu terbuka, Back/cancel dan tombol busy. |
| D26-M1-T20 | Responsive states | Flutter widget | 320/390/820/1280 + teks 200%, loading/unknown/empty/error/retry/review, controls reachable. |
| D26-M1-T21 | Chat presensi | Dart/widget + read-only API | Own final-effective data, filters/source/WIB, no hallucination/side effects, staff fallback, injection/account boundary. |
| D26-M1-T22 | Notifikasi | SQL + widget/API | Satu key per penerima/versi, lookup tujuan typed, ownership/read_at, generic body, F-02 guard tetap. |
| D26-M1-T23 | Cloud technical probe | Automated HTTP + metadata | Endpoint target benar, schema/body/grant sesuai, mutation fixture → read own → forbidden role/cross user, two connections; credentials private. |
| D26-M1-T24 | Preserve dan sanitasi | Read-only baseline + package scan | Dante 7/19/mapping/payment/UUID/izin/clock sebelum-sesudah; cleanup allowlist; no USERS.md/secret di paket. |
| D26-M1-T25 | Compile dan release check | Flutter CLI/CI | Analyze, format-check tanpa rewrite, automated regression terkait sekali pada baseline final, APK debug/release dan web release; hashes. |
| D26-M1-T26 | Query bounds | PostgreSQL/transport tests | Cursor deterministik, filter server, page/batch 50, >50 dataset, indeks/EXPLAIN pada fixture; bukan SLA ms baru. |
| D26-M1-T27 | Traceability dan handover | Document/schema review | 31 requirement terhubung CP/AC/test/evidence; baseline/manual debt/known risk tertulis; implementasi baru belum berjalan. |

Semua T-ID adalah **rancangan, bukan hasil PASS**. Pada CP2, case multi-level diperiksa pada level lokal; bagian caller Cloud dan dua koneksi nyata menjadi gerbang CP3/CP8. Jangan menandai seluruh T-ID PASS hanya dari subtes lokal. Tes data negatif memakai fixture terisolasi, bukan mencoba mutasi terlarang terhadap data utama. Bila HTTP harness/mahasiswa kedua/dua koneksi belum tersedia, siapkan prasyarat di CP1–3; jangan menganggapnya opsional saat menutup implementation complete.

### H.3 Traceability requirement → checkpoint → test

| Requirement | Checkpoint utama/terkait | AC | Test IDs | Bukti yang belum dikumpulkan |
| --- | --- | --- | --- | --- |
| D26-M1-FR-001 | D26-M1-CP1, D26-M1-CP2, D26-M1-CP3 | D26-M1-AC-001 | D26-M1-T02, D26-M1-T14, D26-M1-T15 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-002 | D26-M1-CP1, D26-M1-CP2 | D26-M1-AC-002 | D26-M1-T03, D26-M1-T06 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-003 | D26-M1-CP2, D26-M1-CP3 | D26-M1-AC-003 | D26-M1-T04, D26-M1-T05 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-004 | D26-M1-CP2, D26-M1-CP4 | D26-M1-AC-004 | D26-M1-T05, D26-M1-T19 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-005 | D26-M1-CP2, D26-M1-CP4 | D26-M1-AC-005 | D26-M1-T06, D26-M1-T07, D26-M1-T22 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-006 | D26-M1-CP2, D26-M1-CP6 | D26-M1-AC-006 | D26-M1-T08, D26-M1-T09, D26-M1-T22 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-007 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP6 | D26-M1-AC-007 | D26-M1-T10, D26-M1-T11, D26-M1-T16 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-008 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP6 | D26-M1-AC-008 | D26-M1-T03, D26-M1-T12, D26-M1-T16 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-009 | D26-M1-CP3, D26-M1-CP5 | D26-M1-AC-009 | D26-M1-T13, D26-M1-T14, D26-M1-T17, D26-M1-T20 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-010 | D26-M1-CP1, D26-M1-CP3, D26-M1-CP5 | D26-M1-AC-010 | D26-M1-T13, D26-M1-T16 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-011 | D26-M1-CP3, D26-M1-CP5 | D26-M1-AC-011 | D26-M1-T02, D26-M1-T15, D26-M1-T19 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-012 | D26-M1-CP3, D26-M1-CP5 | D26-M1-AC-012 | D26-M1-T02, D26-M1-T15, D26-M1-T19 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-013 | D26-M1-CP4, D26-M1-CP5 | D26-M1-AC-013 | D26-M1-T17, D26-M1-T19, D26-M1-T20 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-014 | D26-M1-CP2, D26-M1-CP6 | D26-M1-AC-014 | D26-M1-T07, D26-M1-T18, D26-M1-T22 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-015 | D26-M1-CP3, D26-M1-CP4, D26-M1-CP6 | D26-M1-AC-015 | D26-M1-T03, D26-M1-T15, D26-M1-T19 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-016 | D26-M1-CP2, D26-M1-CP4, D26-M1-CP5, D26-M1-CP7 | D26-M1-AC-016 | D26-M1-T02, D26-M1-T18 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-017 | D26-M1-CP2, D26-M1-CP4, D26-M1-CP5 | D26-M1-AC-017 | D26-M1-T07, D26-M1-T17 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-018 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP8 | D26-M1-AC-018 | D26-M1-T07, D26-M1-T08, D26-M1-T23 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-019 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP6 | D26-M1-AC-019 | D26-M1-T06, D26-M1-T09, D26-M1-T14 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-020 | D26-M1-CP3, D26-M1-CP7 | D26-M1-AC-020 | D26-M1-T16, D26-M1-T18, D26-M1-T21 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-021 | D26-M1-CP1, D26-M1-CP5, D26-M1-CP7 | D26-M1-AC-021 | D26-M1-T13, D26-M1-T20, D26-M1-T21 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-FR-022 | D26-M1-CP1, D26-M1-CP2, D26-M1-CP8 | D26-M1-AC-022 | D26-M1-T01, D26-M1-T23, D26-M1-T24 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-001 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP8 | D26-M1-AC-023 | D26-M1-T02, D26-M1-T14, D26-M1-T15, D26-M1-T23 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-002 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP6, D26-M1-CP7, D26-M1-CP8 | D26-M1-AC-024 | D26-M1-T10, D26-M1-T14, D26-M1-T21, D26-M1-T24 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-003 | D26-M1-CP2, D26-M1-CP3, D26-M1-CP8 | D26-M1-AC-025 | D26-M1-T06, D26-M1-T07, D26-M1-T08, D26-M1-T23 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-004 | D26-M1-CP4, D26-M1-CP5, D26-M1-CP7, D26-M1-CP8 | D26-M1-AC-026 | D26-M1-T17, D26-M1-T19, D26-M1-T20, D26-M1-T25 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-005 | D26-M1-CP4, D26-M1-CP5, D26-M1-CP6, D26-M1-CP7 | D26-M1-AC-027 | D26-M1-T19, D26-M1-T20 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-006 | D26-M1-CP1, D26-M1-CP2, D26-M1-CP3, D26-M1-CP8 | D26-M1-AC-028 | D26-M1-T01, D26-M1-T23, D26-M1-T24 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-007 | D26-M1-CP3, D26-M1-CP5, D26-M1-CP7 | D26-M1-AC-029 | D26-M1-T12, D26-M1-T13, D26-M1-T16, D26-M1-T21 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-008 | D26-M1-CP1, D26-M1-CP2, D26-M1-CP3, D26-M1-CP5 | D26-M1-AC-030 | D26-M1-T04, D26-M1-T13, D26-M1-T26 | Source/Cloud/log aktual; NOT EXECUTED |
| D26-M1-NFR-009 | D26-M1-CP1, D26-M1-CP8 | D26-M1-AC-031 | D26-M1-T24, D26-M1-T25, D26-M1-T27 | Source/Cloud/log aktual; NOT EXECUTED |

## 6. Checklist operasional V01–V08 — prosedur awal dan riwayat keputusan

Bagian ini mempertahankan prosedur dan keputusan sebelum instruksi otomatisasi final. Ketentuan lama “pengguna harus menjalankan/mengonfirmasi” serta “semua PASS sebelum CLOSED” telah digantikan §8; tidak perlu mengulang bukti yang sah. Output skrip berlabel AWAITING_REVIEW merupakan evidence collector, bukan status checkpoint. FAIL berarti mismatch nyata; DEFERRED berarti batas eksplisit yang belum dibuktikan. Perubahan baseline sah direkonsiliasi, bukan di-reset agar cocok angka lama.

### V01 — Identitas source dan manifest

**Tujuan:** mengikat bukti ke checkout aktual dan memastikan source/Android/migrasi baseline tidak berubah.

Jalankan sekali; output juga mengumpulkan bagian V02/V07/V08 untuk ditinjau pada urutannya:

```powershell
Set-Location 'C:\Users\Marcell\Repositories\campus_app'
& .\docs\d26_m1_cp1_readonly.ps1
```

Skrip hanya membaca Git, dokumen dan hash; tidak membaca isi USERS.md, mengakses jaringan, menulis log/file, mengubah index atau menjalankan test/build. Jika execution policy memblokir, kirim pesan error; jangan mengubah policy global. Skrip belum dijalankan oleh agen.

**Expected:** branch marcell-works; HEAD `934a96d2c62689f0b552ac42fec3281cb0dd092d`; manifest_rows=37, compared=36, hash_problems kosong. Hash progress sengaja dikecualikan karena dokumen tersebut berubah pada CP1. Dua dirty path printing sudah ada sebelum CP1. Hash Android yang cocok mempertahankan AGP 9.1.1, Kotlin 2.4.0, Gradle root 9.3.1.

**Kirim:** objek output V01 beserta waktu eksekusi. **PASS:** identitas/hash cocok dan dirty tree terjelaskan. **FAIL:** source/migrasi/Android berubah tanpa rekonsiliasi, file hilang atau manifest tidak lengkap. Ini bukan hasil compile.

### V02 — Kelengkapan requirement dan traceability

**Tujuan:** memastikan semua requirement/AC/BR mempunyai ID lengkap dan RTM tidak terputus.

**Perintah:** gunakan output V02 dari skrip V01; tidak perlu menjalankan ulang. Baca SRS §3 dan RTM §5.

**Expected:** FR=22, NFR=9, AC=31, BR=14; seluruh missing/unexpected/duplicates kosong; rtm_rows=31; rtm_problems kosong. FR001–022 dipasangkan AC001–022, NFR001–009 dipasangkan AC023–031. Setiap baris RTM menunjuk CP dan T-ID relevan. Hitungan saja tidak membuktikan kesesuaian isi.

**Kirim:** objek V02 dan konfirmasi bahwa isi requirement/RTM sesuai roadmap yang disetujui, atau sebutkan ID yang berbeda. **PASS:** seluruh ID dan mapping lengkap, tidak ada scope wajib hilang/diubah. **FAIL:** ID hilang/duplikat/salah pasangan, requirement wajib dihapus atau klaim AC fitur PASS tanpa hasil eksekusi.

### V03 — Kontrak bisnis, akses dan integrasi

**Tujuan:** menyelesaikan review semantik sebelum schema dibuat. **Perintah:** tidak diperlukan; baca keputusan §4, schema/RPC §1–6 dan oracle §2 dokumen ini. Endpoint presensi belum ada, jangan mencoba command runtime.

Konfirmasi seluruh butir berikut, atau beri ID dan koreksinya:

| Butir | Expected |
| --- | --- |
| V03-a | Satu event class text-ID = satu sesi; published/noncancelled; starts/ends server; dua slot tidak digabung berdasarkan nomor pertemuan |
| V03-b | Roster dari approved KRS; snapshot/digest/version; preview+expected_roster_digest saat refresh; tidak memasukkan mahasiswa bebas |
| V03-c | H/I/S/A eksplisit, null Belum Dicatat; tanpa default Alpa/Hadir; S beralasan; mahasiswa tidak melihat draft |
| V03-d | Pengampu aktif per offering yang boleh draft/final/correct; role lecturer atau finance/validator saja tidak cukup |
| V03-e | Mahasiswa hanya own final/history; PA hanya advisee+period; BAP hanya program+campus assigned; PA/BAP tidak write |
| V03-f | Final setelah ends_at, confirm_held, roster lengkap; correction beralasan 3–500, version/receipt/audit atomik; roster final immutable |
| V03-g | Hadir%=100×H/(H+I+S+A) final efektif; D=0 null; coverage terpisah; unknown/review bukan Alpa; tidak ada gate ujian 75% |
| V03-h | I hanya approved owner+event yang sama; izin tidak auto-presensi; late-izin A perlu review/acknowledgement; H tidak otomatis dibatalkan |
| V03-i | Drift/cancel/unpublish tidak menghapus histori; detail unpublished baru tidak bocor; koreksi bertahap tidak mengakui late-izin peserta lain otomatis |
| V03-j | Notifikasi final/koreksi dideduplikasi recipient+session+version; lookup fresh own/period; read_at terpisah; resolver F-02 dipertahankan |
| V03-k | Chat own-data deterministik/baca murni, tanpa snapshot/command/sync; staff bukan pencarian mahasiswa bebas; session/generation guard dipertahankan |
| V03-l | Tiga tabel private, empat RPC guarded, page/batch50, transaksi dan replay aman; SHARE lock KRS pendek memiliki risiko contention/deadlock yang wajib diuji nanti |

**Kirim:** “V03-a sampai V03-l sesuai” setelah membaca, atau daftar butir yang perlu diperbaiki. Sertakan tinjauan penajaman preview roster dan correction batch pada review ini. **PASS:** seluruh butir konsisten dan keputusan penting dikonfirmasi. **FAIL:** scope silang/ambiguitas inti/kontradiksi November/rumus berbeda masih ada. Review kontrak tidak sama dengan tes keamanan runtime.

### V04 — Baseline Cloud dan metadata akses

**Tujuan:** memastikan target existing, ledger, roster/assignment dan kontrol metadata cocok.

```powershell
Get-Content -Raw .\docs\d26_m1_cp1_readonly.sql
```

Buka Supabase SQL Editor pada **campus-app / taqmosufhapstehgeonz**. Jalankan **enam blok SELECT di file tersebut satu per satu**, supaya semua tabel hasil tersimpan/terlihat. File memuat query lengkap tanpa substitusi token/password; bukan migration atau caller security probe. Jangan memilih proyek berdasarkan nama saja; cocokkan ref di URL Dashboard. Tidak perlu membagikan connection string.

**Expected:**

1. 23 version/name cocok 23 filename dalam manifest keputusan, dari student_profiles sampai F5; tidak ada migrasi Desember.
2. Auth/profiles=10/10; students=1; registrations=2; instructors/distinct=7/7; advisors/monitors=1/1; izin=0; invoice/alokasi=1/1, amount=17500000; equivalences/clock_overrides/attendance_tables=0.
3. KRS 2026-1 approved, items=7, credits=19, mapped_instructors=7.
4. Keempat angka invalid role/assignment/global-staff=0.
5. Tepat delapan tabel; RLS=true; anon_select=false; authenticated_write=false. authenticated_select=false untuk tiga assignment private dan m2_events; true untuk empat tabel lainnya.
6. Tepat sepuluh signature; anon_execute=false dan search_path kosong semuanya. Tiga wrapper public INVOKER. Private m2_now INVOKER; helper private lainnya DEFINER. authenticated_execute=false untuk private.m2_now dan private.m2_permission_context; true untuk delapan lainnya.

**Kirim:** enam hasil query, waktu dan project ref. Screenshot boleh; jangan menyertakan token/password. **PASS:** semua objek/angka/metadata cocok, atau delta sah sudah diaudit dan baseline direvisi dengan bukti. **FAIL:** proyek salah, ledger/assignment/grant berbeda tanpa penjelasan, objek hilang, atau schema presensi ternyata sudah dibuat. Metadata administrator tidak membuktikan RLS/IDOR HTTP; tes itu tetap CP3/CP8.

### V05 — Kesiapan rencana fixture dan pembuktian

**Tujuan:** memastikan tes wajib memiliki rencana yang bisa dilaksanakan tanpa merusak Dante. **Perintah:** tidak ada; jangan membuat akun/fixture sekarang. Tinjau inventaris §2 dan T01–T27.

**Expected:** A/B dan dua kelas/scope; roster51+; approved/pending/rejected/wrong-owner/event izin; batas starts/ends/cancel/unpublish; revoked/expired session; dua koneksi nyata; before/after fingerprints dan cleanup terisolasi telah direncanakan. Fixture lokal CP2, Cloud/probes CP3 dengan otorisasi dan eksekusi pengguna. PGlite tidak menggantikan race/caller nyata.

**Kirim:** konfirmasi rencana beserta kendala tool/akun/lingkungan yang diketahui. **PASS:** rencana lengkap, ketersediaan yang belum ada dicatat sebagai prasyarat checkpoint berikutnya. **FAIL:** bergantung pada backfill/mutasi Dante, melewatkan fixture negatif/race, atau mengklaim fixture/test sudah tersedia/PASS tanpa bukti. PASS V05 bukan izin membuat fixture Cloud.

### V06 — Kompatibilitas SRS dan status November

**Tujuan:** memastikan perluasan Desember tidak menutup kebutuhan November yang belum diterima. **Perintah:** tidak diperlukan; tinjau sumber keputusan §5 serta progress §R/§S.

**Expected:** M1 ACCEPTED WITH TEST EXCEPTIONS AT-006/008/044/057; M2 Planning1–7 selesai implementasi sesuai scope; F01–F06 CLOSED historis; F07/Planning8 PENDING; M2 belum ACCEPTED. KHS/IPK/presensi resmi tetap tidak dikarang. Rev4 tersedia dengan nama berbeda; batas Rev5 mandiri/ZIP tercatat.

**Kirim:** konfirmasi status November dan salah satu: (a) matriks audit final Rev5 + Rev4/source diterima sebagai basis review CP1 dengan batas tersebut; atau (b) referensi tambahan yang harus diperiksa. **PASS:** sumber disepakati secara terbatas dan status historis akurat. **FAIL:** kontradiksi requirement belum selesai, atau klaim audit Rev5 lengkap/November ACCEPTED tanpa bukti. Tanpa keputusan sumber, item tetap pending.

### V07 — Batas perubahan dan sanitasi dokumen CP1

**Tujuan:** membuktikan perubahan CP1 hanya artefak dokumentasi/verifikasi.

**Perintah:** gunakan objek V07 dari skrip; lihat diff progress berikut dan baca enam berkas baru langsung di editor:

```powershell
git diff HEAD -- project_progress.md
```

**Expected:** unexpected_paths kosong; tracked_document_whitespace_exit=0. Perubahan diizinkan: empat dokumen CP1, dua skrip read-only, progress; dua dirty path printing adalah perubahan awal pengguna. Source lib/android/supabase dan 23 hash migrasi tetap sesuai V01. Git diff tidak mencakup isi untracked: periksa dokumen/skrip baru langsung. Tidak ada password/token atau nilai rahasia dalam artefak CP1; skrip tidak menjalankan DDL/DML/RPC aplikasi/test/build.

**Kirim:** output V07, diff progress dan konfirmasi review enam file. Jangan sertakan USERS.md. **PASS:** diff berada dalam batas tersebut dan isi baru aman/akurat. **FAIL:** perubahan aplikasi/database/SDK, file tak terjelaskan, klaim lulus prematur, atau secret pada dokumen. PASS ini bukan klaim seluruh history/repo sanitized.

### V08 — Mitigasi kredensial, risiko residual dan gate penutupan

**Revisi gate, 9 Desember 2026:** instruksi finalisasi pengguna mewajibkan penanganan blocker keamanan. Aturan sebelumnya yang menerima pencatatan risiko saja diganti. Kontrak fitur presensi tidak berubah. Bukti USERS.md masih tracked adalah temuan FAIL, bukan expected PASS.

**Keputusan pemilik berikutnya, 9 Desember 2026 (E09):** pengguna telah menjalankan mitigasi lokal dan secara eksplisit meminta risiko publikasi/histori ditangani belakangan karena proyek simulasi. Mitigasi lokal PASS: salinan file ada, ls-files kosong, ignore efektif dan staged removal terlihat. Penanganan paparan/rotasi/histori/paket di bawah dicatat sebagai **DEFERRED BY OWNER**, menggantikan kewajiban menyelesaikan seluruh remediasi residual sebelum closure CP1 pada revisi sebelumnya. Ini pengecualian scope yang diminta pemilik, bukan klaim bahwa password dummy/nonaktif, GitHub privat, histori bersih atau distribusi aman. Status paparan dan validitas kredensial belum terbukti. Tidak membatalkan untrack/ignore dan tidak melakukan publish/commit/push dalam tugas CP1. Instruksi penanganan residual tetap tersedia untuk tindak lanjut pemilik; tidak perlu mengulang perintah lokal yang sudah dibuktikan.

**Tujuan:** membuktikan mitigasi tanpa membaca/mencetak password atau menghapus salinan lokal. Agen hanya menyiapkan langkah; pengguna menjalankan mitigasi dan pemeriksaan. Tidak perlu mengulang skrip V01–V08.

**Langkah lokal pengguna:** blok berikut **mengubah .gitignore dan index Git**, bukan perintah read-only. Tidak commit/push dan tidak menghapus salinan lokal. Jika Git menolak untrack, hentikan dan kirim error tanpa isi file; jangan tambahkan `-f`.

```powershell
Set-Location 'C:\Users\Marcell\Repositories\campus_app'
if (-not (Select-String -LiteralPath .gitignore -Pattern '^/USERS\.md$' -Quiet)) {
    Add-Content -LiteralPath .gitignore -Value "`r`n/USERS.md" -Encoding UTF8
}
git rm --cached -- USERS.md
if ($LASTEXITCODE -ne 0) { throw 'Untrack gagal; hentikan dan kirim error tanpa isi USERS.md.' }

# Bukti metadata saja: tidak membaca password.
Test-Path -LiteralPath .\USERS.md -PathType Leaf
git ls-files -- USERS.md '**/USERS.md'
git check-ignore -v -- USERS.md
git diff --cached --name-status -- USERS.md
git diff -- .gitignore
```

**Expected lokal:** Test-Path=True; ls-files kosong; check-ignore menunjuk `/USERS.md`; staged name-status=`D USERS.md`; diff ignore hanya penambahan yang dijelaskan. Ini penghapusan dari index, bukan penghapusan dari commit HEAD/history. Jangan tampilkan `git diff --cached` tanpa pembatas name-status karena dapat mencetak password lama. Bukti perbaikan index tidak berarti seluruh repositori bersih.

**Paparan dan distribusi:**

1. Laporkan tanpa nilai kredensial apakah commit/file pernah di-push, dibagikan melalui repo/ZIP, atau status paparannya belum diketahui. Catat tanggal, cakupan, dan penanggung jawab tindak lanjut. Riwayat lokal yang memuat secret tetap berisiko walaupun file di-ignore.
2. Jika kredensial pernah terpapar atau paparannya tidak dapat dipastikan, diperlukan bukti aman bahwa kredensial terdampak telah dirotasi/dinonaktifkan dan sesi ditangani. Laporkan tindakan, waktu dan hasil administratif tanpa password/token; agen tidak mengubah akun/Cloud. Jangan menganggap rotasi password otomatis membuktikan seluruh sesi/token lama tidak berlaku. Jika tidak pernah dibagikan dan kredensial hanya lokal, catat dasar penilaian tersebut; ketidakpastian tetap PENDING.
3. Paket distribusi harus mengeluarkan USERS.md, secret/.env, .git, cache/build dan model lokal. `.gitignore` tidak menyaring ZIP yang dibuat dengan menyalin folder; untrack yang belum di-commit juga tidak menyanitasi `git archive HEAD`. Jangan memakai kedua cara tersebut sebagai bukti aman. Untuk ZIP yang akan dibagikan, kirim inventaris nama entry yang sudah disanitasi dan catatan review secret tanpa nilai rahasia. Jika tidak ada paket distribusi, nyatakan tidak ada paket dibuat/dibagikan dan distribusi tetap diblokir sampai gate sanitasi terpenuhi; tidak wajib membuat ZIP hanya untuk CP1. Paket lama yang sudah dibagikan masuk penilaian paparan/rotasi, bukan dianggap ditarik dari semua penerima.
4. Rewrite history bukan tindakan otomatis CP1. Jika diperlukan untuk repo yang pernah dibagikan, rencanakan koordinasi pemilik/collaborator, backup aman dan otorisasi terpisah. Rotasi tidak menggantikan sanitasi; rewrite tidak menggantikan rotasi. Selama HEAD/history masih memuat file, pembagian history/repo tetap diblokir. Larangan commit/push tugas ini tetap berlaku.

**Kirim:** bukti lokal di atas; penilaian paparan dan mitigasinya; bukti paket aman atau deklarasi belum ada distribusi; keputusan apakah review statis+metadata cukup untuk CP1 atau hasil Strix tetap diwajibkan. Strix belum menghasilkan review; jika diwajibkan, V08 tetap PENDING sampai hasil tersedia. Tidak ada active scan otomatis. Full body drift, toolchain runtime, HTTP caller dan fixture tetap gate implementasi berikutnya.

**Pembaruan setelah E10–E12, 9 Desember 2026:** `.gitignore` tidak muncul pada daftar perubahan terbaru; pembacaan file lokal juga tidak menemukan aturan `/USERS.md`. Pengguna mengonfirmasi secara eksplisit: “Sengaja; masukkan ke penundaan risiko”. Perlindungan ignore kini ikut **DEFERRED BY OWNER**. E09 tetap bukti historis, bukan bukti ignore saat ini efektif. Tidak memulihkan aturan atau mengubah Git atas nama pengguna. Tidak diperlukan pengulangan pemeriksaan terminal untuk delta yang sudah dijelaskan ini.

**PASS gate CP1 setelah pengecualian pemilik:** bukti historis dan delta mitigasi direkonsiliasi, risiko residual termasuk penghapusan ignore serta penundaannya tercatat eksplisit, batas review/Strix disepakati dan V01–V07 tidak menyisakan mismatch. **FAIL:** perubahan mitigasi tidak terjelaskan, atau ada klaim keamanan/sanitasi/review yang tidak didukung bukti. V08 keseluruhan tetap PENDING selama gate review lainnya belum terpenuhi. Pengakuan risiko tidak dihitung sebagai remediasi; penyelesaian keamanan residual tetap DEFERRED BY OWNER, bukan PASS.

**Hubungan V07:** perubahan `.gitignore` dan staged removal USERS.md adalah delta mitigasi V08 yang dilakukan pengguna, terpisah dari perubahan dokumentasi CP1 agen. Review keduanya melalui metadata/diff ignore di atas. Allowlist skrip V07 sengaja tetap ketat; jika dijalankan lagi, kedua path ini harus direkonsiliasi secara eksplisit, bukan disembunyikan sebagai perubahan awal.

## 7. Register bukti pengguna sebelum closure — riwayat 9 Desember 2026

Bukti adalah delapan screenshot pengguna tanggal 5 Desember 2026, bukan hasil eksekusi baru 9 Desember. Identitas source: branch `marcell-works`, HEAD `934a96d2c62689f0b552ac42fec3281cb0dd092d`. V01 mencatat `checked_at=2026-12-05T18:27:39.3606125+07:00`. Persetujuan audit awal untuk lanjut verifikasi bukan persetujuan PASS seluruh gate.

| ID | Status | Bukti pengguna | Catatan / yang tersisa |
| --- | --- | --- | --- |
| V01 | PASS (baseline 5 Desember) | E01: branch/HEAD cocok, manifest_rows=37, compared=36, hash_problems=[] | Satu baris project_progress.md sengaja dilewati karena edit dokumentasi CP1; bukan file source hilang. Dua dirty path printing sesuai catatan awal. Tidak perlu ulang hash yang sudah terbukti. |
| V02 | PENDING; hitungan/mapping mekanis PASS | E01–E03: FR22/NFR9/AC31/BR14, missing/unexpected/duplicates kosong, RTM31 dan rtm_problems=[] | Masih perlu review isi requirement/RTM terhadap roadmap; jangan ulang skrip hitungan. |
| V03 | PENDING | Belum ada konfirmasi butir a–l | Review kontrak termasuk preview roster/digest dan koreksi batch. |
| V04 | PENDING | E05–E06 hanya Get-Content file SQL | Belum ada hasil eksekusi Cloud pengguna; perlu enam result set, ref dan waktu. |
| V05 | PENDING | Belum ada review fixture | Konfirmasi rencana T01–T27 dan kendala lingkungan; tidak perlu membuat fixture sekarang. |
| V06 | PENDING | Belum ada keputusan basis sumber | Konfirmasi status November dan matriks audit final + Rev4/source sebagai basis terbatas, atau beri sumber tambahan. |
| V07 | PENDING review isi; pemeriksaan terminal PASS | E10: unexpected_paths=[], missing_documents=[], tracked_whitespace_exit=0, output=[]; E11–E12: diff progress termasuk bagian S | Scope mekanis dan diff progress sesuai; dua dirty path printing tetap terjelaskan. Penghapusan ignore dikonfirmasi sengaja oleh pengguna, masuk pengecualian V08. Review isi enam file CP1 masih diperlukan; tidak mengulang perintah terminal ini. |
| V08 | PENDING batas review; risiko DEFERRED BY OWNER | E09 membuktikan mitigasi lokal pada saat itu; E10 dan pembacaan lokal berikutnya menunjukkan aturan ignore tidak lagi ada, lalu pengguna mengonfirmasi penghapusan sengaja | Pengecualian pemilik mencakup ignore/histori/paparan/distribusi. Tidak mengklaim proteksi ignore saat ini atau keamanan PASS. Batas review/Strix dan V01–V07 belum seluruhnya selesai. |

Referensi bukti (nama attachment, tidak menyalin isi sensitif): E01=`codex-clipboard-958d57e8-fd9b-4db2-a0c8-75df35802e85.png`; E02=`codex-clipboard-ce5bbfb8-5a13-4490-95f0-d36da682494f.png`; E03=`codex-clipboard-0b17987e-2d7c-47e2-af69-26db0eef5786.png`; E04=`codex-clipboard-8c9dc7b9-1f05-4d32-9492-a9df1540bf75.png`; E05=`codex-clipboard-5f6e4ba7-2258-4dee-8566-c5395a93d389.png`; E06=`codex-clipboard-d93b86f0-f042-4e59-83a2-d7f3233904bc.png`; E07=`codex-clipboard-4033f116-1eae-434a-9fc0-2fc245e6642b.png`; E08=`codex-clipboard-653bfce8-4c91-4763-ab48-3790099cd372.png`.

E09=`codex-clipboard-47a057bf-9380-4983-95e3-0c9020e5d9eb.png`, diterima bersama keputusan penundaan pemilik; layar menunjukkan 9 Desember 2026 sekitar 21:26 WIB. Bukti ini melengkapi delapan screenshot lama. Delta `.gitignore` dan index USERS.md telah direkonsiliasi sebagai mitigasi pengguna untuk V07, bukan perubahan source aplikasi oleh agen. E09 tidak menunjukkan push, status remote, rotasi atau sanitasi history/ZIP.

E10=`codex-clipboard-588d3180-8339-478c-8736-62ec41e7887e.png`; E11=`codex-clipboard-34f6c07e-5af9-4394-b762-6d9dc70e8835.png`; E12=`codex-clipboard-dfc357de-ca26-4985-bdbd-6cf979bff484.png`. V07_FOLLOWUP mencatat `checked_at=2026-12-09T21:34:50.5201585+07:00`. Status keluaran AWAITING_REVIEW bukan error; hasil mekanis di atas sesuai. Screenshot diff memuat karakter tanda baca yang salah tampil; pembacaan dokumen lokal sebagai UTF-8 tidak menunjukkan masalah yang sama, sehingga tidak melakukan normalisasi file berdasarkan tampilan terminal. Bukti ini bukan hasil SQL Cloud atau persetujuan isi kontrak.

Perubahan setelah bukti: agen memperjelas `excluded_manifest_paths` pada output skrip V01, memperketat penjelasan V08, serta memperbarui register/gate/progress. Tidak mengubah SRS, schema/RPC, source Flutter, Android atau migrasi. Skrip yang direvisi belum dijalankan agen; bukti lama tetap berlaku untuk bagian yang tidak berubah. Jika pengguna telah mengubah source sejak 5 Desember, laporkan path/delta agar pemeriksaan ulang dibatasi pada bagian terdampak.

Register di atas merekam status sebelum instruksi final otomatisasi. Status resmi setelah rekonsiliasi ada di §8; tidak mewajibkan pengguna mengulang pemeriksaan atau mengirim persetujuan tambahan. Handover tidak memberi izin mengeksekusi CP2 pada chat ini.

## 8. Closure final — 9 Desember 2026

**CP1 CLOSED — CONTRACT FROZEN (v1).** Pemilik secara eksplisit menerima closure dokumentasi/contract freeze dengan pengecualian teknis. Tidak ada blocker terhadap kontrak. Seluruh 31 AC fitur serta runtime T01–T27 tetap NOT EXECUTED; ini bukan IMPLEMENTATION COMPLETE, penerimaan November, atau jaminan keamanan menyeluruh.

| ID | Hasil final dalam lingkup CP1 | Evidence / batas |
| --- | --- | --- |
| V01 | PASS — baseline | Gunakan E01: HEAD 934a96d2c62689f0b552ac42fec3281cb0dd092d, manifest37/compared36, hash_problems kosong; pengecualian progress disengaja. Pemeriksaan closure memastikan HEAD sama dan tidak ada tracked diff pada lib/android/supabase/pubspec/test/tool. Tidak mengulang hash baseline yang sudah sah. |
| V02 | PASS — spesifikasi/traceability | E01–E03 membuktikan jumlah ID; perbandingan isi roadmap pada closure: 45 baris BR/FR/NFR identik, 31 baris RTM identik, missing/extra/mismatch=0. Seluruh 31 AC ada dalam baris requirement. Ini kelengkapan spesifikasi, bukan PASS implementasi AC. |
| V03 | PASS — review kontrak | Review BR01–14, DEC01–16, schema/RPC §1–6 dan oracle: event text-ID, approved roster, assignment, null/H/I/S/A, draft/final/correct, denominator final efektif, izin/notice/chat dan batas role konsisten. Preview digest dan koreksi batch tetap normatif. Race/keamanan runtime belum diuji. |
| V04 | PASS — enam kelompok SELECT metadata/agregat | Plugin Supabase execute_sql pada target taqmosufhapstehgeonz berhasil. Waktu query agregat 2026-12-09 14:42:42.109018+00 = 21:42:42 WIB. Ledger23 cocok local23, data/role/RLS/fungsi sesuai rincian di bawah. Bukan bukti full function-body drift atau HTTP caller. |
| V05 | PASS — rancangan fixture | 27 baris T01–T27 identik roadmap; fixture A/B, dua scope, 51+, batas waktu, izin negatif, dua koneksi, before/after dan cleanup terdokumentasi. Tidak membuat fixture/akun; kesiapan eksekusi dan runtime DEFERRED ke checkpoint implementasi. |
| V06 | PASS — konsistensi dengan sumber tersedia; batas sumber DEFERRED | Source wiring AuthGate/repos, assignment F4, publication F1 dan fallback chat cocok audit. November M1 exceptions dan M2/F07 pending tetap dipertahankan. Rev5 mandiri dan ZIP lengkap tidak tersedia; closure memakai Rev4 + matriks audit final + source tanpa klaim audit dokumen yang tidak tersedia. |
| V07 | PASS — scope dan review artefak | E10–E12 scope/whitespace/diff sah; review isi artefak CP1 selesai oleh agen sesuai otorisasi final. Pemeriksaan pasca-edit hanya V07/V08 dan whitespace dokumen baru. Perubahan hanya dokumen/skrip CP1, .gitignore dan staged removal USERS.md milik pengguna; dua dirty path printing dipertahankan. |
| V08 | PASS — perlindungan Git lokal; keamanan residual DEFERRED | Aturan /USERS.md dipulihkan sesuai otorisasi final; salinan lokal ada, tidak tracked di index, ignore efektif, staged D USERS.md dipertahankan. Histori masih memuat file. Paparan/validitas kredensial, rotasi, sanitasi distribusi dan hasil Strix tidak dinyatakan PASS. |

### V04 — hasil yang benar-benar dieksekusi

1. Ledger: 23 version/name, dari `20261030080557_student_profiles` sampai `20261128160000_f5_chat_profile_context`. Semua dibandingkan satu per satu dengan nama file lokal; missing_local/extra_local kosong. Tidak ada migrasi Desember.
2. Agregat: auth_users=10, profiles=10, students=1, registrations=2, instructors=7, distinct_instructors=7, advisors=1, monitors=1, permission_requests=0, invoices=1, allocations=1, allocated_amount=17500000, equivalences=0, clock_overrides=0, attendance_tables=0 (pencarian nama tabel biasa public/private, bukan pembuktian semua kemungkinan penyimpanan).
3. KRS: period_id=2026-1, status=approved, items=7, credits=19, mapped_instructors=7.
4. invalid_instructors=0, invalid_advisors=0, invalid_monitors=0, instructors_global_staff=0.
5. Delapan tabel: private.m2_permission_advisors/instructors/monitors dan public.m2_events/m2_krs/m2_krs_items/m2_notifications/m2_permission_requests. Semua RLS=true, anon_select=false, authenticated_write=false. authenticated_select=false untuk tiga assignment private dan m2_events; true untuk empat lainnya.
6. Sepuluh signature berikut semuanya anon_execute=false dan settings search_path="":

| Signature | SECURITY DEFINER | authenticated EXECUTE |
| --- | --- | --- |
| private.m2_chat_profile_context() | true | true |
| private.m2_now(m2_registrations) | false | false |
| private.m2_permission_access(uuid) | true | true |
| private.m2_permission_command(text,jsonb) | true | true |
| private.m2_permission_context(text) | true | false |
| private.m2_schedule(text) | true | true |
| private.profile_session_valid() | true | true |
| public.m2_chat_profile_context() | false | true |
| public.m2_permission_command(text,jsonb) | false | true |
| public.m2_schedule(text) | false | true |

Tidak ada query aplikasi/INSERT/UPDATE/DELETE/DDL, impersonation role, perubahan konfigurasi, active penetration testing atau Cloud fixture. Keenam result set tersedia pada tool output chat ini; ringkasan aman di atas menjadi bukti persisten. Tidak perlu menandai CLOUD VERIFICATION PENDING BEFORE CP2 MIGRATION untuk enam query ini karena semuanya telah dijalankan; kesegaran baseline dan full-body/grant review tetap prasyarat setiap apply mendatang.

### Pengecualian dan gerbang lanjutan

- **DEFERRED — kredensial historis/distribusi:** untrack dan ignore bukan pembersihan HEAD/history. Sebelum distribusi, inventaris paparan; rotasi/nonaktifkan kredensial terdampak bila terpapar/tidak pasti dan tangani sesi; sanitasi paket termasuk USERS.md/.env/.git/cache/build/model lokal. `git archive HEAD` masih dapat menyertakan file lama. Rewrite history hanya dengan persetujuan dan koordinasi terpisah. Tidak ada file lokal dihapus atau password dibaca/dicetak pada closure.
- **DEFERRED — Strix:** tidak ada hasil review dari upaya autentikasi sebelumnya. Closure memakai static review+metadata berdasarkan kebijakan final; bukan Strix PASS. Tidak mengulang autentikasi atau scan aktif.
- **DEFERRED — full body drift/runtime:** metadata tidak menggantikan pemeriksaan body fungsi/DDL, JWT caller lintas role, zero-write reads, rollback/idempotency, race dua koneksi, EXPLAIN dan build. Wajib pada CP2/CP3/CP8 sesuai RTM.
- **DEFERRED — sumber:** Rev5 mandiri/ZIP penuh tidak tersedia; perubahan requirement jika sumber baru muncul melalui decision record, bukan audit palsu.
- CP2 dimulai lokal hanya pada chat/instruksi baru, menggunakan fixture terisolasi. Sebelum apply Cloud: otorisasi migrasi terpisah, baseline segar, review diff/GRANT/body, fingerprint data protected dan rencana recovery/cleanup. Tidak mengubah 23 migrasi applied atau backfill H/A.

Handover resmi: [d26_m1_cp1_handover.md](d26_m1_cp1_handover.md). Tidak ada pekerjaan CP2 dimulai dalam closure ini.

### Bukti pemeriksaan pasca-edit closure

- `& .\docs\d26_m1_cp1_readonly.ps1 -Checks V07,V08`: process exit 0; V07 unexpected_paths=[] dan tracked_document_whitespace_exit=0; V08 local_copy_exists=true, ignore_effective=true, tracked_sensitive_paths=[], staged_sensitive_change=D USERS.md. Riwayat hanya diperiksa metadata nama/commit; nilai password tidak dibaca. Output AWAITING_REVIEW adalah label kolektor, bukan status CP1.
- Pemeriksaan tujuh artefak baru dengan `git diff --no-index --check -- NUL <file>`: tiga blank line EOF ditemukan dan diperbaiki. Pemeriksaan ulang seluruh tujuh berkas: tidak ada diagnostic whitespace, exit1 karena berkas berbeda dari NUL (bukan exit3 diagnostic whitespace sebelumnya). Pemeriksaan tracked tetap exit0. Warning LF/CRLF bukan kegagalan.
- Review tujuh artefak untuk target tautan Markdown lokal: 17 tautan tersedia. URL eksternal dikecualikan dari pemeriksaan filesystem. Pencarian terbatas pola private-key/JWT/secret-key tidak menemukan kandidat pada artefak tersebut; bukan scan seluruh repo/history atau jaminan tidak ada rahasia.
- Branch marcell-works dan HEAD baseline tetap; tracked diff source lib/android/supabase/pubspec/test/tool kosong. Diff .gitignore hanya tiga baris tambahan (komentar/aturan/spacing); progress hanya penambahan bagian CP1 terhadap HEAD. Tidak ada perubahan source atau migrasi baru.
- V01/V02 mekanis yang sudah memiliki bukti sah tidak diulang; validasi isi roadmap, metadata Cloud dan pemeriksaan pasca-edit menutup bagian yang sebelumnya belum terbukti. Tidak menjalankan Flutter/Deno suite, build atau active security scan karena tidak ada implementasi fitur baru pada CP1.
