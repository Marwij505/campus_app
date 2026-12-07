// Menu Verifikasi Pembayaran: antrean pembayaran yang dicatat dan riwayat keputusan.
// Verifikasi harus dilakukan akun lain dari pencatat agar tidak satu orang
// yang mencatat sekaligus mengesahkan uang masuk.

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../dashboard/dashboard_widgets.dart';
import 'finance_models.dart';
import 'finance_repository.dart';
import 'finance_widgets.dart';

class FinancePaymentsView extends StatelessWidget {
  const FinancePaymentsView({super.key, required this.repository});
  final FinanceRepository repository;

  Future<void> _reject(BuildContext context, UktPayment payment) async {
    final note = await showNoteDialog(
      context,
      title: 'TOLAK PEMBAYARAN',
      label: 'ALASAN PENOLAKAN',
      confirmLabel: 'TOLAK',
    );
    if (note == null || !context.mounted) return;
    runFinance(
      context,
      () => repository.rejectPayment(payment.id, note),
      success: 'Pembayaran ${payment.id} ditolak.',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final pending = repository.pendingPayments;
      final done = repository.payments
          .where((p) => p.status != PaymentStatus.pending)
          .take(10)
          .toList();
      final me = repository.session()?.nim;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardPanel(
            title: 'MENUNGGU VERIFIKASI',
            icon: Icons.fact_check_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pending.isEmpty)
                  const DashboardEmpty(
                    title: 'Antrean kosong',
                    message: 'Tidak ada pembayaran yang menunggu verifikasi.',
                    icon: Icons.task_alt,
                  ),
                for (final p in pending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _PendingTile(
                      repository: repository,
                      payment: p,
                      isOwn: p.recordedBy == me,
                      onVerify: () => runFinance(
                        context,
                        () => repository.verifyPayment(p.id),
                        success: 'Pembayaran ${p.id} diverifikasi.',
                      ),
                      onReject: () => _reject(context, p),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DashboardPanel(
            title: 'RIWAYAT KEPUTUSAN',
            icon: Icons.history,
            child: done.isEmpty
                ? const DashboardEmpty(
                    title: 'Belum ada riwayat',
                    message: 'Pembayaran yang sudah diproses tampil di sini.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final p in done) _HistoryLine(repository: repository, payment: p),
                    ],
                  ),
          ),
        ],
      );
    },
  );
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    required this.repository,
    required this.payment,
    required this.isOwn,
    required this.onVerify,
    required this.onReject,
  });
  final FinanceRepository repository;
  final UktPayment payment;
  final bool isOwn;
  final VoidCallback onVerify, onReject;

  @override
  Widget build(BuildContext context) {
    final bill = repository.billById(payment.billId);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.ink, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${bill.studentName} · ${rupiah(payment.amount)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              InfoChip(payment.status.label, color: paymentColor(payment.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${payment.id} · ${bill.id} · ${bill.studentId}\n'
            '${payment.method.label}'
            '${payment.reference.isEmpty ? '' : ' · ${payment.reference}'}\n'
            'Bayar ${financeDate(payment.paidAt)} · dicatat ${payment.recordedBy}',
            style: const TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          if (isOwn)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Dicatat oleh akun Anda. Verifikasi harus dari akun lain; '
                'Anda tetap dapat membatalkannya dengan menolak.',
                style: TextStyle(fontSize: 10, color: AppTheme.red),
              ),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: financeButton(),
                onPressed: isOwn ? null : onVerify,
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Verifikasi'),
              ),
              OutlinedButton.icon(
                style: financeOutline(),
                onPressed: onReject,
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Tolak'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryLine extends StatelessWidget {
  const _HistoryLine({required this.repository, required this.payment});
  final FinanceRepository repository;
  final UktPayment payment;

  @override
  Widget build(BuildContext context) {
    final bill = repository.billById(payment.billId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              '${payment.id} · ${bill.studentName}\n'
              '${rupiah(payment.amount)} · ${payment.method.label}'
              '${payment.reviewNote.isEmpty ? '' : '\nCatatan: ${payment.reviewNote}'}',
              style: const TextStyle(fontSize: 11),
            ),
          ),
          const SizedBox(width: 8),
          InfoChip(payment.status.label, color: paymentColor(payment.status)),
        ],
      ),
    );
  }
}
