// Uji aturan keuangan UKT tanpa menggambar halaman: akses peran, pembayaran,
// verifikasi dua akun, cicilan, penundaan, dan ringkasan.

import 'package:flutter_test/flutter_test.dart';

import 'package:campus_app/data/student_profile.dart';
import 'package:campus_app/features/finance/finance_models.dart';
import 'package:campus_app/features/finance/finance_repository.dart';

const staffA = StudentProfile(nim: 'KEU001', role: UserRole.finance);
const staffB = StudentProfile(nim: 'KEU002', role: UserRole.finance);
const student = StudentProfile(nim: '20240801001');

void main() {
  late StudentProfile? current;
  late DateTime clock;
  late FinanceRepository repo;

  setUp(() {
    current = staffA;
    clock = DateTime(2026, 12, 7);
    repo = FinanceRepository(session: () => current, now: () => clock);
  });
  tearDown(() => repo.dispose());

  UktBill newBill({int amount = 6000000, DateTime? due}) => repo.createBill(
    studentId: '20240801001',
    studentName: 'Mahasiswa Uji 1',
    program: 'Teknik Informatika',
    semester: 3,
    period: 'Ganjil 2026/2027',
    amount: amount,
    dueDate: due ?? DateTime(2026, 12, 31),
  );

  test('Format dan pembacaan rupiah', () {
    expect(rupiah(0), 'Rp 0');
    expect(rupiah(999), 'Rp 999');
    expect(rupiah(4500000), 'Rp 4.500.000');
    expect(parseRupiah('4.500.000'), 4500000);
    expect(parseRupiah('Rp 6500000'), 6500000);
    expect(parseRupiah('12,5'), isNull);
    expect(parseRupiah(''), isNull);
  });

  test('Akun non-keuangan atau tanpa sesi ditolak', () {
    current = student;
    expect(() => repo.bills, throwsStateError);
    expect(() => repo.summary, throwsStateError);
    current = null;
    expect(() => repo.bills, throwsStateError);
  });

  test('Tagihan divalidasi dan tidak boleh ganda pada periode yang sama', () {
    newBill();
    expect(newBill, throwsA(isA<FinanceException>()));
    expect(
      () => repo.createBill(
        studentId: '20240801002',
        studentName: 'Mahasiswa Uji 2',
        program: 'Sistem Informasi',
        semester: 3,
        period: 'Ganjil 2026/2027',
        amount: 0,
        dueDate: DateTime(2026, 12, 31),
      ),
      throwsA(isA<FinanceException>()),
    );
    expect(
      () => repo.createBill(
        studentId: 'abc',
        studentName: 'X',
        program: 'Sistem Informasi',
        semester: 3,
        period: 'P',
        amount: 1,
        dueDate: DateTime(2026, 12, 31),
      ),
      throwsA(isA<FinanceException>()),
    );
  });

  test('Pembayaran baru belum mengurangi sisa dan harus diverifikasi akun lain', () {
    final bill = newBill();
    final pay = repo.recordPayment(
      billId: bill.id,
      amount: 6000000,
      method: PaymentMethod.transfer,
      paidAt: clock,
      reference: 'TRF-1',
    );
    expect(repo.outstanding(bill), 6000000);
    expect(repo.pendingAmount(bill), 6000000);
    expect(repo.statusOf(bill), BillStatus.unpaid);
    expect(() => repo.verifyPayment(pay.id), throwsA(isA<FinanceException>()));

    current = staffB;
    repo.verifyPayment(pay.id);
    expect(repo.outstanding(bill), 0);
    expect(repo.statusOf(bill), BillStatus.paid);
    expect(() => repo.verifyPayment(pay.id), throwsA(isA<FinanceException>()));
  });

  test('Nominal, referensi, dan pembayaran berlebih dijaga', () {
    final bill = newBill();
    expect(
      () => repo.recordPayment(
        billId: bill.id,
        amount: 7000000,
        method: PaymentMethod.cash,
        paidAt: clock,
      ),
      throwsA(isA<FinanceException>()),
    );
    expect(
      () => repo.recordPayment(
        billId: bill.id,
        amount: 6000000,
        method: PaymentMethod.transfer,
        paidAt: clock,
      ),
      throwsA(isA<FinanceException>()),
    );
    repo.recordPayment(
      billId: bill.id,
      amount: 6000000,
      method: PaymentMethod.transfer,
      paidAt: clock,
      reference: 'TRF-9',
    );
    // Seluruh sisa sudah menunggu verifikasi; catatan kedua ditolak.
    expect(
      () => repo.recordPayment(
        billId: bill.id,
        amount: 1,
        method: PaymentMethod.cash,
        paidAt: clock,
      ),
      throwsA(isA<FinanceException>()),
    );
  });

  test('Referensi yang sama ditolak, tetapi bebas dipakai lagi setelah pembayaran ditolak', () {
    final first = newBill();
    final p = repo.recordPayment(
      billId: first.id,
      amount: 6000000,
      method: PaymentMethod.transfer,
      paidAt: clock,
      reference: 'TRF-DUP',
    );
    final second = repo.createBill(
      studentId: '20240801002',
      studentName: 'Mahasiswa Uji 2',
      program: 'Sistem Informasi',
      semester: 3,
      period: 'Ganjil 2026/2027',
      amount: 6000000,
      dueDate: DateTime(2026, 12, 31),
    );
    UktPayment again() => repo.recordPayment(
      billId: second.id,
      amount: 6000000,
      method: PaymentMethod.transfer,
      paidAt: clock,
      reference: 'trf-dup',
    );
    expect(again, throwsA(isA<FinanceException>()));
    expect(() => repo.rejectPayment(p.id, '  '), throwsA(isA<FinanceException>()));
    repo.rejectPayment(p.id, 'Bukti tidak sesuai');
    expect(repo.outstanding(first), 6000000);
    expect(again().status, PaymentStatus.pending);
  });

  test('Pembayaran sebagian hanya diterima setelah cicilan disetujui akun lain', () {
    final bill = newBill();
    UktPayment half() => repo.recordPayment(
      billId: bill.id,
      amount: 3000000,
      method: PaymentMethod.cash,
      paidAt: clock,
    );
    expect(half, throwsA(isA<FinanceException>()));

    final relief = repo.recordRelief(
      billId: bill.id,
      type: ReliefType.installment,
      reason: 'Surat permohonan orang tua',
    );
    expect(
      () => repo.decideRelief(relief.id, approve: true),
      throwsA(isA<FinanceException>()),
    );
    current = staffB;
    expect(
      () => repo.decideRelief(relief.id, approve: false),
      throwsA(isA<FinanceException>()),
    );
    repo.decideRelief(relief.id, approve: true);
    expect(repo.billById(bill.id).installmentApproved, isTrue);

    final p = half();
    current = staffA;
    repo.verifyPayment(p.id);
    expect(repo.statusOf(bill), BillStatus.partial);
    expect(repo.outstanding(repo.billById(bill.id)), 3000000);
  });

  test('Penundaan memindahkan jatuh tempo dan mengakhiri status lewat tempo', () {
    final bill = newBill(due: DateTime(2026, 12, 10));
    clock = DateTime(2026, 12, 11);
    expect(repo.statusOf(bill), BillStatus.overdue);

    final relief = repo.recordRelief(
      billId: bill.id,
      type: ReliefType.deferral,
      reason: 'Menunggu pencairan beasiswa',
    );
    current = staffB;
    expect(
      () => repo.decideRelief(
        relief.id,
        approve: true,
        newDueDate: DateTime(2026, 12, 1),
      ),
      throwsA(isA<FinanceException>()),
    );
    repo.decideRelief(relief.id, approve: true, newDueDate: DateTime(2027, 1, 15));
    final updated = repo.billById(bill.id);
    expect(updated.dueDate, DateTime(2027, 1, 15));
    expect(repo.statusOf(updated), BillStatus.unpaid);
  });

  test('Jatuh tempo berlaku sampai akhir hari tanggal tersebut', () {
    final bill = newBill(due: DateTime(2026, 12, 7));
    clock = DateTime(2026, 12, 7, 20);
    expect(repo.statusOf(bill), BillStatus.unpaid);
    clock = DateTime(2026, 12, 8, 0, 1);
    expect(repo.statusOf(bill), BillStatus.overdue);
  });

  test('Data simulasi, ringkasan, dan CSV konsisten', () {
    expect(repo.summary.billCount, 0);
    expect(repo.summary.collectionRate, 0);
    repo.loadDemoData();
    repo.loadDemoData(); // Pemanggilan kedua tidak menggandakan data.
    final s = repo.summary;
    expect(repo.bills.length, 6);
    expect(s.billed, 38000000);
    expect(s.paid, 12500000);
    expect(s.outstanding, 25500000);
    expect(s.pendingPayments, 1);
    expect(s.overdueAmount, 7000000);
    expect(s.countByStatus[BillStatus.paid], 2);
    expect(s.countByStatus[BillStatus.overdue], 1);
    expect(s.countByStatus[BillStatus.unpaid], 3);
    expect(repo.recapByProgram.map((r) => r.program), [
      'Sistem Informasi',
      'Teknik Informatika',
    ]);

    final lines = repo.exportCsv().split('\n');
    expect(lines.length, 7);
    expect(lines.first, startsWith('ID,NIM,Nama'));
  });

  test('CSV memberi tanda kutip pada sel yang berisi koma', () {
    repo.createBill(
      studentId: '20240801009',
      studentName: 'Uji, Koma',
      program: 'Teknik Informatika',
      semester: 1,
      period: 'Ganjil 2026/2027',
      amount: 1000,
      dueDate: DateTime(2026, 12, 31),
    );
    expect(repo.exportCsv(), contains('"Uji, Koma"'));
  });
}
