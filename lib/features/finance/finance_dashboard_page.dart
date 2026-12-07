// Dashboard admin keuangan. Menu kiri (desktop) atau drawer (HP) berpindah antar
// bagian: Ringkasan, Tagihan UKT, Verifikasi Pembayaran, Cicilan & Penundaan,
// dan Rekap & Laporan. Tampilan memakai komponen pixel yang sama dengan Izin Online.

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import 'finance_bills.dart';
import 'finance_overview.dart';
import 'finance_payments.dart';
import 'finance_relief.dart';
import 'finance_reports.dart';
import 'finance_repository.dart';

enum FinanceSection {
  overview('Ringkasan', Icons.dashboard_outlined),
  bills('Tagihan UKT', Icons.receipt_long_outlined),
  payments('Verifikasi Pembayaran', Icons.fact_check_outlined),
  relief('Cicilan & Penundaan', Icons.event_repeat),
  reports('Rekap & Laporan', Icons.bar_chart);

  const FinanceSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class FinanceDashboardPage extends StatefulWidget {
  const FinanceDashboardPage({
    super.key,
    required this.repository,
    this.onLogout,
  });
  final FinanceRepository repository;
  final VoidCallback? onLogout;

  @override
  State<FinanceDashboardPage> createState() => _FinanceDashboardPageState();
}

class _FinanceDashboardPageState extends State<FinanceDashboardPage> {
  FinanceSection _section = FinanceSection.overview;

  FinanceRepository get repo => widget.repository;

  void _go(FinanceSection section) => setState(() => _section = section);

  Widget _content() => switch (_section) {
    FinanceSection.overview => FinanceOverview(
      repository: repo,
      onOpenBills: () => _go(FinanceSection.bills),
      onOpenPayments: () => _go(FinanceSection.payments),
      onOpenRelief: () => _go(FinanceSection.relief),
    ),
    FinanceSection.bills => FinanceBillsView(repository: repo),
    FinanceSection.payments => FinancePaymentsView(repository: repo),
    FinanceSection.relief => FinanceReliefView(repository: repo),
    FinanceSection.reports => FinanceReportsView(repository: repo),
  };

  @override
  Widget build(BuildContext context) {
    final user = repo.session();
    if (user == null) return const SizedBox.shrink();
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'SIMULASI LOKAL · Akun ${user.nim}. Data keuangan hanya ada di '
                  'proses aplikasi ini dan hilang saat refresh/restart. Belum '
                  'terhubung ke bank atau sistem kampus.',
                  style: const TextStyle(fontSize: 11, color: AppTheme.blue),
                ),
              ),
              _content(),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          wide ? 'Keuangan · ${_section.label}' : 'Keuangan · UKT',
          style: const TextStyle(fontSize: 14),
        ),
        backgroundColor: AppTheme.red,
        foregroundColor: Colors.white,
        actions: [
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Keluar',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      drawer: wide
          ? null
          : Drawer(
              backgroundColor: AppTheme.paper,
              shape: const RoundedRectangleBorder(),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _FinanceMenu(
                    repository: repo,
                    current: _section,
                    onSelect: (s) {
                      Navigator.of(context).pop();
                      _go(s);
                    },
                  ),
                ),
              ),
            ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CampusBackground(dashboard: true),
          SafeArea(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 280,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                          child: _FinanceMenu(
                            repository: repo,
                            current: _section,
                            onSelect: _go,
                          ),
                        ),
                      ),
                      Expanded(child: body),
                    ],
                  )
                : body,
          ),
        ],
      ),
    );
  }
}

/// Daftar menu dengan penanda jumlah item yang menunggu tindakan.
class _FinanceMenu extends StatelessWidget {
  const _FinanceMenu({
    required this.repository,
    required this.current,
    required this.onSelect,
  });
  final FinanceRepository repository;
  final FinanceSection current;
  final ValueChanged<FinanceSection> onSelect;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final s = repository.session() == null ? null : repository.summary;
      int badge(FinanceSection section) => switch (section) {
        FinanceSection.payments => s?.pendingPayments ?? 0,
        FinanceSection.relief => s?.pendingReliefs ?? 0,
        _ => 0,
      };
      return PixelPanel(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: Text('MENU KEUANGAN', style: AppTheme.pixel(8, color: AppTheme.blue)),
            ),
            for (final section in FinanceSection.values)
              _MenuItem(
                section: section,
                selected: section == current,
                badge: badge(section),
                onTap: () => onSelect(section),
              ),
          ],
        ),
      );
    },
  );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.section,
    required this.selected,
    required this.badge,
    required this.onTap,
  });
  final FinanceSection section;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppTheme.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: section.label,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        // Material memberi warna latar sekaligus permukaan efek sentuh.
        child: Material(
          color: selected ? AppTheme.blue : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(section.icon, size: 20, color: fg),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        section.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: fg,
                        ),
                      ),
                    ),
                    if (badge > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        color: AppTheme.red,
                        child: Text(
                          '$badge',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
