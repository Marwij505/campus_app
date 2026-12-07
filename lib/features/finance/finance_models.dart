// Data keuangan UKT. Nominal memakai bilangan bulat rupiah agar tidak ada
// selisih pembulatan seperti pada double. Semua data masih simulasi lokal.

/// Kesalahan validasi yang pesannya boleh ditampilkan kepada staf keuangan.
class FinanceException implements Exception {
  const FinanceException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Status tagihan diturunkan dari pembayaran terverifikasi dan tanggal jatuh tempo.
enum BillStatus {
  unpaid('Belum bayar'),
  partial('Dicicil'),
  paid('Lunas'),
  overdue('Lewat tempo');

  const BillStatus(this.label);
  final String label;
}

enum PaymentMethod {
  virtualAccount('Virtual Account'),
  transfer('Transfer bank'),
  cash('Tunai di kasir');

  const PaymentMethod(this.label);
  final String label;

  /// Tunai tidak punya nomor referensi bank.
  bool get needsReference => this != cash;
}

enum PaymentStatus {
  pending('Menunggu verifikasi'),
  verified('Terverifikasi'),
  rejected('Ditolak');

  const PaymentStatus(this.label);
  final String label;
}

enum ReliefType {
  installment('Cicilan'),
  deferral('Penundaan');

  const ReliefType(this.label);
  final String label;
}

enum ReliefStatus {
  pending('Menunggu keputusan'),
  approved('Disetujui'),
  rejected('Ditolak');

  const ReliefStatus(this.label);
  final String label;
}

/// Satu tagihan UKT untuk satu mahasiswa pada satu periode.
class UktBill {
  const UktBill({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.program,
    required this.semester,
    required this.period,
    required this.amount,
    required this.dueDate,
    this.note = '',
    this.installmentApproved = false,
  });

  final String id, studentId, studentName, program, period, note;
  final int semester;

  /// Nominal tagihan dalam rupiah.
  final int amount;
  final DateTime dueDate;

  /// Pembayaran sebagian hanya diterima jika cicilan sudah disetujui.
  final bool installmentApproved;

  UktBill copyWith({DateTime? dueDate, bool? installmentApproved}) => UktBill(
    id: id,
    studentId: studentId,
    studentName: studentName,
    program: program,
    semester: semester,
    period: period,
    amount: amount,
    dueDate: dueDate ?? this.dueDate,
    note: note,
    installmentApproved: installmentApproved ?? this.installmentApproved,
  );
}

class UktPayment {
  const UktPayment({
    required this.id,
    required this.billId,
    required this.amount,
    required this.method,
    required this.paidAt,
    required this.recordedBy,
    this.reference = '',
    this.status = PaymentStatus.pending,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewNote = '',
  });

  final String id, billId, recordedBy, reference, reviewNote;
  final int amount;
  final PaymentMethod method;
  final DateTime paidAt;
  final PaymentStatus status;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  UktPayment review({
    required PaymentStatus status,
    required String by,
    required DateTime at,
    String note = '',
  }) => UktPayment(
    id: id,
    billId: billId,
    amount: amount,
    method: method,
    paidAt: paidAt,
    recordedBy: recordedBy,
    reference: reference,
    status: status,
    reviewedBy: by,
    reviewedAt: at,
    reviewNote: note,
  );
}

/// Pengajuan cicilan atau penundaan yang dicatat staf dari surat permohonan.
class UktRelief {
  const UktRelief({
    required this.id,
    required this.billId,
    required this.type,
    required this.reason,
    required this.recordedBy,
    required this.recordedAt,
    this.status = ReliefStatus.pending,
    this.decidedBy,
    this.decidedAt,
    this.decisionNote = '',
  });

  final String id, billId, reason, recordedBy, decisionNote;
  final ReliefType type;
  final DateTime recordedAt;
  final ReliefStatus status;
  final String? decidedBy;
  final DateTime? decidedAt;

  UktRelief decide({
    required ReliefStatus status,
    required String by,
    required DateTime at,
    String note = '',
  }) => UktRelief(
    id: id,
    billId: billId,
    type: type,
    reason: reason,
    recordedBy: recordedBy,
    recordedAt: recordedAt,
    status: status,
    decidedBy: by,
    decidedAt: at,
    decisionNote: note,
  );
}

/// Ringkasan angka untuk kartu dashboard.
class FinanceSummary {
  const FinanceSummary({
    required this.billed,
    required this.paid,
    required this.pendingAmount,
    required this.overdueAmount,
    required this.countByStatus,
    required this.pendingPayments,
    required this.pendingReliefs,
  });

  final int billed, paid, pendingAmount, overdueAmount;
  final Map<BillStatus, int> countByStatus;
  final int pendingPayments, pendingReliefs;

  int get outstanding => billed - paid;
  int get billCount => countByStatus.values.fold(0, (a, b) => a + b);

  /// Persentase terbayar terhadap total tagihan, 0 sampai 1.
  double get collectionRate => billed == 0 ? 0 : paid / billed;
}

/// Rekap satu program studi untuk menu laporan.
class ProgramRecap {
  const ProgramRecap({
    required this.program,
    required this.billCount,
    required this.billed,
    required this.paid,
  });
  final String program;
  final int billCount, billed, paid;
  int get outstanding => billed - paid;
  double get rate => billed == 0 ? 0 : paid / billed;
}

/// 4500000 menjadi "Rp 4.500.000".
String rupiah(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp $buffer';
}

/// Tanggal dd/mm/yyyy tanpa paket intl.
String financeDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Mengubah "4.500.000" atau "4500000" menjadi angka; null jika bukan angka utuh.
int? parseRupiah(String input) {
  final cleaned = input.replaceAll(RegExp(r'[\s.]'), '').replaceFirst(RegExp('^[Rr][Pp]'), '');
  if (cleaned.isEmpty || !RegExp(r'^\d+$').hasMatch(cleaned)) return null;
  return int.tryParse(cleaned);
}
