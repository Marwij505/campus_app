// Halaman utama Petugas Keuangan SIAKAD (UKT, Verifikasi VA, Tunggakan, Rekap Prodi)
// dilengkapi tombol Smart Chatbot Ollama khusus SIAKAD untuk FIN001 & KEU001.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import '../chatbot/chat_controller.dart';
import '../chatbot/chat_launcher.dart';
import 'finance_models.dart';
import 'finance_repository.dart';
import 'finance_widgets.dart';

class FinanceDashboardPage extends StatefulWidget {
  const FinanceDashboardPage({
    super.key,
    required this.repository,
    this.chat,
    this.onLogout,
  });

  final FinanceRepository repository;
  final ChatController? chat;
  final VoidCallback? onLogout;

  @override
  State<FinanceDashboardPage> createState() => _FinanceDashboardPageState();
}

class _FinanceDashboardPageState extends State<FinanceDashboardPage> {
  late final ChatController _chat = widget.chat ?? ChatController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.repository.session() != null &&
          widget.repository.bills.isEmpty) {
        widget.repository.loadDemoData();
      }
    });
  }

  @override
  void dispose() {
    if (widget.chat == null) _chat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final user = widget.repository.session();
        if (user == null) return const SizedBox.shrink();
        final repo = widget.repository;
        final summary = repo.summary;
        final period = currentFinancePeriod(repo.now);

        return Scaffold(
          backgroundColor: AppTheme.paper,
          floatingActionButton: ChatLauncher(controller: _chat),
          appBar: AppBar(
            backgroundColor: const Color(0xFF1677AD),
            foregroundColor: Colors.white,
            elevation: 0,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(4),
              child: Divider(height: 4, thickness: 4, color: AppTheme.ink),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KEUANGAN KAMPUS',
                  style: AppTheme.pixel(10, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  'Petugas: ${user.nim} • $period',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
            actions: [
              if (widget.onLogout != null)
                IconButton(
                  tooltip: 'Keluar',
                  onPressed: widget.onLogout,
                  icon: const Icon(Icons.logout),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SummaryGrid(
                      summary: summary,
                      onTapTotal: () => _openBills(context),
                      onTapPaid: () =>
                          _openBills(context, initialFilter: BillStatus.paid),
                      onTapPending: () => _openPendingVa(context),
                      onTapOverdue: () => _openBills(
                        context,
                        initialFilter: BillStatus.overdue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _RealizationCard(summary: summary),
                    const SizedBox(height: 20),
                    Text('AKSES CEPAT', style: AppTheme.pixel(9)),
                    const SizedBox(height: 12),
                    _QuickActionsGrid(
                      pendingCount: summary.pendingPayments,
                      overdueCount:
                          summary.countByStatus[BillStatus.overdue] ?? 0,
                      reliefCount: summary.pendingReliefs,
                      onCreateBill: () => showPixelDialog<void>(
                        context,
                        title: 'BUAT TAGIHAN UKT',
                        child: _CreateBillForm(repository: repo),
                      ),
                      onVerifyVa: () => _openPendingVa(context),
                      onCheckOverdue: () => _openBills(
                        context,
                        initialFilter: BillStatus.overdue,
                      ),
                      onRelief: () => showPixelDialog<void>(
                        context,
                        title: 'CICILAN & PENUNDAAN',
                        child: _ReliefPanel(repository: repo),
                      ),
                      onProgramRecap: () => Navigator.of(context).push(
                        AppMotion.route(_ProgramRecapPage(repository: repo)),
                      ),
                      onExportCsv: () => _showCsvDialog(context, repo),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openBills(BuildContext context, {BillStatus? initialFilter}) {
    Navigator.of(context).push(
      AppMotion.route(
        _FilteredBillsPage(
          repository: widget.repository,
          initialFilter: initialFilter,
        ),
      ),
    );
  }

  void _openPendingVa(BuildContext context) {
    Navigator.of(context).push(
      AppMotion.route(_PendingPaymentsPage(repository: widget.repository)),
    );
  }

  void _showCsvDialog(BuildContext context, FinanceRepository repo) {
    final csv = repo.exportCsv();
    showPixelDialog<void>(
      context,
      title: 'EKSPOR CSV TAGIHAN',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.ink, width: 2),
            ),
            child: SelectableText(
              csv,
              style: const TextStyle(fontSize: 10, fontFamily: 'SpaceMono'),
            ),
          ),
          const SizedBox(height: 14),
          PixelButton(
            label: 'SALIN CSV',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Data CSV disalin ke clipboard.')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.summary,
    required this.onTapTotal,
    required this.onTapPaid,
    required this.onTapPending,
    required this.onTapOverdue,
  });

  final FinanceSummary summary;
  final VoidCallback onTapTotal, onTapPaid, onTapPending, onTapOverdue;

  @override
  Widget build(BuildContext context) {
    final paidCount = summary.countByStatus[BillStatus.paid] ?? 0;
    final overdueCount = summary.countByStatus[BillStatus.overdue] ?? 0;
    final cards = [
      (
        label: 'TOTAL TAGIHAN',
        value: rupiah(summary.billed),
        caption: '${summary.billCount} mahasiswa',
        color: AppTheme.blue,
        onTap: onTapTotal,
      ),
      (
        label: 'SUDAH TERBAYAR',
        value: rupiah(summary.paid),
        caption: '$paidCount lunas',
        color: const Color(0xFF159743),
        onTap: onTapPaid,
      ),
      (
        label: 'MENUNGGU',
        value: rupiah(summary.pendingAmount),
        caption: '${summary.pendingPayments} transaksi VA',
        color: const Color(0xFFB7791F),
        onTap: onTapPending,
      ),
      (
        label: 'JATUH TEMPO',
        value: rupiah(summary.overdueAmount),
        caption: '$overdueCount menunggak',
        color: AppTheme.red,
        onTap: onTapOverdue,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 700 ? 4 : 2;
        final width = (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final c in cards)
              SizedBox(
                width: width,
                child: PixelTapSurface(
                  label: c.label,
                  onTap: c.onTap,
                  child: FinanceStat(
                    label: c.label,
                    value: c.value,
                    caption: c.caption,
                    color: c.color,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RealizationCard extends StatelessWidget {
  const _RealizationCard({required this.summary});
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final pct = (summary.collectionRate * 100).round();
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'REALISASI PEMBAYARAN UKT',
                  style: AppTheme.pixel(8),
                ),
              ),
              Text(
                '$pct%',
                style: AppTheme.pixel(10, color: const Color(0xFF159743)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          PixelProgress(value: summary.collectionRate),
          const SizedBox(height: 10),
          Text(
            'Terbayar ${rupiah(summary.paid)} dari ${rupiah(summary.billed)} '
            '• Sisa ${rupiah(summary.outstanding)}',
            style: const TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({
    required this.pendingCount,
    required this.overdueCount,
    required this.reliefCount,
    required this.onCreateBill,
    required this.onVerifyVa,
    required this.onCheckOverdue,
    required this.onRelief,
    required this.onProgramRecap,
    required this.onExportCsv,
  });

  final int pendingCount, overdueCount, reliefCount;
  final VoidCallback onCreateBill,
      onVerifyVa,
      onCheckOverdue,
      onRelief,
      onProgramRecap,
      onExportCsv;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        title: 'Buat Tagihan',
        icon: Icons.receipt_long,
        tint: const Color(0xFFE6F0FA),
        fg: AppTheme.blue,
        badge: 0,
        onTap: onCreateBill,
      ),
      (
        title: 'Verifikasi VA',
        icon: Icons.verified_outlined,
        tint: const Color(0xFFFEF3C7),
        fg: const Color(0xFFB7791F),
        badge: pendingCount,
        onTap: onVerifyVa,
      ),
      (
        title: 'Cek Tunggakan',
        icon: Icons.warning_amber_rounded,
        tint: const Color(0xFFFEE2E2),
        fg: AppTheme.red,
        badge: overdueCount,
        onTap: onCheckOverdue,
      ),
      (
        title: 'Cicilan / Tunda',
        icon: Icons.handshake_outlined,
        tint: const Color(0xFFE6F7EE),
        fg: const Color(0xFF159743),
        badge: reliefCount,
        onTap: onRelief,
      ),
      (
        title: 'Rekap Prodi',
        icon: Icons.bar_chart_rounded,
        tint: const Color(0xFFF3E8FF),
        fg: const Color(0xFF7E22CE),
        badge: 0,
        onTap: onProgramRecap,
      ),
      (
        title: 'Ekspor CSV',
        icon: Icons.download_rounded,
        tint: const Color(0xFFE0F2FE),
        fg: const Color(0xFF0369A1),
        badge: 0,
        onTap: onExportCsv,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 600 ? 3 : 2;
        final width = (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: PixelTapSurface(
                  label: item.title,
                  onTap: item.onTap,
                  child: PixelPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 16,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                color: item.tint,
                                alignment: Alignment.center,
                                child: Icon(
                                  item.icon,
                                  color: item.fg,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.badge > 0)
                          Positioned(
                            top: -8,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: item.fg,
                                border: Border.all(
                                  color: AppTheme.ink,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                '${item.badge}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FilteredBillsPage extends StatefulWidget {
  const _FilteredBillsPage({
    required this.repository,
    this.initialFilter,
    this.programFilter,
  });

  final FinanceRepository repository;
  final BillStatus? initialFilter;
  final String? programFilter;

  @override
  State<_FilteredBillsPage> createState() => _FilteredBillsPageState();
}

class _FilteredBillsPageState extends State<_FilteredBillsPage> {
  late BillStatus? _filter = widget.initialFilter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final repo = widget.repository;
        final q = _query.trim().toLowerCase();
        final rows = repo.bills.where((b) {
          if (widget.programFilter != null &&
              b.program != widget.programFilter) {
            return false;
          }
          if (_filter != null && repo.statusOf(b) != _filter) return false;
          if (q.isEmpty) return true;
          return b.studentName.toLowerCase().contains(q) ||
              b.studentId.toLowerCase().contains(q) ||
              b.id.toLowerCase().contains(q);
        }).toList();

        return Scaffold(
          backgroundColor: AppTheme.paper,
          appBar: AppBar(
            backgroundColor: const Color(0xFF1677AD),
            foregroundColor: Colors.white,
            title: Text(
              widget.programFilter ?? 'DAFTAR TAGIHAN UKT',
              style: AppTheme.pixel(9, color: Colors.white),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      decoration: const InputDecoration(
                        hintText:
                            'Cari NIM, nama mahasiswa, atau ID tagihan...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip('Semua', null),
                        for (final s in BillStatus.values)
                          _filterChip(s.label, s),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (rows.isEmpty)
                      const PixelPanel(
                        child: Text('Tidak ada tagihan yang sesuai filter.'),
                      )
                    else
                      for (final bill in rows) ...[
                        _BillTile(
                          bill: bill,
                          repository: repo,
                          onOpenProfile: () => Navigator.of(context).push(
                            AppMotion.route(
                              _StudentFinanceProfilePage(
                                repository: repo,
                                billId: bill.id,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _filterChip(String label, BillStatus? value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      shape: const RoundedRectangleBorder(),
      side: const BorderSide(color: AppTheme.ink, width: 2),
      backgroundColor: Colors.white,
      selectedColor: AppTheme.blue,
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: selected ? Colors.white : AppTheme.ink,
      ),
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}

class _BillTile extends StatelessWidget {
  const _BillTile({
    required this.bill,
    required this.repository,
    required this.onOpenProfile,
  });

  final UktBill bill;
  final FinanceRepository repository;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final status = repository.statusOf(bill);
    final color = billColor(status);
    final total = repository.totalDue(bill);
    final paid = repository.paidAmount(bill);
    final remaining = repository.outstanding(bill);

    return PixelTapSurface(
      label: 'Detail tagihan ${bill.studentName}',
      onTap: onOpenProfile,
      child: PixelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${bill.studentName} ›',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.blue,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    border: Border.all(color: AppTheme.ink, width: 2),
                  ),
                  child: Text(
                    status.label,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${bill.studentId} • ${bill.program} • Sem ${bill.semester}',
              style: const TextStyle(fontSize: 11, color: AppTheme.muted),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tagihan: ${rupiah(total)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Text(
                  'Sisa: ${rupiah(remaining)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: remaining > 0
                        ? AppTheme.red
                        : const Color(0xFF159743),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            PixelProgress(value: total == 0 ? 0 : paid / total, color: color),
          ],
        ),
      ),
    );
  }
}

class _PendingPaymentsPage extends StatelessWidget {
  const _PendingPaymentsPage({required this.repository});
  final FinanceRepository repository;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final pending = repository.pendingPayments;
        return Scaffold(
          backgroundColor: AppTheme.paper,
          appBar: AppBar(
            backgroundColor: const Color(0xFF1677AD),
            foregroundColor: Colors.white,
            title: Text(
              'VERIFIKASI VIRTUAL ACCOUNT',
              style: AppTheme.pixel(9, color: Colors.white),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${pending.length} transaksi VA menunggu',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                        if (pending.isNotEmpty)
                          FilledButton.icon(
                            style: financeButton(),
                            onPressed: () => runFinance(
                              context,
                              () => repository.verifyAllPending(),
                              success: 'Semua transaksi VA telah diverifikasi.',
                            ),
                            icon: const Icon(Icons.done_all, size: 16),
                            label: const Text('Verifikasi Semua'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (pending.isEmpty)
                      const PixelPanel(
                        child: Text('Tidak ada transaksi VA yang menunggu.'),
                      )
                    else
                      for (final p in pending) ...[
                        _PendingPaymentCard(payment: p, repository: repository),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PendingPaymentCard extends StatelessWidget {
  const _PendingPaymentCard({required this.payment, required this.repository});

  final UktPayment payment;
  final FinanceRepository repository;

  @override
  Widget build(BuildContext context) {
    final bill = repository.billById(payment.billId);
    final total = repository.totalDue(bill);
    final remaining = repository.outstanding(bill);

    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    AppMotion.route(
                      _StudentFinanceProfilePage(
                        repository: repository,
                        billId: bill.id,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${bill.studentName} ›',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${bill.studentId} • ${bill.program}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFB7791F),
                  border: Border.all(color: AppTheme.ink, width: 2),
                ),
                child: Text(
                  rupiah(payment.amount),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.ink, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${payment.method.label} • Ref: ${payment.reference}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tagihan: ${rupiah(total)} • Sisa: ${rupiah(remaining)}',
                  style: const TextStyle(fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  'Masuk pada ${financeDate(payment.paidAt)} (dicatat: ${payment.recordedBy})',
                  style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: financeButton(),
                  onPressed: () => runFinance(
                    context,
                    () => repository.verifyPayment(payment.id),
                    success: 'Pembayaran ${payment.id} diverifikasi.',
                  ),
                  child: const Text('Verifikasi'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: financeOutline(),
                  onPressed: () async {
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
                  },
                  child: const Text('Tolak'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgramRecapPage extends StatelessWidget {
  const _ProgramRecapPage({required this.repository});
  final FinanceRepository repository;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final recaps = repository.recapByProgram;
        return Scaffold(
          backgroundColor: AppTheme.paper,
          appBar: AppBar(
            backgroundColor: const Color(0xFF1677AD),
            foregroundColor: Colors.white,
            title: Text(
              'REKAP PROGRAM STUDI',
              style: AppTheme.pixel(9, color: Colors.white),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final r in recaps) ...[
                      PixelTapSurface(
                        label: 'Rekap ${r.program}',
                        onTap: () => Navigator.of(context).push(
                          AppMotion.route(
                            _FilteredBillsPage(
                              repository: repository,
                              programFilter: r.program,
                            ),
                          ),
                        ),
                        child: PixelPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${r.program} ›',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${r.billCount} mahasiswa',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MetricBox(
                                      label: 'Total Tagihan',
                                      value: rupiah(r.billed),
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _MetricBox(
                                      label: 'Terbayar',
                                      value: rupiah(r.paid),
                                      color: const Color(0xFF159743),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              PixelProgress(value: r.rate),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.ink, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentFinanceProfilePage extends StatelessWidget {
  const _StudentFinanceProfilePage({
    required this.repository,
    required this.billId,
  });

  final FinanceRepository repository;
  final String billId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final bill = repository.billById(billId);
        final status = repository.statusOf(bill);
        final penalty = repository.penaltyOf(bill);
        final total = repository.totalDue(bill);
        final paid = repository.paidAmount(bill);
        final remaining = repository.outstanding(bill);
        final payments = repository.paymentsFor(bill.id);

        return Scaffold(
          backgroundColor: AppTheme.paper,
          appBar: AppBar(
            backgroundColor: const Color(0xFF1677AD),
            foregroundColor: Colors.white,
            title: Text(
              'PROFIL KEUANGAN MAHASISWA',
              style: AppTheme.pixel(9, color: Colors.white),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PixelPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bill.studentName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: billColor(status),
                                  border: Border.all(
                                    color: AppTheme.ink,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  status.label,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'NIM ${bill.studentId} • ${bill.program} • Semester ${bill.semester}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Periode: ${bill.period} • Jatuh tempo: ${financeDate(bill.dueDate)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          PixelProgress(
                            value: total == 0 ? 0 : paid / total,
                            color: billColor(status),
                          ),
                          const SizedBox(height: 12),
                          Text('UKT Pokok: ${rupiah(bill.amount)}'),
                          Text('Denda Keterlambatan: ${rupiah(penalty)}'),
                          Text(
                            'Total Tagihan: ${rupiah(total)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text('Terbayar: ${rupiah(paid)}'),
                          Text(
                            'Sisa Tagihan: ${rupiah(remaining)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: remaining > 0
                                  ? AppTheme.red
                                  : const Color(0xFF159743),
                            ),
                          ),
                          if (status == BillStatus.overdue) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              style: financeOutline(),
                              onPressed: () => showPixelDialog<void>(
                                context,
                                title: 'ATUR DENDA KETERLAMBATAN',
                                child: _PenaltyForm(
                                  repository: repository,
                                  billId: bill.id,
                                  initialPenalty: penalty,
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Input / Ubah Denda'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('RIWAYAT PEMBAYARAN VA', style: AppTheme.pixel(9)),
                    const SizedBox(height: 10),
                    if (payments.isEmpty)
                      const PixelPanel(
                        child: Text('Belum ada transaksi pembayaran.'),
                      )
                    else
                      for (final p in payments) ...[
                        PixelPanel(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${rupiah(p.amount)} • ${p.method.label}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Ref: ${p.reference} • ${financeDate(p.paidAt)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: paymentColor(p.status),
                                  border: Border.all(
                                    color: AppTheme.ink,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  p.status.label,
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
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CreateBillForm extends StatefulWidget {
  const _CreateBillForm({required this.repository});
  final FinanceRepository repository;

  @override
  State<_CreateBillForm> createState() => _CreateBillFormState();
}

class _CreateBillFormState extends State<_CreateBillForm> {
  final _form = GlobalKey<FormState>();
  final _nim = TextEditingController();
  final _name = TextEditingController();
  final _amount = TextEditingController(text: '6500000');
  final _semester = TextEditingController(text: '3');
  String _program = financePrograms.first;
  late DateTime _dueDate = widget.repository.now.add(const Duration(days: 21));
  String? _error;

  @override
  void dispose() {
    _nim.dispose();
    _name.dispose();
    _amount.dispose();
    _semester.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelField(
            label: 'NIM MAHASISWA',
            hint: 'Contoh: 20240801007',
            controller: _nim,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
          ),
          const SizedBox(height: 12),
          PixelField(
            label: 'NAMA MAHASISWA',
            hint: 'Nama lengkap',
            controller: _name,
            validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
          ),
          const SizedBox(height: 12),
          LabeledBlock(
            label: 'PROGRAM STUDI',
            child: PixelChoice<String>(
              options: financePrograms,
              selected: _program,
              labelOf: (s) => s,
              onChanged: (v) => setState(() => _program = v),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PixelField(
                  label: 'SEMESTER',
                  hint: '1-14',
                  controller: _semester,
                  validator: (v) =>
                      int.tryParse((v ?? '').trim()) == null ? 'Angka' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: PixelField(
                  label: 'NOMINAL UKT',
                  hint: '6500000',
                  controller: _amount,
                  validator: (v) =>
                      parseRupiah(v ?? '') == null ? 'Angka valid' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DateInput(
            label: 'JATUH TEMPO',
            value: _dueDate,
            onChanged: (d) => setState(() => _dueDate = d),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(fontSize: 11, color: AppTheme.red),
            ),
          ],
          const SizedBox(height: 16),
          PixelButton(
            label: 'SIMPAN TAGIHAN',
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              final err = tryFinance(() {
                widget.repository.createBill(
                  studentId: _nim.text,
                  studentName: _name.text,
                  program: _program,
                  semester: int.parse(_semester.text.trim()),
                  period: currentFinancePeriod(widget.repository.now),
                  amount: parseRupiah(_amount.text)!,
                  dueDate: _dueDate,
                );
              });
              if (err != null) {
                setState(() => _error = err);
                return;
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _PenaltyForm extends StatefulWidget {
  const _PenaltyForm({
    required this.repository,
    required this.billId,
    required this.initialPenalty,
  });

  final FinanceRepository repository;
  final String billId;
  final int initialPenalty;

  @override
  State<_PenaltyForm> createState() => _PenaltyFormState();
}

class _PenaltyFormState extends State<_PenaltyForm> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: '${widget.initialPenalty}');
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelField(
            label: 'NOMINAL DENDA (RUPIAH)',
            hint: '0 untuk menghapus denda',
            controller: _amount,
            validator: (v) =>
                parseRupiah(v ?? '') == null ? 'Masukkan angka valid.' : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(fontSize: 11, color: AppTheme.red),
            ),
          ],
          const SizedBox(height: 16),
          PixelButton(
            label: 'SIMPAN DENDA',
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              final err = tryFinance(() {
                widget.repository.setPenalty(
                  widget.billId,
                  parseRupiah(_amount.text)!,
                );
              });
              if (err != null) {
                setState(() => _error = err);
                return;
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _ReliefPanel extends StatelessWidget {
  const _ReliefPanel({required this.repository});
  final FinanceRepository repository;

  @override
  Widget build(BuildContext context) {
    final reliefs = repository.reliefs;
    if (reliefs.isEmpty) {
      return const Text('Belum ada pengajuan cicilan atau penundaan.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in reliefs) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.ink, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.id} • ${r.type.label} (${r.status.label})',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: reliefColor(r.status),
                  ),
                ),
                const SizedBox(height: 4),
                Text(r.reason, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
