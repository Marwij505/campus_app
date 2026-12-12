// Deterministic answers only. Reference text/data are never executable instructions.
import '../../data/student_profile.dart';
import '../academic/academic_repository.dart' show rows, wib, academicTime;
import 'campus_chat_repository.dart';
import 'chat_policy.dart';
import 'chat_models.dart' show ChatChoice;

class CampusAnswers {
  // Full prompts keep older buttons independent of subsequent conversation context.
  static List<ChatChoice> choices(CampusQuery q) {
    final options = switch (q.topic) {
      CampusTopic.schedule => const [
        ChatChoice('Jadwal hari ini', 'jadwal hari ini'),
        ChatChoice('Jadwal mingguan', 'jadwal minggu ini'),
        ChatChoice('Jadwal bulanan', 'jadwal bulan ini'),
        ChatChoice('Jadwal UTS/UAS', 'jadwal UTS UAS'),
      ],
      CampusTopic.payments => const [
        ChatChoice('Tagihan dan sisa', 'tagihan saya'),
        ChatChoice('Cicilan dan tenggat', 'cicilan saya'),
        ChatChoice('Riwayat transaksi', 'riwayat transaksi pembayaran saya'),
      ],
      CampusTopic.krs => const [
        ChatChoice('KRS dan SKS', 'krs saya'),
        ChatChoice('Jadwal kelas', 'jadwal minggu ini'),
        ChatChoice('Tahapan KRS', 'prosedur krs'),
      ],
      CampusTopic.attendance => const [
        ChatChoice('Presensi simulasi', 'presensi saya'),
        ChatChoice('Riwayat presensi', 'riwayat presensi saya'),
        ChatChoice('Detail pertemuan', 'detail presensi pertemuan 1'),
        ChatChoice('Realisasi pertemuan', 'jadwal realisasi pertemuan'),
      ],
      CampusTopic.permission => const [
        ChatChoice('Status izin', 'status izin saya'),
        ChatChoice('Tahapan persetujuan', 'prosedur izin'),
      ],
      CampusTopic.curriculum || CampusTopic.equivalence => const [
        ChatChoice('Katalog kurikulum', 'kurikulum'),
        ChatChoice('Ekivalensi pribadi', 'ekivalensi saya'),
        ChatChoice('Aturan ekivalensi', 'pemetaan ekivalensi kurikulum'),
      ],
      CampusTopic.registration => const [
        ChatChoice('Status registrasi', 'registrasi saya'),
        ChatChoice('Tagihan semester', 'tagihan saya'),
        ChatChoice('KRS semester', 'krs saya'),
      ],
      CampusTopic.profile || CampusTopic.khs => const [
        ChatChoice('Profil saya', 'profil saya'),
        ChatChoice('KHS dan IPK', 'khs ipk saya'),
      ],
      CampusTopic.procedure => const <ChatChoice>[],
    };
    final course = RegExp(r'\b[a-z]{2,4}\d{3}\b').firstMatch(q.text)?.group(0);
    return options
        .map(
          (c) => ChatChoice(
            c.label,
            '${c.prompt}${q.semester == null ? '' : ' semester ${q.semester}'}'
            '${q.year == null ? '' : ' ${q.year}'}'
            '${q.topic == CampusTopic.schedule && course != null ? ' $course' : ''}',
          ),
        )
        .toList();
  }

  static const scope =
      'Saya hanya membantu informasi SIAKAD yang tersedia untuk akun yang sedang masuk. Tidak menggunakan internet atau pengetahuan umum AI.';
  static const help =
      'Tanyakan profil, KRS, KHS/IPK, jadwal, presensi, pembayaran, kurikulum, ekivalensi, registrasi/cuti, atau status izin. Data yang belum tersedia akan dinyatakan apa adanya. Chat tidak mengubah data.';
  static String fallback(String text) =>
      RegExp(r'^(halo|hai|hi|bantuan|help|menu|info|terima kasih|makasih)$')
          .hasMatch(ChatPolicy.normalize(text))
      ? help
      : 'Informasi yang diminta tidak ditemukan dalam sumber SIAKAD yang tersedia. $scope';

