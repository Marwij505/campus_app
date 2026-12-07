// Menu Cicilan & Penundaan. Staf mencatat pengajuan dari surat permohonan
// mahasiswa; keputusan diambil akun lain dari pencatatnya.

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import '../dashboard/dashboard_widgets.dart';
import 'finance_models.dart';
import 'finance_repository.dart';
import 'finance_widgets.dart';

/// Membuka form pencatatan pengajuan. [billId] diisi bila dibuka dari rincian tagihan.
Future<void> showReliefForm(
  BuildContext context,
  FinanceRepository repository, {
  String? billId,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showPixelDialog<bool>(
    context,
    title: 'CATAT PENGAJUAN',
    child: _ReliefForm(repository: repository, billId: billId),
  );
  if (saved == true) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Pengajuan dicatat, menunggu keputusan akun lain.')),
    );
  }
}

class FinanceReliefView extends StatelessWidget {
  const FinanceReliefView({super.key, required this.repository});
  final FinanceRepository repository;

  Future<void> _approve(BuildContext context, UktRelief row) async {
    DateTime? newDue;
    if (row.type == ReliefType.deferral) {
      final bill = repository.billById(row.billId);
      final first = bill.dueDate.add(const Duration(days: 1));
      newDue = await showDatePicker(
        context: context,
        helpText: 'Jatuh tempo baru',
        initialDate: bill.dueDate.add(const Duration(days: 30)),
        firstDate: first,
        lastDate: DateTime(2100),
      );
      if (newDue == null) return;
    }
    if (!context.mounted) return;
    runFinance(
      context,
      () => repository.decideRelief(row.id, approve: true, newDueDate: newDue),
      success: 'Pengajuan ${row.id} disetujui.',
    );
  }

  Future<void> _reject(BuildContext context, UktRelief row) async {
    final note = await showNoteDialog(
      context,
      title: 'TOLAK PENGAJUAN',
      label: 'ALASAN PENOLAKAN',
      confirmLabel: 'TOLAK',
    );
    if (note == null || !context.mounted) return;
    runFinance(
      context,
      () => repository.decideRelief(row.id, approve: false, note: note),
      success: 'Pengajuan ${row.id} ditolak.',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final rows = repository.reliefs;
      final me = repository.session()?.nim;
      return DashboardPanel(
        title: 'CICILAN & PENUNDAAN',
        icon: Icons.event_repeat,
        action: DashboardAction(
          'Catat pengajuan',
          () => showReliefForm(context, repository),
          icon: Icons.add,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Cicilan yang disetujui membuka pembayaran sebagian pada tagihan itu. '
              'Penundaan yang disetujui memindahkan jatuh tempo. Pencatat tidak '
              'dapat memutuskan pengajuannya sendiri.',
              style: TextStyle(fontSize: 11, color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              const DashboardEmpty(
                title: 'Belum ada pengajuan',
                message: 'Pengajuan cicilan atau penundaan akan muncul di sini.',
                icon: Icons.event_repeat,
              ),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _ReliefTile(
                  repository: repository,
                  row: row,
                  isOwn: row.recordedBy == me,
                  onApprove: () => _approve(context, row),
                  onReject: () => _reject(context, row),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _ReliefTile extends StatelessWidget {
  const _ReliefTile({
    required this.repository,
    required this.row,
    required this.isOwn,
    required this.onApprove,
    required this.onReject,
  });
  final FinanceRepository repository;
  final UktRelief row;
  final bool isOwn;
  final VoidCallback onApprove, onReject;

  @override
  Widget build(BuildContext context) {
    final bill = repository.billById(row.billId);
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${row.type.label} · ${bill.studentName}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              InfoChip(row.status.label, color: reliefColor(row.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${row.id} · ${bill.id} · ${bill.studentId}\n'
            'Sisa tagihan ${rupiah(repository.outstanding(bill))} · '
            'tempo ${financeDate(bill.dueDate)}\n'
            'Dicatat ${row.recordedBy} · ${financeDate(row.recordedAt)}',
            style: const TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
          const SizedBox(height: 8),
          Text('Alasan: ${row.reason}', style: const TextStyle(fontSize: 11)),
          if (row.status != ReliefStatus.pending) ...[
            const SizedBox(height: 6),
            Text(
              'Diputuskan ${row.decidedBy}'
              '${row.decisionNote.isEmpty ? '' : ' · ${row.decisionNote}'}',
              style: const TextStyle(fontSize: 10, color: AppTheme.muted),
            ),
          ],
          if (row.status == ReliefStatus.pending) ...[
            const SizedBox(height: 12),
            if (isOwn)
              const Text(
                'Dicatat oleh akun Anda. Keputusan harus dari akun lain.',
                style: TextStyle(fontSize: 10, color: AppTheme.red),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton(
                  style: financeButton(),
                  onPressed: isOwn ? null : onApprove,
                  child: const Text('Setujui'),
                ),
                OutlinedButton(
                  style: financeOutline(),
                  onPressed: isOwn ? null : onReject,
                  child: const Text('Tolak'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReliefForm extends StatefulWidget {
  const _ReliefForm({required this.repository, this.billId});
  final FinanceRepository repository;
  final String? billId;
  @override
  State<_ReliefForm> createState() => _ReliefFormState();
}

class _ReliefFormState extends State<_ReliefForm> {
  final _key = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.billId ?? '');
  final _reason = TextEditingController();
  ReliefType _type = ReliefType.installment;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    final error = tryFinance(
      () => widget.repository.recordRelief(
        billId: _code.text.trim().toUpperCase(),
        type: _type,
        reason: _reason.text,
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
          label: 'KODE TAGIHAN',
          hint: 'UKT-0001',
          controller: _code,
          enabled: widget.billId == null,
          validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
        ),
        const SizedBox(height: 14),
        LabeledBlock(
          label: 'JENIS',
          child: PixelChoice<ReliefType>(
            options: ReliefType.values,
            selected: _type,
            labelOf: (t) => t.label,
            onChanged: (v) => setState(() => _type = v),
          ),
        ),
        const SizedBox(height: 14),
        PixelField(
          label: 'ALASAN',
          hint: 'Ringkasan dari surat permohonan',
          controller: _reason,
          validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
          action: TextInputAction.done,
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          StatusMessage(message: _error!),
        ],
        const SizedBox(height: 18),
        PixelButton(label: 'CATAT PENGAJUAN', onPressed: _submit),
      ],
    ),
  );
}
