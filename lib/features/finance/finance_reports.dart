// Menu Rekap & Laporan: sebaran status tagihan dan rekap per program studi.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../dashboard/dashboard_widgets.dart';
import 'finance_models.dart';
import 'finance_repository.dart';
import 'finance_widgets.dart';

class FinanceReportsView extends StatelessWidget {
  const FinanceReportsView({super.key, required this.repository});
  final FinanceRepository repository;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: repository.exportCsv()));
    messenger.showSnackBar(
      const SnackBar(content: Text('CSV disalin. Tempel ke Excel atau Sheets.')),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final summary = repository.summary;
      final recap = repository.recapByProgram;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardPanel(
            title: 'STATUS TAGIHAN',
            icon: Icons.donut_small_outlined,
            action: DashboardAction(
              'Salin CSV',
              summary.billCount == 0 ? null : () => _copy(context),
              icon: Icons.copy_all_outlined,
            ),
            child: summary.billCount == 0
                ? const DashboardEmpty(
                    title: 'Belum ada data',
                    message: 'Buat tagihan di menu Tagihan UKT.',
                  )
                : Column(
                    children: [
                      for (final status in BillStatus.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 96,
                                child: Text(
                                  status.label,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              Expanded(
                                child: PixelProgress(
                                  value: (summary.countByStatus[status] ?? 0) /
                                      summary.billCount,
                                  color: billColor(status),
                                ),
                              ),
                              SizedBox(
                                width: 40,
                                child: Text(
                                  '${summary.countByStatus[status] ?? 0}',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          DashboardPanel(
            title: 'REKAP PROGRAM STUDI',
            icon: Icons.account_balance_outlined,
            child: recap.isEmpty
                ? const DashboardEmpty(
                    title: 'Belum ada data',
                    message: 'Rekap muncul setelah ada tagihan.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final row in recap)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${row.program} · ${row.billCount} tagihan',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Ditagih ${rupiah(row.billed)} · '
                                'terbayar ${rupiah(row.paid)} · '
                                'sisa ${rupiah(row.outstanding)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              PixelProgress(value: row.rate),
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
