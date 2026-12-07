// Menu Tagihan UKT: daftar, pencarian, pembuatan tagihan, dan pencatatan pembayaran.

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import '../dashboard/dashboard_widgets.dart';
import 'finance_models.dart';
import 'finance_relief.dart';
import 'finance_repository.dart';
import 'finance_widgets.dart';

class FinanceBillsView extends StatefulWidget {
  const FinanceBillsView({super.key, required this.repository});
  final FinanceRepository repository;

  @override
  State<FinanceBillsView> createState() => _FinanceBillsViewState();
}

class _FinanceBillsViewState extends State<FinanceBillsView> {
  final _search = TextEditingController();
  BillStatus? _filter;

  FinanceRepository get repo => widget.repository;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<UktBill> _visible() {
    final query = _search.text.trim().toLowerCase();
    return repo.bills.where((b) {
      if (_filter != null && repo.statusOf(b) != _filter) return false;
      if (query.isEmpty) return true;
      return b.studentName.toLowerCase().contains(query) ||
          b.studentId.contains(query) ||
          b.id.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _create() async {
    final messenger = ScaffoldMessenger.of(context);
    final created = await showPixelDialog<bool>(
      context,
      title: 'TAGIHAN BARU',
      child: _BillForm(repository: repo),
    );
    if (created == true) {
      messenger.showSnackBar(const SnackBar(content: Text('Tagihan dibuat.')));
    }
  }

  void _detail(String id) => showPixelDialog<void>(
    context,
    title: 'DETAIL $id',
    child: _BillDetail(repository: repo, billId: id),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repo,
    builder: (context, _) {
      final rows = _visible();
      return DashboardPanel(
        title: 'TAGIHAN UKT',
        icon: Icons.receipt_long_outlined,
        action: DashboardAction('Buat tagihan', _create, icon: Icons.add),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                hintText: 'Cari nama, NIM, atau kode tagihan',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            PixelChoice<BillStatus?>(
              options: const [null, ...BillStatus.values],
              selected: _filter,
              labelOf: (s) => s?.label ?? 'Semua',
              onChanged: (v) => setState(() => _filter = v),
            ),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              DashboardEmpty(
                title: repo.bills.isEmpty
                    ? 'Belum ada tagihan'
                    : 'Tidak ada tagihan yang cocok',
                message: repo.bills.isEmpty
                    ? 'Buat tagihan baru atau muat data simulasi.'
                    : 'Ubah kata kunci atau filter status.',
                icon: Icons.receipt_long_outlined,
              ),
            if (repo.bills.isEmpty)
              Align(
                alignment: Alignment.center,
                child: DashboardAction(
                  'Muat data simulasi',
                  () => runFinance(context, repo.loadDemoData),
                  icon: Icons.science_outlined,
                ),
              ),
            for (final bill in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _BillTile(
                  repository: repo,
                  bill: bill,
                  onTap: () => _detail(bill.id),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _BillTile extends StatelessWidget {
  const _BillTile({
    required this.repository,
    required this.bill,
    required this.onTap,
  });
  final FinanceRepository repository;
  final UktBill bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = repository.statusOf(bill);
    final paid = repository.paidAmount(bill);
    return PixelTapSurface(
      label: 'Tagihan ${bill.studentName}, ${status.label}',
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.studentName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${bill.studentId} · ${bill.program} · Smt ${bill.semester}',
                      style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InfoChip(status.label, color: billColor(status)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              Text(rupiah(bill.amount), style: const TextStyle(fontSize: 12)),
              Text(
                'Sisa ${rupiah(bill.amount - paid)}',
                style: TextStyle(fontSize: 12, color: billColor(status)),
              ),
              Text(
                'Tempo ${financeDate(bill.dueDate)}',
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PixelProgress(
            value: bill.amount == 0 ? 0 : paid / bill.amount,
            color: billColor(status) == AppTheme.muted
                ? AppTheme.green
                : billColor(status),
          ),
        ],
      ),
    );
  }
}

/// Rincian satu tagihan beserta riwayat pembayarannya.
class _BillDetail extends StatelessWidget {
  const _BillDetail({required this.repository, required this.billId});
  final FinanceRepository repository;
  final String billId;

  Widget _line(String label, String value, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final UktBill bill;
      try {
        bill = repository.billById(billId);
      } on FinanceException catch (e) {
        return Text(e.message);
      }
      final status = repository.statusOf(bill);
      final payments = repository.paymentsFor(bill.id);
      final canPay = repository.payable(bill) > 0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(bill.studentName, style: AppTheme.pixel(10)),
          const SizedBox(height: 6),
          Text(
            '${bill.studentId} · ${bill.program} · Semester ${bill.semester}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoChip(status.label, color: billColor(status)),
              if (bill.installmentApproved)
                const InfoChip('Cicilan disetujui', color: AppTheme.blue),
            ],
          ),
          const SizedBox(height: 12),
          _line('Periode', bill.period),
          _line('Jatuh tempo', financeDate(bill.dueDate)),
          _line('Nominal', rupiah(bill.amount)),
          _line('Terverifikasi', rupiah(repository.paidAmount(bill))),
          _line('Menunggu verifikasi', rupiah(repository.pendingAmount(bill))),
          _line(
            'Sisa tagihan',
            rupiah(repository.outstanding(bill)),
            color: billColor(status),
          ),
          if (bill.note.isNotEmpty) _line('Catatan', bill.note),
          const SizedBox(height: 16),
          Text('RIWAYAT PEMBAYARAN', style: AppTheme.pixel(7, color: AppTheme.blue)),
          const SizedBox(height: 8),
          if (payments.isEmpty)
            const Text(
              'Belum ada pembayaran dicatat.',
              style: TextStyle(fontSize: 11, color: AppTheme.muted),
            ),
          for (final p in payments)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFDBE4E6), width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          rupiah(p.amount),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      InfoChip(p.status.label, color: paymentColor(p.status)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${p.id} · ${p.method.label}'
                    '${p.reference.isEmpty ? '' : ' · ${p.reference}'}\n'
                    '${financeDate(p.paidAt)} · dicatat ${p.recordedBy}'
                    '${p.reviewedBy == null ? '' : ' · diproses ${p.reviewedBy}'}'
                    '${p.reviewNote.isEmpty ? '' : '\nCatatan: ${p.reviewNote}'}',
                    style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                style: financeButton(),
                onPressed: canPay
                    ? () => showPixelDialog<void>(
                        context,
                        title: 'CATAT PEMBAYARAN',
                        child: _PaymentForm(repository: repository, billId: bill.id),
                      )
                    : null,
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('Catat pembayaran'),
              ),
              OutlinedButton.icon(
                style: financeOutline(),
                onPressed: status == BillStatus.paid
                    ? null
                    : () => showReliefForm(context, repository, billId: bill.id),
                icon: const Icon(Icons.event_repeat, size: 18),
                label: const Text('Ajukan keringanan'),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _BillForm extends StatefulWidget {
  const _BillForm({required this.repository});
  final FinanceRepository repository;
  @override
  State<_BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<_BillForm> {
  final _key = GlobalKey<FormState>();
  final _nim = TextEditingController();
  final _name = TextEditingController();
  final _semester = TextEditingController(text: '1');
  late final _period = TextEditingController(
    text: currentFinancePeriod(widget.repository.now),
  );
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _program = financePrograms.first;
  late DateTime _due = widget.repository.now.add(const Duration(days: 30));
  String? _error;

  @override
  void dispose() {
    for (final c in [_nim, _name, _semester, _period, _amount, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null;

  void _submit() {
    if (!_key.currentState!.validate()) return;
    final error = tryFinance(
      () => widget.repository.createBill(
        studentId: _nim.text,
        studentName: _name.text,
        program: _program,
        semester: int.parse(_semester.text.trim()),
        period: _period.text,
        amount: parseRupiah(_amount.text)!,
        dueDate: _due,
        note: _note.text,
      ),
    );
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _key,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelField(
          label: 'NIM',
          hint: '20240801001',
          controller: _nim,
          validator: _required,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 14),
        PixelField(
          label: 'NAMA MAHASISWA',
          hint: 'Nama sesuai data akademik',
          controller: _name,
          validator: _required,
        ),
        const SizedBox(height: 14),
        LabeledBlock(
          label: 'PROGRAM STUDI',
          child: PixelChoice<String>(
            options: financePrograms,
            selected: _program,
            labelOf: (s) => s,
            onChanged: (v) => setState(() => _program = v),
          ),
        ),
        const SizedBox(height: 14),
        PixelField(
          label: 'SEMESTER',
          hint: '1 sampai 14',
          controller: _semester,
          keyboardType: TextInputType.number,
          validator: (v) {
            final n = int.tryParse((v ?? '').trim());
            return n == null || n < 1 || n > 14 ? 'Isi angka 1 sampai 14.' : null;
          },
        ),
        const SizedBox(height: 14),
        PixelField(
          label: 'PERIODE',
          hint: 'Ganjil 2026/2027',
          controller: _period,
          validator: _required,
        ),
        const SizedBox(height: 14),
        PixelField(
          label: 'NOMINAL (RP)',
          hint: '6500000',
          controller: _amount,
          keyboardType: TextInputType.number,
          validator: (v) {
            final n = parseRupiah(v ?? '');
            return n == null || n <= 0 ? 'Isi nominal berupa angka.' : null;
          },
        ),
        const SizedBox(height: 14),
        DateInput(
          label: 'JATUH TEMPO',
          value: _due,
          onChanged: (d) => setState(() => _due = d),
        ),
        const SizedBox(height: 14),
        PixelField(
          label: 'CATATAN (OPSIONAL)',
          hint: 'Mis. beasiswa, penyesuaian',
          controller: _note,
          validator: (_) => null,
          action: TextInputAction.done,
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          StatusMessage(message: _error!),
        ],
        const SizedBox(height: 18),
        PixelButton(label: 'SIMPAN TAGIHAN', onPressed: _submit),
      ],
    ),
  );
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({required this.repository, required this.billId});
  final FinanceRepository repository;
  final String billId;
  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final _key = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: '${widget.repository.payable(widget.repository.billById(widget.billId))}',
  );
  final _reference = TextEditingController();
  PaymentMethod _method = PaymentMethod.virtualAccount;
  late DateTime _paidAt = widget.repository.now;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    final error = tryFinance(
      () => widget.repository.recordPayment(
        billId: widget.billId,
        amount: parseRupiah(_amount.text)!,
        method: _method,
        paidAt: _paidAt,
        reference: _reference.text,
      ),
    );
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bill = widget.repository.billById(widget.billId);
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${bill.studentName} · ${bill.id}\n'
            'Sisa yang dapat dicatat: ${rupiah(widget.repository.payable(bill))}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          LabeledBlock(
            label: 'METODE',
            child: PixelChoice<PaymentMethod>(
              options: PaymentMethod.values,
              selected: _method,
              labelOf: (m) => m.label,
              onChanged: (v) => setState(() => _method = v),
            ),
          ),
          const SizedBox(height: 14),
          PixelField(
            label: 'NOMINAL (RP)',
            hint: '6500000',
            controller: _amount,
            keyboardType: TextInputType.number,
            validator: (v) {
              final n = parseRupiah(v ?? '');
              return n == null || n <= 0 ? 'Isi nominal berupa angka.' : null;
            },
          ),
          const SizedBox(height: 14),
          PixelField(
            label: 'NO. REFERENSI',
            hint: _method.needsReference ? 'Dari bukti bank' : 'Kosongkan untuk tunai',
            controller: _reference,
            validator: (_) => null,
            action: TextInputAction.done,
          ),
          const SizedBox(height: 14),
          DateInput(
            label: 'TANGGAL BAYAR',
            value: _paidAt,
            lastDate: widget.repository.now,
            onChanged: (d) => setState(() => _paidAt = d),
          ),
          const SizedBox(height: 10),
          const Text(
            'Pembayaran baru berstatus menunggu verifikasi dan belum mengurangi '
            'sisa tagihan sampai akun lain memverifikasinya.',
            style: TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            StatusMessage(message: _error!),
          ],
          const SizedBox(height: 18),
          PixelButton(label: 'CATAT PEMBAYARAN', onPressed: _submit),
        ],
      ),
    );
  }
}
