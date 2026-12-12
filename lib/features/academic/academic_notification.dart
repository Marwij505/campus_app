import 'academic_repository.dart';

String notificationCategory(dynamic category) =>
    const {
      'payment': 'Pembayaran',
      'registration': 'Registrasi semester',
      'krs': 'KRS',
      'schedule': 'Jadwal kuliah dan ujian',
      'attendance': 'Presensi simulasi',
    }[category] ??
    'Informasi akademik';

enum NotificationPresentation { information, active, complete }

class AcademicNotificationDetail {
  const AcademicNotificationDetail(
    this.title,
    this.status,
    this.lines, {
    this.presentation = NotificationPresentation.information,
  });
  final String title, status;
  final List<String> lines;
  // Presentation only; read state and all actions still use the existing RPC.
  final NotificationPresentation presentation;
}

/// Resolve only entities present in the recipient's period snapshot. Event keys
/// are the deployed notification contract; never treat target text as a URL.
AcademicNotificationDetail notificationDetail(
  AcademicSnapshot s,
  Json notification,
  String Function(dynamic) status,
) {
  const unavailable = AcademicNotificationDetail(
    'Detail tidak tersedia',
    'Data terkait tidak tersedia pada periode atau akses saat ini.',
    [],
  );
  if (notification['period_id'] != s.periodId) return unavailable;
  final n = s.notifications
      .where(
        (row) =>
            row['id'] == notification['id'] && row['period_id'] == s.periodId,
      )
      .firstOrNull;
  if (n == null) return unavailable;
  final parts = (n['event_key'] as String? ?? '').split(':');
  final kind = parts.first;
  final id = parts.length > 1 ? parts[1] : null;

  // F-02 review events are issued by m2_sync for this student's own period.
  // Resolve them from the FRESH snapshot, never from historical event text.
  // The same Flutter resolver is used on Android and Flutter web.
  if (kind == 'f02-window-review' || kind == 'f02-legacy-review') {
    return _f02RegistrationReviewDetail(s, kind, status);
  }

  Json? invoice, installment, payment;
  if (['invoice', 'settled'].contains(kind)) {
    invoice = s.invoices.where((v) => v['id'] == id).firstOrNull;
  } else if (['due', 'overdue'].contains(kind)) {
    for (final v in s.invoices) {
      final i = rows(v['installments']).where((i) => i['id'] == id).firstOrNull;
      if (i != null) {
        invoice = v;
        installment = i;
        break;
      }
    }
  } else if ([
    'paid',
    'review',
    'rejected',
    'reconcile',
    'expired',
    'cancel_payment',
    'fail_payment',
  ].contains(kind)) {
    payment = rows(s.data['payments']).where((p) => p['id'] == id).firstOrNull;
    if (payment != null) {
      for (final v in s.invoices) {
        final i = rows(v['installments'])
            .where((i) => i['id'] == payment!['installment_id'])
            .firstOrNull;
        if (i != null) {
          invoice = v;
          installment = i;
          break;
        }
      }
    }
  }
  if (invoice != null) {
    final remaining = (invoice['principal'] as num) - (invoice['paid'] as num);
    final current = invoice['cancelled'] == true
        ? 'Tagihan dibatalkan — tidak perlu dibayar.'
        : remaining <= 0
        ? 'Tagihan lunas — tidak perlu membayar ulang.'
        : installment?['paid'] == true
        ? 'Cicilan ini sudah terbayar; sisa tagihan Rp$remaining.'
        : 'Masih ada kewajiban Rp$remaining.';
    return AcademicNotificationDetail(
      'Detail tagihan',
      current,
      [
        'Tagihan: ${invoice['id']}',
        'Pokok Rp${invoice['principal']} · Terbayar Rp${invoice['paid']}',
        for (final i
            in installment == null
                ? rows(invoice['installments'])
                : [installment])
          'Pembayaran ${i['ordinal']}: Rp${i['amount']} · ${i['paid'] == true
              ? 'Terverifikasi'
              : invoice['cancelled'] == true
              ? 'Dibatalkan'
              : 'Belum dibayar'}\nTenggat: ${academicTime(i['due_at'])}',
        if (payment != null) ...[
          'Transaksi: ${payment['id']} · ${payment['channel']} · ${status(payment['status'])}',
          if (payment['verification_reason'] != null)
            'Keputusan: ${payment['verification_reason']}',
        ],
      ],
      presentation:
          invoice['cancelled'] == true ||
              remaining <= 0 ||
              installment?['paid'] == true
          ? NotificationPresentation.complete
          : NotificationPresentation.active,
    );
  }
  if (['event', 'changed'].contains(kind) && parts.length >= 3) {
    final eventId = parts.sublist(1, parts.length - 1).join(':');
    final e = s.events.where((e) => e['id'] == eventId).firstOrNull;
    if (e == null) return unavailable;
    return AcademicNotificationDetail(
      'Detail jadwal',
      e['cancelled'] == true
          ? 'Acara dibatalkan — hapus salinan kalender lama.'
          : 'Jadwal terbaru · revisi ${e['revision']}',
      [
        '${e['course_code']} · ${e['title']} · ${e['kind'] == 'class' ? 'Pertemuan ${e['meeting']}' : e['kind'].toString().toUpperCase()}',
        '${academicTime(e['starts_at'])}–${academicTime(e['ends_at'])}',
        '${e['class_code']} · ${e['lecturer']}\n${e['room']} · ${e['mode']}',
        if (e['change_reason'] != null) 'Perubahan: ${e['change_reason']}',
        'Perbarui atau hapus salinan lama pada kalender perangkat.',
      ],
      presentation: e['cancelled'] == true
          ? NotificationPresentation.complete
          : NotificationPresentation.information,
    );
  }
  if (kind.startsWith('krs-') || kind == 'activated') {
    final selected = (s.data['krs_items'] as List? ?? [])
        .cast<String>()
        .toSet();
    final courses = {for (final c in rows(s.data['courses'])) c['code']: c};
    final offerings = rows(s.data['offerings'])
        .where((o) => selected.contains(o['id']));
    return AcademicNotificationDetail(
      'Detail KRS',
      'Status terbaru: ${status(s.krs['status'])}',
      [
        'Registrasi: ${status(s.registration['status'])}',
        'Versi KRS: ${s.krs['version'] ?? '-'} · ${offerings.fold<num>(0, (total, o) => total + (courses[o['course_code']]?['credits'] as num? ?? 0))} SKS',
        for (final o in offerings)
          '${o['course_code']} · ${courses[o['course_code']]?['name']} · ${o['class_code']}',
        if (s.krs['reason'] != null) 'Keputusan: ${s.krs['reason']}',
        'Jendela KRS: ${academicTime(s.period['krs_opens'])}–${academicTime(s.period['krs_closes'])}',
      ],
      presentation: s.krs['status'] == 'approved'
          ? NotificationPresentation.complete
          : ['submitted', 'revision'].contains(s.krs['status'])
          ? NotificationPresentation.active
          : NotificationPresentation.information,
    );
  }
  if (n['category'] == 'attendance' && kind == 'd26-attendance') {
    // Jangan percaya target URL atau payload notifikasi untuk membuka data akun lain.
    // Detail presensi aktual dibuka lewat halaman presensi -> RPC own read.
    return const AcademicNotificationDetail(
      'Pembaruan presensi simulasi',
      'Presensi diperbarui. Buka halaman Presensi lalu muat ulang untuk status terbaru.',
      ['Data ini hanya simulasi pembelajaran, bukan presensi resmi universitas.'],
      presentation: NotificationPresentation.information,
    );
  }
  if (kind == 'schedule-published') {
    return AcademicNotificationDetail('Detail jadwal periode', s.stage, [
      if (s.events.isEmpty) 'Belum ada jadwal pribadi yang tersedia.',
      for (final e in s.events)
        '${e['title']} · ${e['kind']} ${e['meeting'] ?? ''}\n${academicTime(e['starts_at'])} · ${e['cancelled'] == true ? 'Dibatalkan' : e['room']}',
    ]);
  }
  if (['first-open', 'first-due'].contains(kind)) {
    return AcademicNotificationDetail(
      'Detail pembayaran pertama',
      s.registration['initial_paid_at'] != null
          ? 'Pembayaran pertama sudah terverifikasi.'
          : [
              'auto_leave',
              'leave_approved',
              'leave_pending',
            ].contains(s.registration['status'])
          ? 'Aktivasi tertahan: ${status(s.registration['status'])}.'
          : 'Pembayaran pertama belum terverifikasi.',
      [
        'Tenggat: ${academicTime(s.registration['first_due'])}',
        'Registrasi: ${status(s.registration['status'])}',
        if (s.registration['reason'] != null)
          s.registration['reason'].toString(),
      ],
      presentation: s.registration['initial_paid_at'] != null
          ? NotificationPresentation.complete
          : s.registration['status'] == 'inactive'
          ? NotificationPresentation.active
          : NotificationPresentation.information,
    );
  }
  if (['leave-request', 'leave-decision'].contains(kind)) {
    final requests = rows(s.data['leave_requests'])
        .where((l) => kind == 'leave-request' || l['id'] == id)
        .toList();
    if (requests.isEmpty) return unavailable;
    return AcademicNotificationDetail(
      'Detail cuti',
      'Registrasi: ${status(s.registration['status'])}',
      [
        for (final l in requests)
          '${academicTime(l['created_at'])} · ${status(l['status'])}\n${l['reason']}\n${l['decision_reason'] ?? 'Menunggu keputusan'}',
      ],
    );
  }
  if (['reg-open', 'reg-close', 'auto-leave'].contains(kind)) {
    return AcademicNotificationDetail(
      'Detail registrasi',
      status(s.registration['status']),
      [
        'Jalur: ${status(s.registration['track'])}',
        'Registrasi: ${academicTime(s.period['registration_opens'])}–${academicTime(s.period['registration_closes'])}',
        if (s.registration['reason'] != null)
          s.registration['reason'].toString(),
      ],
    );
  }
  return unavailable;
}

