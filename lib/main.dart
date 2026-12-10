// Titik awal aplikasi dan pengatur perpindahan login/beranda.
//
// AuthService menentukan apakah sesi masih valid.
// AuthGate mengatur timer dan memperbarui tampilan ketika sesi habis.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_motion.dart';
import 'core/app_theme.dart';
import 'data/auth_service.dart';
import 'data/dashboard_repository.dart';
import 'data/student_profile.dart';
import 'features/auth/login_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/finance/finance_dashboard_page.dart';
import 'features/finance/finance_repository.dart';
<<<<<<< Updated upstream
import 'features/leave/leave_repository.dart';
=======
>>>>>>> Stashed changes
import 'features/leave/leave_page.dart';
import 'features/leave/leave_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Press Start 2P',
    ], await rootBundle.loadString('assets/fonts/PressStart2P-OFL.txt'));

    yield LicenseEntryWithLineBreaks([
      'Space Mono',
    ], await rootBundle.loadString('assets/fonts/SpaceMono-OFL.txt'));
  });

  runApp(const CampusApp());
}

/// Menetapkan tema, nama aplikasi, dan halaman pembuka.
class CampusApp extends StatelessWidget {
  const CampusApp({
    super.key,
    this.dashboardRepository = const EmptyDashboardRepository(),
  });

  final DashboardRepository dashboardRepository;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'campus_app',
    theme: AppTheme.data,
    home: AuthGate(repository: dashboardRepository),
  );
}

/// Memilih halaman login atau beranda berdasarkan sesi pengguna.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    this.repository = const EmptyDashboardRepository(),
  });

  final DashboardRepository repository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  final _service = AuthService();
  late final _leaves = LeaveRepository(session: () => _service.currentUser);
<<<<<<< Updated upstream
  // Data keuangan UKT juga simulasi lokal dan hilang saat aplikasi ditutup.
=======
>>>>>>> Stashed changes
  late final _finance = FinanceRepository(session: () => _service.currentUser);

  StudentProfile? _student;
  Timer? _sessionTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _onLogin(StudentProfile student) {
    if (!mounted) return;
    if (!_service.hasSession) {
      _service.logout();
      return;
    }
    setState(() {
      _student = student;
    });
    _scheduleSessionCheck();
  }

  void _scheduleSessionCheck() {
    _sessionTimer?.cancel();
    if (!mounted || _student == null) return;

    final remaining = _service.remainingSession;
    if (remaining <= Duration.zero) {
      _logout();
      return;
    }
    _sessionTimer = Timer(remaining, _checkSession);
  }

  void _checkSession() {
    if (!mounted || _student == null) return;
    if (!_service.hasSession) {
      _logout();
      return;
    }
    _scheduleSessionCheck();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkSession();
    }
  }

  void _logout() {
    if (_student != null) _leaves.clearDraft(_student!.nim);
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _service.logout();
    if (!mounted || _student == null) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _student = null;
    });
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _service.logout();
    _leaves.dispose();
    _finance.dispose();
<<<<<<< Updated upstream

=======
>>>>>>> Stashed changes
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.duration(context, 420),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: animation.drive(Tween<double>(begin: .985, end: 1)),
        child: child,
      ),
    ),
    child: _student == null
        ? LoginPage(
            key: const ValueKey('login'),
            service: _service,
            onLogin: _onLogin,
          )
        : _student!.role == UserRole.finance
        ? FinanceDashboardPage(
            key: ValueKey('finance-${_student!.nim}'),
            repository: _finance,
            onLogout: _logout,
          )
        : _student!.role != UserRole.student
        ? LeavePage(
            key: ValueKey('staff-${_student!.nim}'),
            repository: _leaves,
            onLogout: _logout,
          )
        : DashboardPage(
            key: const ValueKey('dashboard'),
            student: _student!,
            repository: widget.repository,
            leaveRepository: _leaves,
            onLogout: _logout,
          ),
  );
}
