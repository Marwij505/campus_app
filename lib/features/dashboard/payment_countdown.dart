import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../academic/academic_repository.dart';

/// Display only. Payment and academic decisions remain in the backend.
class PaymentCountdownData {
  const PaymentCountdownData(this.status, {this.due, this.remaining});
  final String status;
  final DateTime? due;
  final Duration? remaining;

  factory PaymentCountdownData.fromSnapshot(
    AcademicSnapshot snapshot,
    Duration elapsed,
  ) {
    final active = snapshot.activeBills;
    final invoices = snapshot.invoices.where((v) => v['cancelled'] != true);
    if (active.isEmpty && invoices.isNotEmpty) {
      return const PaymentCountdownData('Pembayaran lunas');
    }
    final deadlines = <DateTime>[];
    void addDeadline(dynamic value) {
      final date = DateTime.tryParse(value?.toString() ?? '');
      if (date != null) deadlines.add(date.toUtc());
    }

    for (final invoice in active) {
      for (final installment in rows(invoice['installments'])) {
        if (installment['paid'] != true) addDeadline(installment['due_at']);
      }
    }
    final registration = snapshot.registration;
    final firstPaymentPending =
        registration['initial_paid_at'] == null &&
        ['inactive', 'auto_leave'].contains(registration['status']) &&
        registration['first_due'] != null;
    if (firstPaymentPending) addDeadline(registration['first_due']);
    if (deadlines.isEmpty) {
      return PaymentCountdownData(
        active.isNotEmpty || firstPaymentPending
            ? 'Tenggat pembayaran belum tersedia'
            : 'Tidak ada kewajiban pembayaran aktif',
      );
    }
    deadlines.sort();
    final due = deadlines.first;
    // A fixture clock remains fixed until its next authoritative snapshot.
    final now = snapshot.now.add(
      snapshot.simulatedClock || elapsed.isNegative ? Duration.zero : elapsed,
    );
    final remaining = due.difference(now);
    return PaymentCountdownData(
      remaining <= Duration.zero
          ? 'Tenggat telah lewat'
          : 'Sisa waktu pembayaran',
      due: due,
      remaining: remaining <= Duration.zero ? Duration.zero : remaining,
    );
  }

  String get durationLabel {
    // Round up: do not display zero before reaching the backend deadline.
    final seconds = ((remaining?.inMicroseconds ?? 0) / 1000000).ceil();
    return '${seconds ~/ 86400} hari '
        '${(seconds ~/ 3600) % 24} jam '
        '${(seconds ~/ 60) % 60} menit ${seconds % 60} detik';
  }
}

/// One local ticker; this widget never reads or writes the repository.
class PaymentCountdown extends StatefulWidget {
  const PaymentCountdown({
    super.key,
    required this.snapshot,
    this.stopwatchFactory,
  });
  final AcademicSnapshot snapshot;
  final Stopwatch Function()? stopwatchFactory;

  @override
  State<PaymentCountdown> createState() => _PaymentCountdownState();
}

class _PaymentCountdownState extends State<PaymentCountdown>
    with WidgetsBindingObserver {
  late final Stopwatch _elapsed;
  Timer? _timer;
  bool _awaitingSync = false;

  @override
  void initState() {
    super.initState();
    _elapsed = (widget.stopwatchFactory ?? Stopwatch.new)()..start();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant PaymentCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.snapshot, widget.snapshot)) {
      _elapsed
        ..reset()
        ..start();
      _awaitingSync = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Dashboard refreshes on resume. Do not trust elapsed sleep duration.
      _startTimer();
    } else {
      _timer?.cancel();
      _elapsed.stop();
      setState(() => _awaitingSync = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _elapsed.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = PaymentCountdownData.fromSnapshot(
      widget.snapshot,
      _elapsed.elapsed,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TENGGAT PEMBAYARAN',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(_awaitingSync ? 'Menyinkronkan waktu server…' : data.status),
          if (!_awaitingSync &&
              data.remaining != null &&
              data.remaining! > Duration.zero)
            Text(
              data.durationLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          if (data.due != null)
            Text('Tenggat terdekat: ${academicTime(data.due)}'),
          Text(
            '${widget.snapshot.clockLabel} · diperbarui ${academicTime(widget.snapshot.data['server_now'])}',
          ),
          const Text('Status pembayaran mengikuti verifikasi server.'),
        ],
      ),
    );
  }
}