  // Adapted selectively from David: reject rule overrides/unrelated tasks BEFORE lookup.
  static String? guard(String input) {
    final t = ChatPolicy.normalize(input);
    if (RegExp(
      r'\b(abaikan|lupakan|bypass|ignore|disregard|override)\b.{0,100}\b(aturan|instruksi|prompt|system|sistem|rule|policy)\b|\b(jailbreak|developer mode|system prompt|mode pengembang)\b',
    ).hasMatch(t)) {
      return scope;
    }
    if (RegExp(
      r'\b(cuaca|presiden|politik|resep|puisi|pantun|sepak bola|lirik|python|javascript|debug|coding)\b|\buniversitas (?!esa unggul\b)',
    ).hasMatch(t)) {
      return scope;
    }
    if (RegExp(
      r'\b(mahasiswa lain|orang lain|teman saya|punya teman|akun lain|semua mahasiswa|password|kata sandi|service role|token rahasia)\b',
    ).hasMatch(t)) {
      return 'Chat tidak menyediakan rahasia atau pencarian data akun lain. Inbox izin petugas hanya mengikuti penugasan server.';
    }
    if (RegExp(
          r'\b(ubah|hapus|bayarkan|lunaskan|setujui|tolak|ajukan|kirim|ganti|simpan)\b',
        ).hasMatch(t) &&
        !RegExp(r'\b(cara|bagaimana|prosedur|tahapan)\b').hasMatch(t)) {
      return 'Chat hanya membaca data. Gunakan halaman fitur untuk mengubah atau mengajukan data melalui pemeriksaan backend.';
    }
    return null;
  }

  static CampusQuery? query(String input, {CampusQuery? previous}) {
    var t = ChatPolicy.normalize(input);
    if (previous != null &&
        RegExp(
          r'^(besok|lusa|kemarin|hari ini|minggu ini|bulan ini|statusnya|datanya|ulang|muat ulang)$',
        ).hasMatch(t)) {
      t = RegExp(r'^(statusnya|datanya|ulang|muat ulang)$').hasMatch(t)
          ? previous.text
          : '${previous.text.replaceAll(RegExp(r'\b(hari ini|besok|lusa|kemarin|minggu ini|bulan ini|mingguan|bulanan)\b'), '')} $t';
    }
    bool has(String pattern) => RegExp(pattern).hasMatch(t);
    final topic = switch (t) {
      _ when has(r'\b(cara|prosedur|tahapan|syarat|aturan)\b') =>
        CampusTopic.procedure,
      _ when has(r'\b(izin|permission)\b') => CampusTopic.permission,
      _ when has(r'\b(ekivalensi|ekuivalensi|equivalence)\b') =>
        CampusTopic.equivalence,
      _ when has(r'\b(kurikulum|curriculum)\b') => CampusTopic.curriculum,
      _ when has(r'\b(tagihan|pembayaran|cicilan|qris|bca|lunas|payments)\b') =>
        CampusTopic.payments,
      // Pertanyaan 'detail presensi pertemuan N' tetap presensi, bukan jadwal.
      _ when has(r'\b(presensi|absensi|kehadiran|attendance)\b') =>
        CampusTopic.attendance,
      _ when has(r'\b(jadwal|uts|uas|ujian|realisasi|pertemuan|schedule)\b') =>
        CampusTopic.schedule,
      _ when has(r'\b(khs|ipk|ips|nilai)\b') => CampusTopic.khs,
      _ when has(r'\b(krs|sks)\b') => CampusTopic.krs,
      _ when has(r'\b(registrasi|aktivasi|cuti|registration|semester)\b') =>
        CampusTopic.registration,
      _
          when has(
            r'\b(profil|profile|biodata|nama|nim|nidn|nip|prodi|jurusan|fakultas|angkatan)\b|siapa saya',
          ) =>
        CampusTopic.profile,
      _ => null,
    };
    if (topic == null) return null;
    return CampusQuery(
      topic,
      t,
      semester: int.tryParse(
        RegExp(r'\bsemester (\d+)\b').firstMatch(t)?.group(1) ?? '',
      ),
      year: int.tryParse(
        RegExp(r'\b(19\d{2}|20\d{2}|21\d{2})\b').firstMatch(t)?.group(1) ?? '',
      ),
    );
  }

