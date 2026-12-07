// Komponen kecil bersama untuk halaman keuangan, memakai gaya pixel aplikasi.

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import 'finance_models.dart';

/// Program studi yang dapat dipilih pada form. Sesuaikan dengan data akademik.
const financePrograms = ['Teknik Informatika', 'Sistem Informasi'];

/// Periode akademik berjalan: Ganjil Agustus-Januari, Genap Februari-Juli.
String currentFinancePeriod(DateTime now) {
  if (now.month >= 8) return 'Ganjil ${now.year}/${now.year + 1}';
  if (now.month == 1) return 'Ganjil ${now.year - 1}/${now.year}';
  return 'Genap ${now.year - 1}/${now.year}';
}

Color billColor(BillStatus status) => switch (status) {
  BillStatus.paid => const Color(0xFF159743),
  BillStatus.partial => AppTheme.blue,
  BillStatus.unpaid => AppTheme.muted,
  BillStatus.overdue => AppTheme.red,
};

Color paymentColor(PaymentStatus status) => switch (status) {
  PaymentStatus.verified => const Color(0xFF159743),
  PaymentStatus.pending => const Color(0xFFB7791F),
  PaymentStatus.rejected => AppTheme.red,
};

Color reliefColor(ReliefStatus status) => switch (status) {
  ReliefStatus.approved => const Color(0xFF159743),
  ReliefStatus.pending => const Color(0xFFB7791F),
  ReliefStatus.rejected => AppTheme.red,
};

/// Menjalankan aksi repository dan menampilkan pesan kesalahan sebagai snackbar.
/// Mengembalikan true jika aksi berhasil.
bool runFinance(BuildContext context, VoidCallback action, {String? success}) {
  final messenger = ScaffoldMessenger.of(context);
  try {
    action();
    if (success != null) {
      messenger.showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } on FinanceException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } on StateError catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  }
  return false;
}

/// Menjalankan aksi dan mengembalikan pesan kesalahan, atau null jika berhasil.
/// Dipakai di dalam dialog: snackbar akan tertutup latar dialog.
String? tryFinance(VoidCallback action) {
  try {
    action();
    return null;
  } on FinanceException catch (e) {
    return e.message;
  } on StateError catch (e) {
    return e.message;
  }
}

/// Jendela dialog bergaya pixel dengan judul dan isi yang dapat digulir.
Future<T?> showPixelDialog<T>(
  BuildContext context, {
  required String title,
  required Widget child,
}) => showDialog<T>(
  context: context,
  builder: (context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.all(16),
    shape: const RoundedRectangleBorder(),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: PixelPanel(
        color: AppTheme.paper,
        padding: EdgeInsets.zero,
        borderWidth: 4,
        shadowOffset: 6,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
              decoration: const BoxDecoration(
                color: Color(0xFF1677AD),
                border: Border(bottom: BorderSide(color: AppTheme.ink, width: 4)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTheme.pixel(8, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 18, color: Colors.white),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

/// Kartu angka ringkasan.
class FinanceStat extends StatelessWidget {
  const FinanceStat({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.color = AppTheme.blue,
  });
  final String label, value;
  final String? caption;
  final Color color;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.pixel(7, color: AppTheme.muted)),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 6),
          Text(
            caption!,
            style: const TextStyle(fontSize: 10, color: AppTheme.muted),
          ),
        ],
      ],
    ),
  );
}

/// Batang kemajuan kotak tajam, nilai 0 sampai 1.
class PixelProgress extends StatelessWidget {
  const PixelProgress({super.key, required this.value, this.color});
  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Kemajuan ${(value * 100).round()} persen',
    child: Container(
      height: 16,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.ink, width: 3),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(color: color ?? AppTheme.green),
      ),
    ),
  );
}

/// Pilihan tunggal berbentuk chip bersudut tajam.
class PixelChoice<T> extends StatelessWidget {
  const PixelChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });
  final List<T> options;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final option in options)
        ChoiceChip(
          label: Text(labelOf(option)),
          selected: option == selected,
          showCheckmark: false,
          shape: const RoundedRectangleBorder(),
          side: const BorderSide(color: AppTheme.ink, width: 2),
          backgroundColor: Colors.white,
          selectedColor: AppTheme.blue,
          labelStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: option == selected ? Colors.white : AppTheme.ink,
          ),
          onSelected: (_) => onChanged(option),
        ),
    ],
  );
}

/// Label pixel di atas isian lain agar seragam dengan PixelField.
class LabeledBlock extends StatelessWidget {
  const LabeledBlock({super.key, required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTheme.pixel(8)),
      const SizedBox(height: 8),
      child,
    ],
  );
}

/// Isian tanggal yang membuka kalender.
class DateInput extends StatelessWidget {
  const DateInput({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
  });
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate, lastDate;

  @override
  Widget build(BuildContext context) => LabeledBlock(
    label: label,
    child: TextFormField(
      key: ValueKey('$label:${financeDate(value)}'),
      initialValue: financeDate(value),
      readOnly: true,
      style: const TextStyle(fontSize: 12),
      decoration: const InputDecoration(suffixIcon: Icon(Icons.calendar_month)),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate ?? DateTime(2020),
          lastDate: lastDate ?? DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
    ),
  );
}

/// Tombol aksi utama bergaya hijau pixel untuk baris dan dialog.
ButtonStyle financeButton({Color color = AppTheme.green, Color fg = AppTheme.ink}) =>
    FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: fg,
      minimumSize: const Size(48, 44),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: AppTheme.ink, width: 3),
      ),
      textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
    );

ButtonStyle financeOutline() => OutlinedButton.styleFrom(
  foregroundColor: AppTheme.ink,
  minimumSize: const Size(48, 44),
  side: const BorderSide(color: AppTheme.ink, width: 3),
  shape: const RoundedRectangleBorder(),
  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
);

/// Meminta catatan singkat (mis. alasan penolakan). Mengembalikan null jika dibatalkan.
Future<String?> showNoteDialog(
  BuildContext context, {
  required String title,
  required String label,
  required String confirmLabel,
}) => showPixelDialog<String>(
  context,
  title: title,
  child: _NoteForm(label: label, confirmLabel: confirmLabel),
);

class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.label, required this.confirmLabel});
  final String label, confirmLabel;
  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _key = GlobalKey<FormState>();
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _key,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelField(
          label: widget.label,
          hint: 'Tulis alasan singkat',
          controller: _note,
          validator: (v) => (v ?? '').trim().isEmpty ? 'Wajib diisi.' : null,
          action: TextInputAction.done,
        ),
        const SizedBox(height: 18),
        PixelButton(
          label: widget.confirmLabel,
          onPressed: () {
            if (_key.currentState!.validate()) {
              Navigator.of(context).pop(_note.text.trim());
            }
          },
        ),
      ],
    ),
  );
}
