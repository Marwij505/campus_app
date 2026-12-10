// Penyimpanan keuangan UKT dengan sinkronisasi Supabase PostgreSQL
// dan fallback simulasi lokal untuk pengujian offline/test.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/student_profile.dart';
import '../../data/supabase_config.dart';
import 'finance_models.dart';

class FinanceRepository extends ChangeNotifier {
  FinanceRepository({required this.session, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final StudentProfile? Function() session;
  final DateTime Function() _now;

  final _bills = <String, UktBill>{};
  final _payments = <String, UktPayment>{};
  final _reliefs = <String, UktRelief>{};
  final _penalties = <String, int>{};
  final _installmentPlans = <String, int>{};
  int _billSeq = 0, _paymentSeq = 0, _reliefSeq = 0;
  bool _disposed = false;

  StudentProfile get actor {
    final user = session();
    if (_disposed || user == null) {
      throw StateError('Sesi berakhir. Silakan login kembali.');
    }
    if (user.role != UserRole.finance) {
      throw StateError('Akun ini tidak berhak mengakses data keuangan.');
    }
    return user;
  }

  StudentProfile get _studentActor {
    final user = session();
    if (_disposed || user == null) {
      throw StateError('Sesi berakhir. Silakan login kembali.');
    }
    if (user.role != UserRole.student) {
      throw StateError('Hanya mahasiswa yang dapat mengakses halaman ini.');
    }
    return user;
  }

  void _check() => actor;

  DateTime get now => _now();

  // --------------------------------------------------- Sinkronisasi Supabase

  void _syncWrite(Future<void> Function(SupabaseClient db) job) {
    if (!SupabaseConfig.isConfigured) return;
    unawaited(
      Future<void>(() async {
        try {
          await job(Supabase.instance.client);
        } catch (e) {
          debugPrint('Supabase sync error: $e');
        }
      }),
    );
  }

  Future<void> syncFromSupabase() async {
    if (!SupabaseConfig.isConfigured || _disposed) return;
    try {
      final db = Supabase.instance.client;
      final billRows = await db.from('ukt_bills').select().order('id');
      final payRows = await db.from('ukt_payments').select().order('id');
      final relRows = await db.from('ukt_reliefs').select().order('id');
      if (_disposed) return;

      _bills.clear();
      _payments.clear();
      _reliefs.clear();
      _penalties.clear();
      _installmentPlans.clear();

      for (final r in billRows) {
        final id = r['id'] as String;
        _bills[id] = UktBill(
          id: id,
          studentId: r['student_id'] as String,
          studentName: r['student_name'] as String,
          program: r['program'] as String,
          semester: (r['semester'] as num).toInt(),
          period: r['period'] as String,
          amount: (r['amount'] as num).toInt(),
          dueDate: DateTime.parse(r['due_date'] as String),
          note: (r['note'] as String?) ?? '',
          installmentApproved: (r['installment_approved'] as bool?) ?? false,
        );
        final penalty = (r['penalty'] as num?)?.toInt() ?? 0;
        if (penalty > 0) _penalties[id] = penalty;
        final plan = (r['installment_count'] as num?)?.toInt() ?? 1;
        if (plan > 1) _installmentPlans[id] = plan;
        _billSeq = _maxSeq(_billSeq, id);
      }

      for (final r in payRows) {
        final id = r['id'] as String;
        _payments[id] = UktPayment(
          id: id,
          billId: r['bill_id'] as String,
          amount: (r['amount'] as num).toInt(),
          method: PaymentMethod.values.firstWhere(
            (m) => m.name == r['method'],
            orElse: () => PaymentMethod.virtualAccount,
          ),
          paidAt: DateTime.parse(r['paid_at'] as String),
          recordedBy: r['recorded_by'] as String,
          reference: (r['reference'] as String?) ?? '',
          status: PaymentStatus.values.firstWhere(
            (s) => s.name == r['status'],
            orElse: () => PaymentStatus.pending,
          ),
          reviewedBy: r['reviewed_by'] as String?,
          reviewedAt: r['reviewed_at'] == null
              ? null
              : DateTime.parse(r['reviewed_at'] as String),
          reviewNote: (r['review_note'] as String?) ?? '',
        );
        _paymentSeq = _maxSeq(_paymentSeq, id);
      }

      for (final r in relRows) {
        final id = r['id'] as String;
        _reliefs[id] = UktRelief(
          id: id,
          billId: r['bill_id'] as String,
          type: ReliefType.values.firstWhere(
            (t) => t.name == r['type'],
            orElse: () => ReliefType.installment,
          ),
          reason: r['reason'] as String,
          recordedBy: r['recorded_by'] as String,
          recordedAt: DateTime.parse(r['recorded_at'] as String),
          status: ReliefStatus.values.firstWhere(
            (s) => s.name == r['status'],
            orElse: () => ReliefStatus.pending,
          ),
          decidedBy: r['decided_by'] as String?,
          decidedAt: r['decided_at'] == null
              ? null
              : DateTime.parse(r['decided_at'] as String),
          decisionNote: (r['decision_note'] as String?) ?? '',
        );
        _reliefSeq = _maxSeq(_reliefSeq, id);
      }
      _changed();
    } catch (e) {
      debugPrint('Supabase fetch error: $e');
    }
  }

  int _maxSeq(int current, String id) {
    final numPart = int.tryParse(id.split('-').last) ?? 0;
    return numPart > current ? numPart : current;
  }

  // ---------------------------------------------------------------- Tagihan

  List<UktBill> get bills {
    _check();
    return _bills.values.toList().reversed.toList();
  }

  UktBill billById(String id) {
    _check();
    final row = _bills[id];
    if (row == null) throw const FinanceException('Tagihan tidak ditemukan.');
    return row;
  }

  int penaltyOf(UktBill bill) => _penalties[bill.id] ?? 0;

  int totalDue(UktBill bill) => bill.amount + penaltyOf(bill);

  int paidAmount(UktBill bill) => _payments.values
      .where((p) => p.billId == bill.id && p.status == PaymentStatus.verified)
      .fold(0, (sum, p) => sum + p.amount);

  int pendingAmount(UktBill bill) => _payments.values
      .where((p) => p.billId == bill.id && p.status == PaymentStatus.pending)
      .fold(0, (sum, p) => sum + p.amount);

  int outstanding(UktBill bill) => totalDue(bill) - paidAmount(bill);

  int payable(UktBill bill) =>
      totalDue(bill) - paidAmount(bill) - pendingAmount(bill);

  BillStatus statusOf(UktBill bill) {
    final paid = paidAmount(bill);
    if (paid >= totalDue(bill)) return BillStatus.paid;
    final deadline = DateTime(
      bill.dueDate.year,
      bill.dueDate.month,
      bill.dueDate.day,
      23,
      59,
      59,
    );
    if (_now().isAfter(deadline)) return BillStatus.overdue;
    return paid > 0 ? BillStatus.partial : BillStatus.unpaid;
  }

  UktBill createBill({
    required String studentId,
    required String studentName,
    required String program,
    required int semester,
    required String period,
    required int amount,
    required DateTime dueDate,
    String note = '',
  }) {
    _check();
    final nim = studentId.trim();
    if (!RegExp(r'^\d{6,20}$').hasMatch(nim)) {
      throw const FinanceException('NIM harus berupa angka, minimal 6 digit.');
    }
    if (studentName.trim().isEmpty) {
      throw const FinanceException('Nama mahasiswa wajib diisi.');
    }
    if (program.trim().isEmpty) {
      throw const FinanceException('Program studi wajib diisi.');
    }
    if (period.trim().isEmpty) {
      throw const FinanceException('Periode wajib diisi.');
    }
    if (semester < 1 || semester > 14) {
      throw const FinanceException('Semester harus antara 1 dan 14.');
    }
    if (amount <= 0) {
      throw const FinanceException('Nominal harus lebih dari nol.');
    }
    final duplicate = _bills.values.any(
      (b) => b.studentId == nim && b.period == period.trim(),
    );
    if (duplicate) {
      throw const FinanceException(
        'Mahasiswa ini sudah memiliki tagihan pada periode yang sama.',
      );
    }
    final id = 'UKT-${(++_billSeq).toString().padLeft(4, '0')}';
    final row = UktBill(
      id: id,
      studentId: nim,
      studentName: studentName.trim(),
      program: program.trim(),
      semester: semester,
      period: period.trim(),
      amount: amount,
      dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
      note: note.trim(),
    );
    _bills[id] = row;
    _syncWrite(
      (db) => db.from('ukt_bills').insert({
        'id': row.id,
        'student_id': row.studentId,
        'student_name': row.studentName,
        'program': row.program,
        'semester': row.semester,
        'period': row.period,
        'amount': row.amount,
        'penalty': 0,
        'due_date': row.dueDate.toIso8601String().split('T').first,
        'note': row.note,
        'installment_approved': row.installmentApproved,
        'installment_count': 1,
      }),
    );
    _changed();
    return row;
  }

  void setPenalty(String billId, int amount) {
    _check();
    final bill = billById(billId);
    if (statusOf(bill) != BillStatus.overdue) {
      throw const FinanceException(
        'Denda hanya dapat ditambahkan pada tagihan yang sudah lewat tempo.',
      );
    }
    if (amount < 0) {
      throw const FinanceException('Nominal denda tidak boleh negatif.');
    }
    if (amount == 0) {
      _penalties.remove(billId);
    } else {
      _penalties[billId] = amount;
    }
    _syncWrite(
      (db) => db.from('ukt_bills').update({'penalty': amount}).eq('id', billId),
    );
    _changed();
  }

  // ------------------------------------------------------------- Pembayaran

  List<UktPayment> paymentsFor(String billId) {
    _check();
    return _payments.values
        .where((p) => p.billId == billId)
        .toList()
        .reversed
        .toList();
  }

  List<UktPayment> get pendingPayments {
    _check();
    return _payments.values
        .where((p) => p.status == PaymentStatus.pending)
        .toList();
  }

  List<UktPayment> get payments {
    _check();
    return _payments.values.toList().reversed.toList();
  }

  UktPayment recordPayment({
    required String billId,
    required int amount,
    required PaymentMethod method,
    required DateTime paidAt,
    String reference = '',
  }) {
    final user = actor;
    final target = billById(billId);
    final ref = reference.trim();
    if (amount <= 0) {
      throw const FinanceException('Nominal harus lebih dari nol.');
    }
    final room = payable(target);
    if (room <= 0) {
      throw const FinanceException(
        'Tagihan ini sudah lunas atau seluruh sisanya sedang menunggu verifikasi.',
      );
    }
    if (amount > room) {
      throw FinanceException(
        'Nominal melebihi sisa yang dapat dicatat (${rupiah(room)}).',
      );
    }
    if (amount < room && !target.installmentApproved) {
      throw FinanceException(
        'Pembayaran sebagian ditolak karena cicilan belum disetujui. '
        'Catat pelunasan ${rupiah(room)} atau setujui cicilan lebih dulu.',
      );
    }
    if (method.needsReference && ref.isEmpty) {
      throw const FinanceException('Nomor referensi bank wajib diisi.');
    }
    if (ref.isNotEmpty) {
      final used = _payments.values.any(
        (p) =>
            p.reference.toLowerCase() == ref.toLowerCase() &&
            p.status != PaymentStatus.rejected,
      );
      if (used) {
        throw const FinanceException(
          'Nomor referensi ini sudah dipakai pada pembayaran lain.',
        );
      }
    }
    final id = 'PAY-${(++_paymentSeq).toString().padLeft(4, '0')}';
    final row = UktPayment(
      id: id,
      billId: billId,
      amount: amount,
      method: method,
      paidAt: paidAt,
      recordedBy: user.nim,
      reference: ref,
    );
    _payments[id] = row;
    _syncWrite(
      (db) => db.from('ukt_payments').insert({
        'id': row.id,
        'bill_id': row.billId,
        'amount': row.amount,
        'method': row.method.name,
        'paid_at': row.paidAt.toIso8601String(),
        'recorded_by': row.recordedBy,
        'reference': row.reference,
        'status': row.status.name,
      }),
    );
    _changed();
    return row;
  }

  void verifyPayment(String id) {
    final user = actor;
    final row = _pendingPayment(id);
    if (row.recordedBy == user.nim) {
      throw const FinanceException(
        'Pembayaran harus diverifikasi akun lain, bukan pencatatnya.',
      );
    }
    final at = _now();
    _payments[id] = row.review(
      status: PaymentStatus.verified,
      by: user.nim,
      at: at,
    );
    _syncWrite(
      (db) => db
          .from('ukt_payments')
          .update({
            'status': PaymentStatus.verified.name,
            'reviewed_by': user.nim,
            'reviewed_at': at.toIso8601String(),
          })
          .eq('id', id),
    );
    _changed();
  }

  int verifyAllPending() {
    final user = actor;
    final targets = _payments.values
        .where(
          (p) => p.status == PaymentStatus.pending && p.recordedBy != user.nim,
        )
        .toList();
    if (targets.isEmpty) {
      throw const FinanceException(
        'Tidak ada transaksi VA yang dapat diverifikasi.',
      );
    }
    final at = _now();
    for (final row in targets) {
      _payments[row.id] = row.review(
        status: PaymentStatus.verified,
        by: user.nim,
        at: at,
      );
      _syncWrite(
        (db) => db
            .from('ukt_payments')
            .update({
              'status': PaymentStatus.verified.name,
              'reviewed_by': user.nim,
              'reviewed_at': at.toIso8601String(),
            })
            .eq('id', row.id),
      );
    }
    _changed();
    return targets.length;
  }

  void rejectPayment(String id, String note) {
    final user = actor;
    final row = _pendingPayment(id);
    if (note.trim().isEmpty) {
      throw const FinanceException('Alasan penolakan wajib diisi.');
    }
    final at = _now();
    _payments[id] = row.review(
      status: PaymentStatus.rejected,
      by: user.nim,
      at: at,
      note: note.trim(),
    );
    _syncWrite(
      (db) => db
          .from('ukt_payments')
          .update({
            'status': PaymentStatus.rejected.name,
            'reviewed_by': user.nim,
            'reviewed_at': at.toIso8601String(),
            'review_note': note.trim(),
          })
          .eq('id', id),
    );
    _changed();
  }

  UktPayment _pendingPayment(String id) {
    final row = _payments[id];
    if (row == null) {
      throw const FinanceException('Pembayaran tidak ditemukan.');
    }
    if (row.status != PaymentStatus.pending) {
      throw const FinanceException('Pembayaran ini sudah diproses.');
    }
    return row;
  }

  // --------------------------------------------------- Cicilan & penundaan

  List<UktRelief> get reliefs {
    _check();
    return _reliefs.values.toList().reversed.toList();
  }

  UktRelief recordRelief({
    required String billId,
    required ReliefType type,
    required String reason,
  }) {
    final user = actor;
    final target = billById(billId);
    if (reason.trim().isEmpty) {
      throw const FinanceException('Alasan pengajuan wajib diisi.');
    }
    if (statusOf(target) == BillStatus.paid) {
      throw const FinanceException('Tagihan ini sudah lunas.');
    }
    final open = _reliefs.values.any(
      (r) => r.billId == billId && r.status == ReliefStatus.pending,
    );
    if (open) {
      throw const FinanceException(
        'Masih ada pengajuan yang menunggu keputusan untuk tagihan ini.',
      );
    }
    final id = 'REL-${(++_reliefSeq).toString().padLeft(4, '0')}';
    final row = UktRelief(
      id: id,
      billId: billId,
      type: type,
      reason: reason.trim(),
      recordedBy: user.nim,
      recordedAt: _now(),
    );
    _reliefs[id] = row;
    _syncWrite(
      (db) => db.from('ukt_reliefs').insert({
        'id': row.id,
        'bill_id': row.billId,
        'type': row.type.name,
        'reason': row.reason,
        'recorded_by': row.recordedBy,
        'recorded_at': row.recordedAt.toIso8601String(),
        'status': row.status.name,
      }),
    );
    _changed();
    return row;
  }

  void decideRelief(
    String id, {
    required bool approve,
    String note = '',
    DateTime? newDueDate,
  }) {
    final user = actor;
    final row = _reliefs[id];
    if (row == null) throw const FinanceException('Pengajuan tidak ditemukan.');
    if (row.status != ReliefStatus.pending) {
      throw const FinanceException('Pengajuan ini sudah diputuskan.');
    }
    if (row.recordedBy == user.nim) {
      throw const FinanceException(
        'Pengajuan harus diputuskan akun lain, bukan pencatatnya.',
      );
    }
    if (!approve && note.trim().isEmpty) {
      throw const FinanceException('Alasan penolakan wajib diisi.');
    }
    final target = billById(row.billId);
    if (approve) {
      if (row.type == ReliefType.deferral) {
        final due = newDueDate;
        if (due == null) {
          throw const FinanceException(
            'Tanggal jatuh tempo baru wajib dipilih.',
          );
        }
        final day = DateTime(due.year, due.month, due.day);
        if (!day.isAfter(target.dueDate)) {
          throw const FinanceException(
            'Jatuh tempo baru harus setelah jatuh tempo saat ini.',
          );
        }
        _bills[target.id] = target.copyWith(dueDate: day);
        _syncWrite(
          (db) => db
              .from('ukt_bills')
              .update({'due_date': day.toIso8601String().split('T').first})
              .eq('id', target.id),
        );
      } else {
        _bills[target.id] = target.copyWith(installmentApproved: true);
        _syncWrite(
          (db) => db
              .from('ukt_bills')
              .update({'installment_approved': true})
              .eq('id', target.id),
        );
      }
    }
    final at = _now();
    final status = approve ? ReliefStatus.approved : ReliefStatus.rejected;
    _reliefs[id] = row.decide(
      status: status,
      by: user.nim,
      at: at,
      note: note.trim(),
    );
    _syncWrite(
      (db) => db
          .from('ukt_reliefs')
          .update({
            'status': status.name,
            'decided_by': user.nim,
            'decided_at': at.toIso8601String(),
            'decision_note': note.trim(),
          })
          .eq('id', id),
    );
    _changed();
  }

  // --------------------------------------------------- Akses Mahasiswa (VA)

  void ensureDemoData() {
    if (!SupabaseConfig.isConfigured && _bills.isEmpty) _seedDemoData();
  }

  List<UktBill> get studentBills {
    final user = _studentActor;
    ensureDemoData();
    return _bills.values
        .where((b) => b.studentId == user.nim)
        .toList()
        .reversed
        .toList();
  }

  List<UktPayment> studentPaymentsFor(String billId) {
    final user = _studentActor;
    final bill = _bills[billId];
    if (bill == null || bill.studentId != user.nim) {
      throw const FinanceException('Tagihan tidak ditemukan.');
    }
    return _payments.values
        .where((p) => p.billId == billId)
        .toList()
        .reversed
        .toList();
  }

  int installmentCount(String billId) => _installmentPlans[billId] ?? 1;

  void setInstallmentPlan(String billId, int count) {
    final user = _studentActor;
    final bill = _bills[billId];
    if (bill == null || bill.studentId != user.nim) {
      throw const FinanceException('Tagihan tidak ditemukan.');
    }
    if (count < 1 || count > 3) {
      throw const FinanceException('Pilihan cicilan hanya 1x, 2x, atau 3x.');
    }
    final hasAnyPayment = _payments.values.any(
      (p) => p.billId == billId && p.status != PaymentStatus.rejected,
    );
    if (hasAnyPayment) {
      throw const FinanceException(
        'Skema cicilan tidak bisa diubah karena sudah ada pembayaran.',
      );
    }
    _installmentPlans[billId] = count;
    _syncWrite(
      (db) => db
          .from('ukt_bills')
          .update({'installment_count': count})
          .eq('id', billId),
    );
    _changed();
  }

  int nextInstallmentAmount(UktBill bill) {
    final room = payable(bill);
    if (room <= 0) return 0;
    final count = installmentCount(bill.id);
    if (count <= 1) return room;
    final activePayments = _payments.values
        .where((p) => p.billId == bill.id && p.status != PaymentStatus.rejected)
        .length;
    final remainingTerms = count - activePayments;
    if (remainingTerms <= 1) return room;
    return (room / remainingTerms).ceil();
  }

  UktPayment payStudentVa(String billId) {
    final user = _studentActor;
    final bill = _bills[billId];
    if (bill == null || bill.studentId != user.nim) {
      throw const FinanceException('Tagihan tidak ditemukan.');
    }
    final amount = nextInstallmentAmount(bill);
    if (amount <= 0) {
      throw const FinanceException(
        'Tagihan sudah lunas atau sedang menunggu verifikasi VA.',
      );
    }
    final seq = ++_paymentSeq;
    final id = 'PAY-${seq.toString().padLeft(4, '0')}';
    final row = UktPayment(
      id: id,
      billId: billId,
      amount: amount,
      method: PaymentMethod.virtualAccount,
      paidAt: _now(),
      recordedBy: user.nim,
      reference: 'VA-${bill.studentId}-$seq',
    );
    _payments[id] = row;
    _syncWrite(
      (db) => db.from('ukt_payments').insert({
        'id': row.id,
        'bill_id': row.billId,
        'amount': row.amount,
        'method': row.method.name,
        'paid_at': row.paidAt.toIso8601String(),
        'recorded_by': row.recordedBy,
        'reference': row.reference,
        'status': row.status.name,
      }),
    );
    _changed();
    return row;
  }

  // ---------------------------------------------------------------- Laporan

  FinanceSummary get summary {
    _check();
    var billed = 0, paid = 0, pending = 0, overdue = 0;
    final counts = {for (final s in BillStatus.values) s: 0};
    for (final b in _bills.values) {
      final total = totalDue(b);
      final p = paidAmount(b);
      final status = statusOf(b);
      billed += total;
      paid += p;
      pending += pendingAmount(b);
      if (status == BillStatus.overdue) overdue += total - p;
      counts[status] = counts[status]! + 1;
    }
    return FinanceSummary(
      billed: billed,
      paid: paid,
      pendingAmount: pending,
      overdueAmount: overdue,
      countByStatus: counts,
      pendingPayments: _payments.values
          .where((p) => p.status == PaymentStatus.pending)
          .length,
      pendingReliefs: _reliefs.values
          .where((r) => r.status == ReliefStatus.pending)
          .length,
    );
  }

  List<ProgramRecap> get recapByProgram {
    _check();
    final grouped = <String, List<UktBill>>{};
    for (final b in _bills.values) {
      grouped.putIfAbsent(b.program, () => []).add(b);
    }
    final rows = [
      for (final entry in grouped.entries)
        ProgramRecap(
          program: entry.key,
          billCount: entry.value.length,
          billed: entry.value.fold(0, (s, b) => s + totalDue(b)),
          paid: entry.value.fold(0, (s, b) => s + paidAmount(b)),
        ),
    ]..sort((a, b) => a.program.compareTo(b.program));
    return rows;
  }

  String exportCsv() {
    _check();
    String cell(Object? v) {
      final s = '$v';
      return s.contains(RegExp('[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    final lines = <String>[
      'ID,NIM,Nama,Program Studi,Periode,Nominal,Denda,Terbayar,Sisa,Jatuh Tempo,Status',
    ];
    for (final b in _bills.values) {
      lines.add(
        [
          b.id,
          b.studentId,
          b.studentName,
          b.program,
          b.period,
          b.amount,
          penaltyOf(b),
          paidAmount(b),
          outstanding(b),
          financeDate(b.dueDate),
          statusOf(b).label,
        ].map(cell).join(','),
      );
    }
    return lines.join('\n');
  }

  void loadDemoData() {
    _check();
    if (SupabaseConfig.isConfigured) {
      unawaited(syncFromSupabase());
      return;
    }
    if (_bills.isNotEmpty) return;
    _seedDemoData();
    _changed();
  }

  void _seedDemoData() {
    final today = _now();
    DateTime inDays(int n) =>
        DateTime(today.year, today.month, today.day).add(Duration(days: n));
    const period = 'Ganjil 2026/2027';
    const rows = [
      ('20240801001', 'Mahasiswa Uji 1', 'Teknik Informatika', 3, 6500000),
      ('20240801002', 'Mahasiswa Uji 2', 'Teknik Informatika', 3, 6500000),
      ('20240801003', 'Mahasiswa Uji 3', 'Sistem Informasi', 3, 6000000),
      ('20240801004', 'Mahasiswa Uji 4', 'Sistem Informasi', 3, 6000000),
      ('20240801005', 'Mahasiswa Uji 5', 'Sistem Informasi', 3, 6000000),
      ('20230801006', 'Mahasiswa Uji 6', 'Teknik Informatika', 5, 7000000),
    ];
    for (final r in rows) {
      final id = 'UKT-${(++_billSeq).toString().padLeft(4, '0')}';
      _bills[id] = UktBill(
        id: id,
        studentId: r.$1,
        studentName: r.$2,
        program: r.$3,
        semester: r.$4,
        period: period,
        amount: r.$5,
        dueDate: inDays(r == rows[5] ? -10 : 21),
      );
    }
    void pay(String billId, int amount, String ref, {bool verified = false}) {
      final id = 'PAY-${(++_paymentSeq).toString().padLeft(4, '0')}';
      final base = UktPayment(
        id: id,
        billId: billId,
        amount: amount,
        method: PaymentMethod.virtualAccount,
        paidAt: today,
        recordedBy: 'SISTEM',
        reference: ref,
      );
      _payments[id] = verified
          ? base.review(status: PaymentStatus.verified, by: 'SISTEM', at: today)
          : base;
    }

    pay('UKT-0001', 6500000, 'VA-0001', verified: true);
    pay('UKT-0002', 6500000, 'VA-0002');
    pay('UKT-0003', 6000000, 'VA-0003', verified: true);
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