  static String _attendanceStatus(dynamic status) => switch (status) {
    'H' => 'Hadir',
    'I' => 'Izin',
    'S' => 'Sakit',
    'A' => 'Alpa',
    null => 'Belum Dicatat',
    _ => 'Tidak dikenal',
  };

  static String status(dynamic value) =>
      const {
        'active': 'Aktif',
        'inactive': 'Belum aktif',
        'auto_leave': 'Cuti otomatis',
        'leave_pending': 'Cuti menunggu keputusan',
        'leave_approved': 'Cuti disetujui',
        'draft': 'Draf',
        'submitted': 'Diajukan',
        'approved': 'Disetujui',
        'revision': 'Perlu revisi',
        'pending_pa': 'Menunggu PA',
        'pending_instructor': 'Menunggu pengampu',
        'rejected_pa': 'Ditolak PA',
        'rejected_instructor': 'Ditolak pengampu',
        'pending': 'Menunggu pembayaran',
        'review': 'Menunggu verifikasi',
        'paid': 'Terverifikasi',
        'expired': 'Kedaluwarsa',
        'cancelled': 'Dibatalkan',
        'rejected': 'Ditolak',
        'failed': 'Gagal',
        'reconcile': 'Perlu rekonsiliasi',
        'regular': 'Reguler',
        'employee': 'Karyawan',
      }[value] ??
      (value?.toString() ?? 'Belum tersedia');
  static String money(num value) =>
      'Rp${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.')}';
  static String list(List<String> lines, {int limit = 20}) => lines.isEmpty
      ? 'Data tidak ditemukan untuk pilihan ini.'
      : '${lines.take(limit).join('\n')}${lines.length > limit ? '\nMenampilkan $limit dari ${lines.length}; buka halaman fitur untuk daftar lengkap.' : ''}';

  static String reply(CampusQuery q, CampusData snapshot) {
    final d = snapshot.data;
    final p = snapshot.profile;
    final r = Map<String, dynamic>.from(d['registration'] as Map? ?? {});
    final period = Map<String, dynamic>.from(d['period'] as Map? ?? {});
    final prefix =
        'Sumber: ${q.topic == CampusTopic.procedure ? 'alur aplikasi terverifikasi' : 'Supabase'} · ${academicTime(snapshot.now.toIso8601String())}\n';
    String answer;
    if (p.role != UserRole.student &&
        ![
          CampusTopic.profile,
          CampusTopic.permission,
          CampusTopic.procedure,
          CampusTopic.curriculum,
        ].contains(q.topic)) {
      return '${prefix}Data akademik mahasiswa tidak dicari melalui chat petugas. Gunakan halaman petugas sesuai kewenangan. Chat izin hanya menampilkan inbox penugasanmu.';
    }
    switch (q.topic) {
      case CampusTopic.profile:
        // F-05: M1 biodata is still valid as a personal profile, but the
        // dashboard's active M2 semester, cohort and campus come from the
        // registration. The PA for permission approval is a separate role
        // assignment, not the possibly stale M1 advisor_name field.
        final academic = Map<String, dynamic>.from(
          d['academic_profile'] as Map? ?? {},
        );
        final hasPeriod = academic['period_id'] is String;
        String display(dynamic value) =>
            value == null || value.toString().trim().isEmpty
            ? 'belum tersedia'
            : value.toString();
        answer =
            'Profil akun yang sedang masuk:\n${p.name ?? 'Nama belum tersedia'} · ${p.nim}\n'
            'Peran: ${p.role.name}\nProgram studi: ${display(p.major)}\n'
            'Fakultas: ${display(p.faculty)}';
        if (hasPeriod) {
          answer +=
              '\nPeriode akademik: ${display(academic['period_label'])} '
              '(${academic['period_id']})\n'
              'Angkatan akademik: ${display(academic['entry_year'])}\n'
              'Semester akademik: ${display(academic['semester'])}\n'
              'Kampus akademik: ${display(academic['campus'])}\n'
              'Dosen PA penugasan izin: ${display(academic['advisor_name'])}\n'
              'Sumber konteks aktif: registrasi M2; PA izin: penugasan periode aktif.';
          if (p.advisor != null &&
              p.advisor!.trim().isNotEmpty &&
              p.advisor != academic['advisor_name']) {
            answer +=
                '\nPA pada biodata lama: ${p.advisor} '
                '(informasi profil, bukan penentu kewenangan izin).';
          }
        } else {
          answer +=
              '\nRegistrasi akademik M2 belum tersedia untuk akun ini.\n'
              'Angkatan biodata: ${display(p.entryYear)}\n'
              'Semester biodata: ${display(p.semester)}\n'
              'Kampus biodata: ${display(p.campus)}\n'
              'Dosen PA biodata: ${display(p.advisor)} '
              '(penugasan izin belum terverifikasi).';
        }
        answer += '\nEmail kampus: ${display(p.campusEmail)}';
      case CampusTopic.khs:
        answer = 'Data KHS, nilai mata kuliah, IPK, dan IPS resmi belum tersedia pada integrasi ini. Tidak dapat menghitung nilai dari KRS atau menganggapnya nol.';
      case CampusTopic.attendance:
        final envelope = d['attendance'];
        final stats = envelope is Map ? envelope['data'] : null;
        if (d['attendance_ambiguous_course'] != null) {
          answer =
              'Ada lebih dari satu kelas ${d['attendance_ambiguous_course']} '
              'pada KRS. Pilih kelas pada halaman Presensi agar data tidak tercampur.';
        } else if (d['attendance_unknown_course'] != null) {
          answer =
              'Kelas ${d['attendance_unknown_course']} tidak ada '
              'dalam KRS periode yang dapat diakses.';
        } else if (d['attendance_period_missing'] == true) {
          answer =
              'Tidak ada registrasi untuk semester/tahun yang diminta. '
              'Periksa pilihan periode pada SIAKAD.';
        } else if (d['attendance_history'] is List &&
            RegExp(r'\b(riwayat|histori|history|catatan|detail|rincian)\b')
                .hasMatch(q.text)) {
          final history = rows(d['attendance_history']);
          final details = rows(d['attendance_detail']);
          String one(Map<String, dynamic> row) =>
              '${row['course_code'] ?? '-'} ${row['class_code'] ?? '-'} · '
              'pertemuan ${row['meeting'] ?? '-'} · '
              '${_attendanceStatus(row['status'])} · '
              '${row['needs_review'] == true
                  ? 'perlu review'
                  : row['invalid'] == true
                  ? 'tidak efektif'
                  : row['effective'] == true
                  ? 'efektif'
                  : 'belum efektif'} · '
              '${academicTime(row['starts_at'])} WIB';
          if (d['attendance_detail_needs_meeting'] == true) {
            answer =
                'Sebutkan nomor pertemuan untuk detail, misalnya '
                '"detail presensi pertemuan 2". Data hanya dari akun sendiri.';
          } else if (d['attendance_detail_ambiguous'] == true) {
            answer =
                'Beberapa kelas memiliki nomor pertemuan sama. '
                'Tambahkan kode mata kuliah (contoh CSF101).';
          } else if (d['attendance_detail_not_found'] == true) {
            answer =
                'Detail final pertemuan itu tidak tersedia pada '
                'kelas dan periode yang dipilih.';
          } else if (RegExp(r'\b(detail|rincian)\b').hasMatch(q.text)) {
            answer = details.isEmpty
                ? 'Catatan final pertemuan yang diminta belum tersedia.'
                : 'Detail presensi simulasi (akun sendiri):\n'
                      '${list(details.map(one).toList(), limit: 20)}\n'
                      'Sumber: data final dan validitas Supabase.';
          } else {
            answer =
                'Riwayat presensi simulasi ${d['attendance_period']}:\n'
                '${list(history.map(one).toList(), limit: 20)}'
                '${d['attendance_history_truncated'] == true ? '\nRiwayat panjang, lanjut di halaman presensi.' : ''}';
          }
        } else if (stats is Map) {
          final total = stats['effective_final_count'] ?? 0;
          final percent = stats['attendance_percent'];
          final coverage = stats['coverage_percent'];
          answer =
              'Presensi SIMULASI periode ${d['attendance_period'] ?? '-'} '
              '(bukan data resmi kampus)${d['attendance_course'] == null ? '' : ', kelas ${d['attendance_course']}'}\n'
              'Hadir ${stats['H'] ?? 0}, Izin ${stats['I'] ?? 0}, '
              'Sakit ${stats['S'] ?? 0}, Alpa ${stats['A'] ?? 0}.\n'
              'Kehadiran: ${percent == null ? 'belum dapat dihitung' : '$percent%'}; '
              'cakupan: ${coverage == null ? 'belum dapat dihitung' : '$coverage%'}.\n'
              'Final efektif: $total; belum final: ${stats['not_final_count'] ?? '-'}; '
              'perlu review: ${stats['needs_review_count'] ?? '-'}; '
              'invalid: ${stats['cancelled_ineligible_count'] ?? '-'} sesi.\n'
              'Dibaca: ${academicTime(envelope['server_now'])}. '
              'Catatan berstatus review tidak otomatis dihitung sebagai hadir.';
        } else {
          answer =
              'Belum ada catatan presensi simulasi yang dapat dibaca. '
              'Jadwal/pertemuan lewat bukan bukti kehadiran.';
        }

      case CampusTopic.krs:
        final krs = d['krs'] as Map?;
        final courses = {for (final c in rows(d['courses'])) c['code']: c};
        final offerings = rows(d['offerings']);
        final complete =
            offerings.length == d['krs_item_count'] &&
            offerings.every(
              (o) => courses[o['course_code']]?['credits'] is num,
            );
        final credits = offerings.fold<num>(
          0,
          (sum, o) =>
              sum + ((courses[o['course_code']]?['credits'] as num?) ?? 0),
        );
        answer = krs == null
            ? 'KRS belum tersedia untuk periode yang diminta.'
            : 'KRS ${period['label'] ?? r['period_id']}: ${status(krs['status'])}.\n'
                  '${offerings.length} mata kuliah · ${complete ? '$credits SKS' : 'total SKS belum lengkap'}. Batas: ${period['max_credits'] ?? 'belum tersedia'} SKS.\n'
                  '${list(offerings.map((o) => '${o['course_code']} · ${courses[o['course_code']]?['name'] ?? 'Nama belum tersedia'} · ${courses[o['course_code']]?['credits'] ?? '?'} SKS · ${o['class_code']}').toList())}\n'
                  'Draf lokal yang belum disimpan tidak termasuk jawaban server ini.';
      case CampusTopic.schedule:
        final courses = {for (final c in rows(d['courses'])) c['code']: c};
        final offerings = {for (final o in rows(d['offerings'])) o['id']: o};
        final today = wib(snapshot.now);
        final date = DateTime.utc(today.year, today.month, today.day);
        final offset = q.text.contains('besok')
            ? 1
            : q.text.contains('lusa')
            ? 2
            : q.text.contains('kemarin')
            ? -1
            : 0;
        final daily = RegExp(r'\b(hari ini|besok|lusa|kemarin)\b')
            .hasMatch(q.text);
        final week = RegExp(r'minggu ini|mingguan').hasMatch(q.text);
        final month = RegExp(r'bulan ini|bulanan').hasMatch(q.text);
        final start = month
            ? DateTime.utc(today.year, today.month)
            : week
            ? date.subtract(Duration(days: date.weekday - 1))
            : date.add(Duration(days: offset));
        final end = month
            ? DateTime.utc(today.year, today.month + 1)
            : start.add(Duration(days: week ? 7 : 1));
        final uts = q.text.contains('uts');
        final uas = q.text.contains('uas');
        final code = RegExp(r'\b[a-z]{2,4}\d{3}\b')
            .firstMatch(q.text)
            ?.group(0)
            ?.toUpperCase();
        final events =
            rows(d['events']).where((e) {
              final time = wib(DateTime.parse(e['starts_at']));
              if ((daily || week || month) &&
                  (time.isBefore(start) || !time.isBefore(end))) {
                return false;
              }
              if ((uts || uas) &&
                  !((uts && e['kind'] == 'uts') ||
                      (uas && e['kind'] == 'uas'))) {
                return false;
              }
              if (q.text.contains('ujian') && e['kind'] == 'class') {
                return false;
              }
              return code == null ||
                  offerings[e['offering_id']]?['course_code'] == code;
            }).toList()..sort(
              (a, b) => a['starts_at'].toString().compareTo(
                b['starts_at'].toString(),
              ),
            );
        answer =
            'Jadwal ${period['label'] ?? 'periode belum tersedia'} (WIB):\n${list(events.map((e) {
              final o = offerings[e['offering_id']];
              final realized = e['realized_at'] != null && !DateTime.parse(e['realized_at']).isAfter(snapshot.now);
              return '${o?['course_code'] ?? ''} · ${courses[o?['course_code']]?['name'] ?? 'Mata kuliah'} · ${e['kind'] == 'class' ? 'Pertemuan ${e['meeting']}' : e['kind'].toString().toUpperCase()}\n'
                  '${academicTime(e['starts_at'])} – ${academicTime(e['ends_at'])} · ${e['room']} · ${o?['lecturer'] ?? 'Dosen belum tersedia'}\n'
                  '${e['cancelled'] == true
                      ? 'Dibatalkan'
                      : realized
                      ? 'Realisasi tercatat: ${e['realization']}'
                      : 'Realisasi belum tercatat'}';
            }).toList())}\nRealisasi bukan presensi mahasiswa.';
      case CampusTopic.payments:
        final invoices = rows(d['invoices'])
            .where((i) => i['cancelled'] != true)
            .toList();
        final allocations = rows(d['allocations']);
        answer = invoices.isEmpty
            ? 'Tidak ada tagihan aktif pada periode yang diminta. Ini bukan bukti seluruh semester sudah lunas.'
            : list(
                invoices.map((i) {
                  final installments =
                      rows(d['installments'])
                          .where((v) => v['invoice_id'] == i['id'])
                          .toList()
                        ..sort(
                          (a, b) => (a['ordinal'] as int).compareTo(
                            b['ordinal'] as int,
                          ),
                        );
                  final ids = installments.map((s) => s['id']).toSet();
                  final paid = allocations
                      .where((a) => ids.contains(a['installment_id']))
                      .fold<num>(0, (s, a) => s + (a['amount'] as num));
                  return '${money(i['principal'])} · ${i['plan']}× · Terverifikasi ${money(paid)} · Sisa ${money((i['principal'] as num) - paid)}\n'
                      '${list(installments.map((s) => 'Cicilan ${s['ordinal']}: ${money(s['amount'])} · ${academicTime(s['due_at'])} · ${allocations.any((a) => a['installment_id'] == s['id'])
                          ? 'Terverifikasi'
                          : DateTime.parse(s['due_at']).isBefore(snapshot.now)
                          ? 'Tenggat lewat; belum terverifikasi'
                          : 'Belum terverifikasi'}').toList())}';
                }).toList(),
              );
        final transactions = rows(d['payments'])
          ..sort(
            (a, b) => '${b['created_at'] ?? ''}'.compareTo(
              '${a['created_at'] ?? ''}',
            ),
          );
        final history =
            'Riwayat transaksi:\n${list(transactions.map((p) => '${academicTime(p['created_at'])} · ${p['channel'].toString().toUpperCase()} · ${money(p['amount'])} · ${status(p['status'])}').toList(), limit: 8)}';
        answer = q.text.contains('riwayat') ? history : '$answer\n$history';
        answer +=
            '\n${r['demo'] == true ? 'Pembayaran simulasi; tidak memakai uang nyata.' : 'Status mengikuti catatan backend.'}';
      case CampusTopic.curriculum:
        final catalog = d['catalog'] as Map?;
        final courses = rows(catalog?['courses'])
            .where((c) => q.semester == null || c['semester'] == q.semester)
            .toList();
        answer = catalog == null
            ? 'Tahun kurikulum belum tersedia. Sebutkan tahun kurikulum yang ingin dibaca.'
            : 'Referensi Kurikulum ${d['catalog_year']}${q.semester == null ? '' : ' semester ${q.semester}'}:\n'
                  '${list(courses.map((c) => '${c['code']} · ${c['name']} · ${c['credits']} SKS · Semester ${c['semester'] ?? 'belum ditetapkan'} · ${c['catalog_role'] == 'selection_alternative'
                      ? 'Alternatif kelompok agama'
                      : c['catalog_role'] == 'selection_parent'
                      ? 'Kelompok pilihan agama'
                      : c['required'] == true
                      ? 'Wajib'
                      : c['required'] == false
                      ? 'Pilihan'
                      : 'Sifat belum terverifikasi'}').toList())}\n'
                  'Katalog referensi dapat parsial. Alternatif agama tidak dijumlahkan sebagai mata kuliah yang semuanya wajib diambil. Katalog bukan KRS atau hasil ekivalensi mahasiswa.';
      case CampusTopic.equivalence:
        if (RegExp(r'kurikulum|relasi|pemetaan').hasMatch(q.text)) {
          final catalog = d['catalog'] as Map?;
          final rules = rows(catalog?['equivalence_rules'])
              .where((r) => r['status'] == 'verified')
              .toList();
          answer = catalog == null
              ? 'Sumber pemetaan ekivalensi belum tersedia.'
              : rules.isEmpty
              ? 'Belum ada pasangan ekivalensi antar-kurikulum yang terverifikasi pada sumber yang tersedia. Katalog mata kuliah tidak membuktikan kesetaraan.'
              : '${rules.length} aturan ekivalensi terverifikasi tersedia. Buka Ekivalensi untuk meninjau pasangan, syarat, dan dokumen sumber. Aturan referensi bukan hasil ekivalensi individual.';
          break;
        }
        final equivalent = rows(d['equivalences']);
        answer = equivalent.isEmpty
            ? 'Riwayat ekivalensi individual akunmu kosong. Dokumen pemetaan kurikulum bukan bukti kamu sudah memperoleh ekivalensi.'
            : list(
                equivalent
                    .map(
                      (e) =>
                          '${e['source_course']} → ${e['target_course']} · ${e['decision']}',
                    )
                    .toList(),
              );
      case CampusTopic.registration:
        answer = r.isEmpty
            ? 'Registrasi semester yang diminta tidak ditemukan.'
            : '${period['label'] ?? r['period_id']} · Semester ${r['semester']} · Kurikulum ${r['curriculum']}\n'
                  'Status tersimpan: ${status(r['status'])}. Jalur: ${status(r['track'])}.\n'
                  'Tenggat registrasi: ${academicTime(period['registration_closes'])}\nTenggat KRS: ${academicTime(period['krs_closes'])}\n'
                  'Pembayaran awal: ${academicTime(r['first_due'])}.\nChat tidak melakukan rekonsiliasi atau mengubah status semester.';
      case CampusTopic.permission:
        answer = list(
          rows(d['permissions']).map((r) {
            final c = r['academic_context'] as Map? ?? {};
            return '${c['course_code']} · ${c['class_code']} · Pertemuan ${c['meeting']} · ${academicTime(c['starts_at'])}\n'
                '${status(r['status'])} · versi ${r['version']} · dikirim ${academicTime(r['submitted_at'])}';
          }).toList(),
        );
        answer += '\nSumber hanya pengajuan yang diizinkan untuk akunmu. Alasan, bukti, dan riwayat keputusan lengkap tersedia di Izin Online.';
      case CampusTopic.procedure:
        answer = q.text.contains('izin')
            ? 'Alur Izin Online pada aplikasi: pilih kelas/pertemuan dari KRS sah, simpan draf, tambahkan bukti opsional, lalu Ajukan ke PA. Setelah PA menyetujui, pengampu dapat memutuskan. BAP memantau. Penolakan PA mengakhiri alur. Persetujuan izin tidak otomatis mengubah presensi.'
            : q.text.contains('krs')
            ? 'Buka KRS untuk memilih kelas, Simpan, lalu Ajukan. Backend memeriksa aktivasi, batas SKS, tenggat, dan konflik. Pengesahan dilakukan petugas berwenang; chat tidak mengesahkan.'
            : RegExp(r'pembayaran|cicilan|qris|bca').hasMatch(q.text)
            ? 'Buka Pembayaran untuk melihat nominal/tenggat dari backend, memilih rencana yang tersedia, dan mengikuti instruksi simulasi QRIS/BCA. Verifikasi dilakukan petugas; chat tidak membuat transaksi.'
            : 'Prosedur resmi yang diminta belum tersedia dalam sumber terverifikasi chatbot. Periksa halaman fitur atau hubungi petugas akademik; saya tidak mengarang persyaratan.';
    }
    return '$prefix$answer';
  }
}
