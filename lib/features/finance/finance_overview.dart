// Menu Ringkasan: angka utama, tingkat pembayaran, dan hal yang perlu ditindak.

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../dashboard/dashboard_widgets.dart';
import 'finance_models.dart';
import 'finance_repository.dart';
import 'finance_widgets.dart';

class FinanceOverview extends StatelessWidget {
  const FinanceOverview({
    super.key,
    required this.repository,
    required this.onOpenBills,
    required this.onOpenPayments,
    required this.onOpenRelief,
  });
  final FinanceRepository repository;
  final VoidCallback onOpenBills, onOpenPayments, onOpenRelief;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final s = repository.summary;
      if (s.billCount == 0) {
        return DashboardPanel(
          title: 'RINGKASAN UKT',
          icon: Icons.insights_outlined,
          child: Column(
            children: [
              const DashboardEmpty(
                title: 'Belum ada tagihan UKT',
                message: 'Data belum tersedia. Buat tagihan pertama atau muat data simulasi untuk mencoba dashboard.',
                icon: Icons.receipt_long_outlined,
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  DashboardAction('Buat tagihan', onOpenBills, icon: Icons.add),
                  DashboardAction(
                    'Muat data simulasi',
                    () => runFinance(context, repository.loadDemoData),
                    icon: Icons.science_outlined,
                  ),
                ],
              ),
            ],
          ),
        );
      }
      final recent = repository.payments.take(5).toList();
      final overdueCount = s.countByStatus[BillStatus.overdue] ?? 0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResponsiveCards(
            minWidth: 200,
            children: [
              FinanceStat(
                label: 'TOTAL TAGIHAN',
                value: rupiah(s.billed),
                caption: '${s.billCount} tagihan',
              ),
              FinanceStat(
                label: 'TERVERIFIKASI',
                value: rupiah(s.paid),
                color: const Color(0xFF159743),
                caption: s.pendingAmount > 0
                    ? '${rupiah(s.pendingAmount)} menunggu verifikasi'
                    : 'Tidak ada yang menunggu',
              ),
              FinanceStat(
                label: 'SISA TAGIHAN',
                value: rupiah(s.outstanding),
                caption: 'Belum terverifikasi',
              ),
              FinanceStat(
                label: 'LEWAT TEMPO',
                value: rupiah(s.overdueAmount),
                color: AppTheme.red,
                caption: '$overdueCount tagihan',
              ),
            ],
          ),
          const SizedBox(height: 16),
          DashboardPanel(
            title: 'TINGKAT PEMBAYARAN',
            icon: Icons.trending_up,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PixelProgress(value: s.collectionRate),
                const SizedBox(height: 8),
                Text(
                  '${(s.collectionRate * 100).toStringAsFixed(1)}% dari total tagihan sudah terverifikasi. '
                  'Pembayaran yang masih menunggu verifikasi belum dihitung.',
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DashboardPanel(
            title: 'PERLU TINDAKAN',
            icon: Icons.notifications_active_outlined,
            child: s.pendingPayments == 0 && s.pendingReliefs == 0
                ? const Text(
                    'Tidak ada pembayaran atau pengajuan yang menunggu.',
                    style: TextStyle(fontSize: 11, color: AppTheme.muted),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (s.pendingPayments > 0)
                        _ActionRow(
                          text: '${s.pendingPayments} pembayaran menunggu verifikasi',
                          action: 'Verifikasi',
                          onTap: onOpenPayments,
                        ),
                      if (s.pendingReliefs > 0)
                        _ActionRow(
                          text: '${s.pendingReliefs} pengajuan cicilan/penundaan menunggu keputusan',
                          action: 'Tinjau',
                          onTap: onOpenRelief,
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          DashboardPanel(
            title: 'PEMBAYARAN TERAKHIR',
            icon: Icons.history,
            child: recent.isEmpty
                ? const Text(
                    'Belum ada pembayaran dicatat.',
                    style: TextStyle(fontSize: 11, color: AppTheme.muted),
                  )
                : Column(
                    children: [
                      for (final p in recent)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${repository.billById(p.billId).studentName}\n'
                                  '${p.id} · ${p.method.label} · ${financeDate(p.paidAt)}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    rupiah(p.amount),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  InfoChip(p.status.label, color: paymentColor(p.status)),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      );
    },
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.text, required this.action, required this.onTap});
  final String text, action;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
        const SizedBox(width: 12),
        DashboardAction(action, onTap),
      ],
    ),
  );
}
