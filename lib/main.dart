// Titik awal aplikasi dan pengatur perpindahan login/beranda.
//
// AuthService menentukan apakah sesi masih valid.
// AuthGate mengatur timer dan memperbarui tampilan ketika sesi habis.

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'core/app_motion.dart';
import 'core/app_theme.dart';
import 'data/auth_service.dart';
import 'data/supabase_auth_service.dart';
import 'core/config/supabase_config.dart';
import 'core/config/app_startup.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'features/auth/reset_password_page.dart';
import 'data/dashboard_repository.dart';
import 'features/academic/academic_repository.dart';
import 'features/academic/academic_page.dart';
import 'data/student_profile.dart';
import 'features/auth/login_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/leave/leave_repository.dart';
import 'features/leave/leave_page.dart';
import 'features/leave/permission_repository.dart';
import 'features/chatbot/campus_chat_repository.dart';
import 'features/chatbot/chat_controller.dart';
import 'features/chatbot/chat_page.dart';

Future<void> main() async {
  // Siapkan Flutter sebelum menggunakan layanan dan aset.
  WidgetsFlutterBinding.ensureInitialized();

  // Daftarkan lisensi font untuk halaman lisensi standar Flutter.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Press Start 2P',
    ], await rootBundle.loadString('assets/fonts/PressStart2P-OFL.txt'));

    yield LicenseEntryWithLineBreaks([
      'Space Mono',
    ], await rootBundle.loadString('assets/fonts/SpaceMono-OFL.txt'));
  });

  // Mulai aplikasi dari widget utama.
  runApp(
    AppStartup(initialize: SupabaseConfig.initialize, child: const CampusApp()),
  );
}

/// Menetapkan tema, nama aplikasi, dan halaman pembuka.
class CampusApp extends StatelessWidget {
  const CampusApp({super.key, this.dashboardRepository, this.authService});

  // Sumber data beranda masih mengembalikan data kosong.
  // Nantinya dapat diganti dengan repository yang memanggil API.
  // M2: null now selects SupabaseAcademicRepository in the authenticated gate.
  final DashboardRepository? dashboardRepository;
  // Tes menyuntikkan fake; aplikasi normal selalu memakai Supabase.
  final AuthService? authService;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'campus_app',
    theme: AppTheme.data,
    home: AuthGate(repository: dashboardRepository, service: authService),
  );
}

/// Memilih halaman login atau beranda berdasarkan sesi pengguna.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.repository, this.service});

  // Teruskan sumber data ke dashboard setelah login.
  final DashboardRepository? repository;
  final AuthService? service;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