/// Current registration status behind the two F-02 review notifications.
/// Caller has already checked that the notice ID belongs to this snapshot and
/// period. The resolver does not grant access or trigger any backend writes.
AcademicNotificationDetail _f02RegistrationReviewDetail(
  AcademicSnapshot s,
  String kind,
  String Function(dynamic) status,
) {
  final registration = s.registration;
  final period = s.period;
  final isWindowReview = kind == 'f02-window-review';
  final state = registration['status'];
  final firstPaid = registration['initial_paid_at'] != null;
  final hasDue = registration['first_due'] != null;
  final deadlineConflict = s.personalDeadlineAfterAcademicClose;

  late final String latest;
  var presentation = NotificationPresentation.information;
  if (firstPaid) {
    latest = 'Pembayaran pertama sudah terverifikasi. Registrasi: ${status(state)}.';
    presentation = NotificationPresentation.complete;
  } else if (state == 'active') {
    latest = 'Registrasi kini aktif. Periksa status KRS pada periode ini.';
    presentation = NotificationPresentation.complete;
  } else if (state == 'leave_pending') {
    latest = 'Pengajuan cuti sedang menunggu keputusan petugas.';
    presentation = NotificationPresentation.active;
  } else if (state == 'leave_approved' || state == 'auto_leave') {
    latest = 'Status registrasi kini: ${status(state)}. Hubungi petugas akademik untuk tindak lanjut.';
  } else if (deadlineConflict) {
    latest = 'Tenggat pembayaran pribadi lama melampaui batas registrasi/KRS. Perlu pemeriksaan petugas akademik.';
    presentation = NotificationPresentation.active;
  } else if (hasDue) {
    latest = 'Tenggat pembayaran pribadi kini tersedia. Batas registrasi dan KRS tetap berlaku.';
    presentation = NotificationPresentation.active;
  } else if (isWindowReview) {
    latest = 'Belum ada tenggat pembayaran pribadi baru. Registrasi memerlukan pemeriksaan petugas akademik.';
    presentation = NotificationPresentation.active;
  } else {
    latest = 'Tenggat pembayaran pribadi saat ini belum ditetapkan. Periksa status registrasi dengan petugas akademik.';
    presentation = NotificationPresentation.active;
  }

  return AcademicNotificationDetail(
    isWindowReview
        ? 'Detail tinjauan jendela registrasi'
        : 'Detail tinjauan tenggat pembayaran lama',
    latest,
    [
      'Periode: ${period['label'] ?? s.periodId ?? 'Belum tersedia'}',
      'Semester: ${registration['semester'] ?? '-'} · Status registrasi: ${status(state)}',
      'Jalur: ${status(registration['track'])}',
      'Jendela registrasi: ${academicTime(period['registration_opens'])}–${academicTime(period['registration_closes'])}',
      'Jendela KRS: ${academicTime(period['krs_opens'])}–${academicTime(period['krs_closes'])}',
      'Tenggat pembayaran pribadi: ${academicTime(registration['first_due'])}',
      'Pembayaran pertama: ${firstPaid ? 'Terverifikasi' : 'Belum terverifikasi'}',
      if (isWindowReview)
        'Pemberitahuan satu bulan penuh hanya dapat diterbitkan jika muat sebelum penutupan registrasi dan KRS. Notifikasi ini tidak membuat tenggat atau cuti otomatis baru.',
      if (!isWindowReview)
        'Tenggat pribadi lama tidak dipendekkan secara retroaktif dan tidak memperpanjang jendela registrasi atau KRS.',
      if (deadlineConflict)
        'Tenggat pribadi masih melewati batas akademik. Tidak ada perpanjangan KRS otomatis.',
      if (registration['reason'] != null)
        'Catatan registrasi saat ini: ${registration['reason']}',
      if (firstPaid || state == 'active')
        'Tindakan: Periksa status registrasi, tagihan dan KRS terbaru pada halaman akademik.',
      if (!firstPaid && state != 'active')
        'Tindakan: Hubungi petugas akademik untuk pemeriksaan dan langkah selanjutnya. Jangan berasumsi pembayaran atau KRS diperpanjang otomatis.',
    ],
    presentation: presentation,
  );
}