/// Menyimpan profil dan mengatur logout otomatis.
///
/// WidgetsBindingObserver mendengarkan perubahan status aplikasi,
/// termasuk ketika aplikasi kembali aktif dari background.
class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  // Satu layanan digunakan bersama untuk login, reset, dan logout.
  late final _service =
      widget.service ?? SupabaseAuthService(Supabase.instance.client);
  late final DashboardRepository _repository =
      widget.repository ??
      (widget.service == null
          ? SupabaseAcademicRepository(Supabase.instance.client)
          : const EmptyDashboardRepository());
  // Legacy repository remains only for fixture previews; real sessions use Cloud.
  late final _leaves = LeaveRepository(session: () => _service.currentUser);
  late final PermissionRepository? _permissions = switch (_service) {
    SupabaseAuthService(:final client) => SupabasePermissionRepository(client),
    _ => null,
  };
  late final CampusChatRepository? _campusChat = switch (_service) {
    SupabaseAuthService(:final client) => SupabaseCampusChatRepository(client),
    _ => null,
  };

  Future<void> _openStaffChat() async {
    final user = _service.currentUser;
    if (user == null) return;
    final chat = ChatController(campus: _campusChat)..updateProfile(user);
    chat.openLeave = _openPermissions;
    void guardSession() {
      if (mounted && _service.currentUser?.id != user.id) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }

    _service.addListener(guardSession);
    try {
      await Navigator.of(context)
          .push(AppMotion.route(ChatPage(controller: chat)));
    } finally {
      _service.removeListener(guardSession);
      chat.dispose();
    }
  }

  void _openPermissions() => Navigator.of(context).push(
    AppMotion.route(
      LeavePage(
        repository: _leaves,
        cloudRepository: _permissions,
        onLogout: _logout,
      ),
    ),
  );

  // null berarti pengguna belum login atau sudah keluar.
  StudentProfile? _student;

  // Timer untuk memeriksa sesi saat batas waktu tercapai.
  Timer? _sessionTimer;

  @override
  void initState() {
    super.initState();

    // Mulai mendengarkan perubahan status aplikasi.
    WidgetsBinding.instance.addObserver(this);
    _service.addListener(_serviceChanged);
  }

  // Profil edit, pemulihan, atau pencabutan sesi diperlihatkan pada seluruh halaman.
  void _serviceChanged() {
    if (!mounted) return;
    final user = _service.currentUser;
    if (user == null && _student != null) {
      _leaves.clearDraft(_student!.nim);
      // Data simulasi pengguna nyata tidak ikut tertinggal untuk sesi berikutnya.
      if (_student!.id != null) _leaves.clearSessionData();
      Navigator.of(context).popUntil((route) => route.isFirst);
      _sessionTimer?.cancel();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    }
    setState(() => _student = user);
    if (user != null) _scheduleSessionCheck();
  }

  /// Menerima profil dari halaman login.
  void _onLogin(StudentProfile student) {
    // Jangan memperbarui widget yang sudah ditutup.
    if (!mounted) return;

    // Tolak pembukaan dashboard jika sesi sudah tidak valid.
    if (!_service.hasSession) {
      _service.logout();
      return;
    }

    // Simpan profil agar build menampilkan dashboard.
    setState(() {
      _student = student;
    });

    // Mulai menghitung sisa waktu menuju kedaluwarsa.
    _scheduleSessionCheck();
  }

  /// Memasang timer berdasarkan sisa waktu yang sebenarnya.
  void _scheduleSessionCheck() {
    // Hindari beberapa timer aktif bersamaan.
    _sessionTimer?.cancel();

    // Tidak perlu timer jika widget ditutup atau pengguna belum login.
    if (!mounted || _student == null) return;

    final remaining = _service.remainingSession;

    // Jika waktunya sudah habis, keluar sekarang.
    if (remaining <= Duration.zero) {
      _logout();
      return;
    }

    // Timer sekali jalan; durasinya tidak memperpanjang sesi.
    _sessionTimer = Timer(remaining, _checkSession);
  }

  /// Memeriksa ulang sesi berdasarkan waktu kedaluwarsa.
  void _checkSession() {
    if (!mounted || _student == null) return;

    if (!_service.hasSession) {
      _logout();
      return;
    }

    // Jadwalkan ulang hanya untuk waktu sesi yang masih tersisa.
    _scheduleSessionCheck();
    unawaited(_service.checkSession());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Timer dapat tertunda ketika aplikasi berada di background.
      // Periksa kembali saat pengguna membuka aplikasi.
      _checkSession();
    }
  }

  /// Menangani tombol Keluar maupun kedaluwarsa otomatis.
  void _logout() {
    if (_student != null) _leaves.clearDraft(_student!.nim);
    // Hentikan timer dan hapus referensinya.
    _sessionTimer?.cancel();
    _sessionTimer = null;

    // Hapus sesi pada layanan.
    unawaited(_service.logout());

    // Tidak perlu memperbarui halaman jika sudah ditutup/belum login.
    if (!mounted || _student == null) return;

    // Tutup halaman atau dialog tambahan di atas halaman utama.
    // Pengguna tidak ditinggalkan pada halaman yang memerlukan login.
    Navigator.of(context).popUntil((route) => route.isFirst);

    // Mengosongkan profil membuat build memilih halaman login.
    setState(() {
      _student = null;
    });
  }

  @override
  void dispose() {
    // Bersihkan timer agar tidak berjalan setelah widget ditutup.
    _sessionTimer?.cancel();

    // Hentikan pemantauan perubahan status aplikasi.
    WidgetsBinding.instance.removeObserver(this);

    // Hapus sesi ketika AuthGate dibuang.
    _service.removeListener(_serviceChanged);
    unawaited(
      _service.logout().whenComplete(() {
        if (widget.service == null) _service.dispose();
      }),
    );
    _leaves.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    // Pertahankan transisi halus dari desain sebelumnya.
    // Halaman privat langsung dilepas saat logout; tidak dipertahankan animasi keluar.
    duration: _student == null
        ? Duration.zero
        : AppMotion.duration(context, 420),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,

    // Gabungkan fade dengan perubahan skala kecil.
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: animation.drive(Tween<double>(begin: .985, end: 1)),
        child: child,
      ),
    ),

    // Tanpa profil: tampilkan login.
    // Dengan profil: tampilkan dashboard.
    child: _service.recovering
        ? ResetPasswordPage(service: _service)
        : _student == null
        ? LoginPage(
            key: const ValueKey('login'),
            service: _service,
            onLogin: _onLogin,
          )
        : _student!.role != UserRole.student
        ? _repository is AcademicRepository
              ? AcademicPage(
                  key: ValueKey('academic-staff-${_student!.id}'),
                  repository: _repository,
                  onLogout: _logout,
                  onOpenPermissions: _permissions == null
                      ? null
                      : _openPermissions,
                  onOpenChat: _campusChat == null ? null : _openStaffChat,
                )
              : LeavePage(
                  key: ValueKey('staff-${_student!.nim}'),
                  repository: _leaves,
                  onLogout: _logout,
                  cloudRepository: _permissions,
                )
        : DashboardPage(
            key: const ValueKey('dashboard'),
            student: _student!,
            repository: _repository,
            leaveRepository: _leaves,
            permissionRepository: _permissions,
            chatRepository: _campusChat,
            authService: _service,
            onLogout: _logout,
          ),
  );
}
