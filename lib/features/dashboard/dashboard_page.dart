// Pengatur utama beranda: mengambil data, menata panel, dan menangani navigasi.
// Data berasal dari repository; tampilan panelnya dipisah ke berkas-berkas lain.
// Alur baca: initState -> _load -> _content -> panel, lalu fungsi aksi untuk ketukan.
// Widget adalah konfigurasi layar; State menyimpan kondisi yang berubah saat dipakai.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import '../../core/responsive_layout.dart';
import '../../data/dashboard_models.dart';
import '../../data/dashboard_repository.dart';
import '../../data/student_profile.dart';
import '../../data/auth_service.dart';
import '../profile/profile_page.dart';
import '../../shared/pixel_widgets.dart';
import '../chatbot/chat_controller.dart';
import '../chatbot/campus_chat_repository.dart';
import '../chatbot/chat_launcher.dart';
import '../leave/leave_page.dart';
import '../leave/leave_repository.dart';
import '../leave/permission_repository.dart';
import '../academic/academic_repository.dart';
import '../academic/academic_page.dart';
import '../attendance/attendance_repository.dart';
import 'dashboard_detail_page.dart';
import 'dashboard_navigation.dart';
import 'dashboard_widgets.dart';
import 'executive_menu.dart';
import 'information_panels.dart';
import 'profile_panel.dart';
import 'payment_countdown.dart';
import 'study_progress_panel.dart';

/// Kerangka beranda. Repository boleh diganti tanpa mengubah tampilan.
// Halaman utama yang menerima profil, sumber data, dan aksi logout dari induknya.
class DashboardPage extends StatefulWidget {
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  const DashboardPage({
    super.key,
    required this.student,
    required this.onLogout,
    this.repository = const EmptyDashboardRepository(),
    this.clock,
    this.leaveRepository,
    this.permissionRepository,
    this.chatRepository,
    this.authService,
  });
  // Profil awal dari login; bisa dilengkapi oleh profil dari hasil repository.
  final StudentProfile student;
  // Fungsi tanpa hasil yang diberikan induk untuk mengakhiri sesi dan kembali ke login.
  final VoidCallback onLogout;
  // Penyedia data beranda; dapat diganti oleh API atau sumber khusus pengujian.
  final DashboardRepository repository;
  // Clock dapat disuntikkan oleh test agar tanggal/status kelas dapat diuji.
  // Jam opsional; jika tidak diberikan, halaman membaca waktu perangkat.
  final DateTime Function()? clock;
  final LeaveRepository? leaveRepository;
  final PermissionRepository? permissionRepository;
  final CampusChatRepository? chatRepository;
  final AuthService? authService;
  @override
  // Hubungkan konfigurasi widget dengan objek State yang menyimpan perubahan selama tampil.
  State<DashboardPage> createState() => _DashboardPageState();
}

// Pusat penyimpanan kondisi pemuatan, data, waktu, dan menu yang sedang aktif.
class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  // Chat dan draf bertahan saat kembali ke beranda, lalu dibersihkan ketika logout.
  late final _chat = ChatController(campus: widget.chatRepository);
  late final LeaveRepository _leaves;
  // Pengendali posisi gulir untuk scrollbar dan perintah kembali ke bagian atas.
  final _scroll = ScrollController();
  // Penanda lokasi panel agar tombol bawah dapat menggulir tepat ke tujuannya.
  final _profileKey = GlobalKey();
  final _scheduleKey = GlobalKey();
  final _academicKey = GlobalKey();
  AttendanceJson? _attendanceSummary;
  String? _attendancePeriod;
  String? _attendanceReadError;

  // Dashboard/Presensi/chat memakai RPC read yang sama. Bukan nilai akademik resmi.
  Future<void> _loadAttendanceSummary(int request, AcademicSnapshot snapshot) async {
    final repository = widget.repository;
    if (repository is! SupabaseAcademicRepository ||
        widget.student.role != UserRole.student || snapshot.periodId == null) {
      return;
    }
    try {
      final result = await AttendanceRepository(repository.client)
          .read('own_summary', snapshot.periodId!);
      if (!mounted || request != _requestId) return;
      setState(() {
        _attendanceSummary = result;
        _attendancePeriod = snapshot.periodId;
        _attendanceReadError = null;
      });
    } catch (_) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _attendanceSummary = null;
        _attendanceReadError = 'Ringkasan presensi gagal dibaca. Coba muat ulang.';
      });
    }
  }

  // Menyimpan tombol terakhir yang dipilih pada navigasi bawah.
  int _selectedNavigation = 0;
  // Paket data yang sedang ditampilkan; awalnya kosong sambil menunggu pemuatan.
  DashboardData _data = const DashboardData();
  // true menampilkan indikator pemuatan dan menonaktifkan tombol muat ulang.
  bool _loading = true;
  // Pesan pemuatan gagal; null berarti belum ada kesalahan yang perlu ditampilkan.
  String? _error;
  // Nomor urut permintaan untuk mencegah respons lama menimpa hasil permintaan terbaru.
  int _requestId = 0;
  bool _refreshing = false;
  // Pembaruan berkala agar tanggal dan status kelas mengikuti waktu berjalan.
  Timer? _clockTimer;
  // Waktu acuan tampilan; diisi saat halaman pertama kali dibuat.
  late DateTime _now;

  @override
  // Saat halaman muncul pertama kali, baca jam, muat data, dan mulai pembaruan per menit.
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _leaves =
        widget.leaveRepository ??
        LeaveRepository(session: () => widget.student);
    _chat.openLeave = _openLeave;
    _chat.updateProfile(widget.student);
    _now = (widget.clock ?? DateTime.now)().toLocal();
    _load();
    // Timer hanya mengubah status/tanggal setiap menit, bukan setiap frame.
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        if (widget.repository is AcademicRepository) {
          final lifecycle = WidgetsBinding.instance.lifecycleState;
          if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
            return;
          }
          _load(silent: true);
          return;
        }
        setState(() => _now = (widget.clock ?? DateTime.now)().toLocal());
      }
    });
  }

  @override
  // Jika induk mengganti sumber data atau NIM, ambil ulang data untuk konfigurasi baru.
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.student != widget.student) {
      _chat.updateProfile(widget.student);
    }
    if (oldWidget.repository != widget.repository ||
        oldWidget.student.nim != widget.student.nim) {
      _load();
    }
  }

  /// Respons permintaan lama diabaikan bila permintaan baru sudah dimulai.
  /// Kesalahan ditampilkan terpisah, tidak diubah menjadi data kosong.
  Future<void> _load({bool silent = false}) async {
    if (silent && _refreshing) return;
    _refreshing = true;
    // Tambah nomor permintaan lalu simpan salinannya untuk memeriksa respons nanti.
    final request = ++_requestId;
    setState(() {
      if (!silent) _loading = true;
      _error = null;
    });
    try {
      // Tunggu paket data sesuai NIM; layar tetap dapat menampilkan indikator loading.
      final result = await widget.repository.load(widget.student.nim);
      // Abaikan hasil jika halaman sudah ditutup atau sudah ada permintaan yang lebih baru.
      if (!mounted || request != _requestId) {
        return;
      }
      setState(() {
        // Simpan hasil dan hentikan loading dalam setState agar panel diperbarui.
        _data = result;
        final repository = widget.repository;
        if (repository is AcademicRepository && repository.latest != null) {
          _now = repository.latest!.now;
        }
        _loading = false;
      });
      if (widget.repository is AcademicRepository &&
          (widget.repository as AcademicRepository).latest != null) {
        final snap = (widget.repository as AcademicRepository).latest!;
        if (_attendancePeriod != snap.periodId) {
          setState(() { _attendanceSummary = null; _attendanceReadError = null; });
        }
        unawaited(_loadAttendanceSummary(request, snap));
      }
    } catch (e) {
      // Jika sumber data gagal, tampilkan kesalahan yang bisa dicoba ulang.
      // Abaikan hasil jika halaman sudah ditutup atau sudah ada permintaan yang lebih baru.
      if (!mounted || request != _requestId) {
        return;
      }
      setState(() {
        _error = e is AcademicException
            ? e.message
            : 'Data beranda gagal dimuat. Silakan coba lagi.';
        _loading = false;
      });
    } finally {
      if (request == _requestId) _refreshing = false;
    }
  }

  @override
  // Hentikan jam berkala dan lepaskan pengendali gulir saat beranda ditutup.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chat.dispose();
    if (widget.leaveRepository == null) _leaves.dispose();
    _clockTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.repository is! AcademicRepository) return;
    if (state == AppLifecycleState.resumed) {
      _load(silent: true);
    } else {
      // A response started before backgrounding must not anchor the resumed clock.
      ++_requestId;
      _refreshing = false;
    }
  }

  Future<void> _openAcademic(String title) async {
    final repository = widget.repository;
    if (repository is! AcademicRepository) {
      _unavailable(title);
      return;
    }
    await Navigator.of(context).push(
      AppMotion.route(AcademicPage(repository: repository, initialTab: title)),
    );
    if (mounted) _load();
  }

  /// Navigasi bawah hanya berpindah posisi di dalam dashboard.
  void _navigate(int index) {
    if (index < 0 || index > 3) return;

    if (index == 0) {
      if (!_scroll.hasClients) return;

      setState(() => _selectedNavigation = index);
      _scroll.animateTo(
        0,
        duration: AppMotion.duration(context, 420),
        curve: Curves.easeInOutCubic,
      );
      return;
    }

    // Setiap pilihan menunjuk panel yang sudah ada di landing page.
    final targetKey = switch (index) {
      1 => _scheduleKey,
      2 => _academicKey,
      _ => _profileKey,
    };
    final targetContext = targetKey.currentContext;

    // Panel jadwal/akademik belum tampil saat pemuatan atau ketika terjadi error.
    if (targetContext == null) {
      _message(
        _loading
            ? 'Beranda sedang dimuat. Coba lagi sebentar.'
            : 'Bagian ini belum tersedia. Coba muat ulang beranda.',
      );
      return;
    }

    setState(() => _selectedNavigation = index);

    // Posisi dihitung dari widget, sehingga tidak bergantung tinggi kartu atau HP.
    Scrollable.ensureVisible(
      targetContext,
      alignment: 0,
      duration: AppMotion.duration(context, 420),
      curve: Curves.easeInOutCubic,
    );
  }

  // Tampilkan satu pesan singkat; hapus pesan lama agar pemberitahuan tidak menumpuk.
  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Halaman ringkas untuk membaca daftar lengkap/detail.
  /// Fitur transaksi seperti KRS/pembayaran belum dilaksanakan pada tahap beranda.
  void _details(String title, Widget child) {
    Navigator.of(context).push(
      AppMotion.route(
        DashboardDetailPage(title: title, chat: _chat, child: child),
      ),
    );
  }

  // Buka penjelasan bahwa modul ini belum terhubung, tanpa menjalankan transaksi.
  void _unavailable(String title) =>
      Navigator.of(context)
          .push(AppMotion.route(DashboardDetailPage.empty(title, chat: _chat)));

  // Buka tanggal dan isi lengkap satu berita/pengumuman; teks isi bisa disalin.
  void _openNotice(CampusNotice item) => _details(
    item.title,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          campusDate(item.publishedAt.toLocal()),
          style: const TextStyle(color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        SelectableText(item.body),
      ],
    ),
  );

  // Buka seluruh daftar informasi atau pesan kosong jika daftar belum tersedia.
  void _allNotices(String title, List<CampusNotice> items) => _details(
    title,
    items.isEmpty
        ? DashboardEmpty(title: 'Belum ada ${title.toLowerCase()}')
        : Column(
            children: [
              for (final item in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.title),
                  subtitle: Text(campusDate(item.publishedAt.toLocal())),
                  onTap: () => _openNotice(item),
                ),
            ],
          ),
  );

  // Tampilkan seluruh jadwal berurutan, termasuk yang bukan hari ini.
  void _allSchedules() {
    if (widget.repository is AcademicRepository) {
      _openAcademic('Jadwal Kuliah');
      return;
    }
    // Buat salinan daftar agar pengurutan halaman detail tidak mengubah data asal.
    final items = [..._data.classes]
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    _details(
      'Jadwal Kuliah',
      items.isEmpty
          ? const DashboardEmpty(
              title: 'Belum ada jadwal kuliah',
              icon: Icons.calendar_month_outlined,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items) ...[
                  Text(campusDate(campusWib(item.startsAt))),
                  const SizedBox(height: 8),
                  ClassScheduleCard(
                    item: item,
                    now: _now,
                    onTap: () => _classDetails(item),
                  ),
                ],
              ],
            ),
    );
  }

  // Buka rincian satu kuliah dengan tanggal dan kartu informasi kelas.
  void _classDetails(ClassSchedule item) => _details(
    'Detail Kuliah',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(campusDate(campusWib(item.startsAt))),
        const SizedBox(height: 12),
        ClassScheduleCard(item: item, now: _now, onTap: () {}),
      ],
    ),
  );

  // Akses Cepat dan Executive Menu memakai tujuan yang sama.
  // Biodata memakai layanan profil; modul yang belum siap membuka halaman kosong.
  void _quickAction(String label) {
    // November: Nilai masih unavailable; Desember: tab Presensi berfungsi.
    if (label == 'Nilai & Presensi' && widget.repository is AcademicRepository) {
      _openAcademic('Presensi');
      return;
    }
    if (widget.repository is AcademicRepository &&
        (academicDestinations.contains(label) || label == 'Tagihan')) {
      _openAcademic(label == 'Tagihan' ? 'Pembayaran' : label);
      return;
    }
    switch (label) {
      case 'Biodata':
        if (widget.authService == null) {
          _unavailable(label);
          return;
        }
        Navigator.of(context).push(
          AppMotion.route(
            ProfilePage(service: widget.authService!, chat: _chat),
          ),
        );
      case 'Izin Online':
        _openLeave();
      case 'Smart Chatbot':
        openSmartChat(context, _chat);
      case 'Jadwal Kuliah':
        _allSchedules();
      default:
        _unavailable(label);
    }
  }

  void _openLeave() => Navigator.of(context).push(
    AppMotion.route(
      LeavePage(
        repository: _leaves,
        chat: _chat,
        cloudRepository: widget.permissionRepository,
      ),
    ),
  );

  @override
  // build menyusun tampilan ketika Flutter memintanya.
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      // Tablet memakai menu header dan seluruh lebar halaman untuk konten.
      final desktop = bounds.maxWidth >= ResponsiveLayout.desktop;
      final compact = bounds.maxWidth < ResponsiveLayout.tablet;
      final pagePadding = (bounds.maxWidth * .025).clamp(16.0, 24.0);
      // Deteksi teks yang diperbesar agar header dapat memberi ruang lebih banyak.
      final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      return Scaffold(
        // HP memakai satu tombol chat di tengah navigasi, tanpa tombol duplikat.
        floatingActionButton: compact ? null : ChatLauncher(controller: _chat),
        // Bagian paling atas berisi identitas aplikasi dan tombol navigasi.
        appBar: AppBar(
          backgroundColor: AppTheme.red,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          elevation: 0,
          toolbarHeight: 72,
          automaticallyImplyLeading: false,
          titleSpacing: 12,
          title: Row(
            children: [
              // Sembunyikan logo kecil ketika tulisan diperbesar agar judul tetap muat.
              if (!largeText) ...[
                const FacultyMark(compact: true),
                const SizedBox(width: 10),
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SIAKAD',
                    style: AppTheme.pixel(11, color: Colors.white),
                  ),
                  const Text(
                    'FASILKOM',
                    style: TextStyle(fontSize: 9, color: Color(0xFFFFD6BD)),
                  ),
                ],
              ),
              // Di layar lebar, letakkan menu utama langsung di bagian atas.
              if (desktop) ...[
                const SizedBox(width: 22),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _topMenu(
                          'Beranda',
                          Icons.home_outlined,
                          () => _navigate(0),
                        ),
                        _topMenu(
                          'Biodata',
                          Icons.person_outline,
                          () => _quickAction('Biodata'),
                        ),
                        _topMenu(
                          'Pembayaran',
                          Icons.account_balance_outlined,
                          () => _quickAction('Pembayaran'),
                        ),
                        // Tiga kelompok menu berbagi daftar dengan versi HP.
                        ExecutiveDesktopMenu(onSelected: _quickAction),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (widget.repository is AcademicRepository)
              IconButton(
                tooltip: 'Notifikasi',
                onPressed: () => _openAcademic('Notifikasi'),
                icon: Badge(
                  label: Text(
                    '${(widget.repository as AcademicRepository).latest?.unread ?? 0}',
                  ),
                  child: const Icon(Icons.notifications_outlined),
                ),
              ),
            IconButton(
              // Tombol refresh mengambil ulang data dan dikunci selama proses masih berjalan.
              tooltip: 'Muat ulang beranda',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh, size: 21),
            ),
            if (!desktop)
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Buka menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu),
                ),
              ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout, size: 21),
            ),
            const SizedBox(width: 4),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(4),
            child: ColoredBox(
              color: AppTheme.ink,
              child: SizedBox(height: 4, width: double.infinity),
            ),
          ),
        ),
        // Menu geser untuk akses yang ringkas pada layar sempit.
        drawer: Drawer(
          child: SafeArea(
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Text('MENU SIAKAD', style: AppTheme.pixel(11)),
                ),
                ListTile(
                  leading: const Icon(Icons.home_outlined),
                  title: const Text('Beranda'),
                  onTap: () {
                    Navigator.pop(context);
                    _navigate(0);
                  },
                ),
                // Akses utama tetap langsung; pilihan akademik dikelompokkan di bawah.
                for (final entry in _quickEntries.where(
                  (entry) => [
                    'Biodata',
                    'Pembayaran',
                    'Tagihan',
                  ].contains(entry.label),
                ))
                  ListTile(
                    leading: Icon(entry.icon),
                    title: Text(entry.label),
                    onTap: () {
                      Navigator.pop(context);
                      _quickAction(entry.label);
                    },
                  ),
                // Tutup menu geser sebelum menjalankan navigasi halaman induk.
                ExecutiveMobileMenu(
                  onSelected: (destination) {
                    Navigator.pop(context);
                    _quickAction(destination);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Keluar'),
                  onTap: () {
                    Navigator.pop(context);
                    widget.onLogout();
                  },
                ),
              ],
            ),
          ),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Latar memenuhi halaman tanpa menyisakan jalur kosong di kiri.
            const RepaintBoundary(child: CampusBackground(dashboard: true)),
            SafeArea(
              top: false,
              // Gerakan tarik ke bawah tetap memuat ulang data beranda.
              child: RefreshIndicator(
                onRefresh: _load,
                child: Scrollbar(
                  controller: _scroll,
                  thumbVisibility: !compact,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Jarak tepi bertambah perlahan mengikuti lebar, bukan meloncat.
                    padding: EdgeInsets.all(pagePadding),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: ResponsiveLayout.maxContentWidth,
                        ),
                        child: _content(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        // Pada layar kecil, empat tujuan mengapit tombol utama Smart Chatbot.
        bottomNavigationBar: compact
            ? DashboardNavigation(
                selectedIndex: _selectedNavigation,
                onSelected: _navigate,
                chatButton: ChatLauncher(controller: _chat, docked: true),
              )
            : null,
      );
    },
  );

  // Buat satu tombol menu atas dengan ikon dan tulisan.
  Widget _topMenu(String label, IconData icon, VoidCallback onTap) =>
      TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          shape: const RoundedRectangleBorder(),
        ),
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontSize: 11)),
      );

  // Susun isi utama berdasarkan keadaan memuat, gagal, atau berhasil mendapatkan data.
  Widget _content() {
    // Pilih profil repository bila tersedia; jika tidak, tetap tampilkan NIM dari login.
    final profile = widget.student.id != null
        ? widget.student
        : _data.student ?? widget.student;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('SELAMAT DATANG', style: AppTheme.pixel(9, color: AppTheme.blue)),
        if (profile.id != null) ...[
          const SizedBox(height: 12),
          Text(
            'Halo, ${profile.greetingName}.',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'Ruang akademikmu, dalam satu beranda.',
          style: TextStyle(fontSize: 11, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
        // Profil pada navigasi bawah menggulir ke kartu informasi mahasiswa.
        Entrance(
          key: _profileKey,
          child: ProfilePanel(
            student: profile,
            academicSemester: widget.repository is AcademicRepository
                ? (widget.repository as AcademicRepository)
                          .latest
                          ?.registration['semester']
                      as int?
                : null,
            academicEntryYear: widget.repository is AcademicRepository
                ? (widget.repository as AcademicRepository)
                          .latest
                          ?.registration['entry_year']
                      as int?
                : null,
          ),
        ),
        const SizedBox(height: 24),
        // Tampilkan penanda tunggu supaya pengguna tahu pemuatan belum selesai.
        if (_loading) ...[
          const LinearProgressIndicator(minHeight: 3),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Memuat beranda…'),
          ),
        ],
        // Kesalahan punya kotak dan tombol coba lagi tersendiri, berbeda dari data kosong.
        if (_error != null) ...[
          PixelPanel(
            color: const Color(0xFFFFF0F0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_error!),
                const SizedBox(height: 10),
                DashboardAction('Coba lagi', _load),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        // Peringatan tagihan hanya tampil jika backend benar-benar memberi jumlahnya.
        if (!_loading &&
            _error == null &&
            widget.repository is! AcademicRepository &&
            (_data.outstandingBillCount ?? 0) > 0) ...[
          PixelPanel(
            color: const Color(0xFFFFF0F0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.receipt_long, color: AppTheme.red),
                Text(
                  'Ada ${_data.outstandingBillCount} tagihan belum dibayar.',
                ),
                DashboardAction('Lihat tagihan', () => _quickAction('Tagihan')),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (!_loading && _error == null) ...[
          if (widget.repository is AcademicRepository &&
              (widget.repository as AcademicRepository).latest != null) ...[
            _academicSummary((widget.repository as AcademicRepository).latest!),
            const SizedBox(height: 16),
          ],
          _agendaBanner(),
          const SizedBox(height: 20),
        ],
        Text('AKSES CEPAT', style: AppTheme.pixel(9, color: AppTheme.blue)),
        const SizedBox(height: 14),
        Entrance(delay: 60, child: _quickGrid()),
        const SizedBox(height: 24),
        // Sembunyikan panel data saat gagal memuat, agar tidak menyesatkan pengguna.
        if (!_loading && _error == null) _responsivePanels(),
        const SizedBox(height: 28),
        const Text(
          'CAMPUS APP · SIAKAD FASILKOM',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: AppTheme.muted),
        ),
        // Ruang ekstra di akhir beranda agar tombol chat tidak menutupi footer.
        const SizedBox(height: 88),
      ],
    );
  }

  // Separate current semester, payment timing and reminders without extra reads.
  Widget _academicSummary(AcademicSnapshot s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ResponsiveCards(
        minWidth: 400,
        maximum: 2,
        children: [
          DashboardPanel(
            title: 'SEMESTER BERJALAN',
            icon: Icons.school_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.stage, style: AppTheme.sectionTitle),
                const SizedBox(height: 8),
                Text(
                  'Semester ${s.registration['semester'] ?? '-'} · ${s.period['label'] ?? ''}',
                ),
                const SizedBox(height: 12),
                Text('KRS: ${academicStatus(s.krs['status'])}'),
                const SizedBox(height: 12),
                DashboardAction(
                  '${s.unread} notifikasi belum dibaca',
                  () => _openAcademic('Notifikasi'),
                ),
                if (s.demo) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Data simulasi · Kurikulum 2026',
                    style: TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                ],
              ],
            ),
          ),
          DashboardPanel(
            title: 'PEMBAYARAN SEMESTER',
            icon: Icons.receipt_long_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.activeBills.isNotEmpty)
                  Text(
                    'Ada ${s.activeBills.length} tagihan belum dibayar.',
                    style: const TextStyle(color: AppTheme.red),
                  ),
                PaymentCountdown(snapshot: s),
                DashboardAction('Lihat tagihan', () => _quickAction('Tagihan')),
              ],
            ),
          ),
        ],
      ),
      if (widget.student.role == UserRole.student) ...[
        const SizedBox(height: 12),
        DashboardPanel(
          title: 'RINGKASAN PRESENSI SIMULASI',
          icon: Icons.fact_check_outlined,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_attendanceReadError != null) Text(_attendanceReadError!),
            if (_attendanceReadError == null && _attendanceSummary == null)
              const Text('Presensi belum dimuat untuk periode ini.'),
            if (_attendanceSummary?['data'] is Map) ...[
              Text('Periode: ${_attendancePeriod ?? '-'}'),
              Text('Hadir: ${(_attendanceSummary!['data'] as Map)['H'] ?? '-'} · '
                   'Izin: ${(_attendanceSummary!['data'] as Map)['I'] ?? '-'} · '
                   'Sakit: ${(_attendanceSummary!['data'] as Map)['S'] ?? '-'} · '
                   'Alpa: ${(_attendanceSummary!['data'] as Map)['A'] ?? '-'}'),
              Text('Kehadiran: ${(_attendanceSummary!['data'] as Map)['attendance_percent'] ?? 'Belum dapat dihitung'}'),
              Text('Perlu tinjauan: ${(_attendanceSummary!['data'] as Map)['needs_review_count'] ?? '-'}'),
              Text('Sumber server: ${academicTime(_attendanceSummary!['server_now'])}'),
            ],
            DashboardAction('Lihat detail presensi', () => _openAcademic('Presensi')),
            const Text('Presensi simulasi, bukan catatan resmi universitas.',
              style: TextStyle(fontSize: 11, color: AppTheme.muted)),
          ]),
        ),
      ],
      if (s.alerts.isNotEmpty) ...[
        const SizedBox(height: 16),
        DashboardPanel(
          title: 'PENGINGAT',
          icon: Icons.notifications_active_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final alert in s.alerts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(alert),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      const Text('Layanan akademik', style: AppTheme.sectionTitle),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final destination in academicDestinations)
            DashboardAction(
              academicTitle(destination),
              () => _openAcademic(destination),
            ),
        ],
      ),
    ],
  );

  // Ringkas kelas yang sedang berlangsung atau yang akan dimulai berikutnya.
  Widget _agendaBanner() {
    final next = activeOrNextClass(_data.classes, _now);
    // Kelas pilihan belum berakhir; jika waktu mulai sudah lewat, kelas sedang berlangsung.
    final ongoing = next != null && !next.startsAt.isAfter(_now);
    return PixelPanel(
      color: const Color(0xFFF2F8FF),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            next == null ? Icons.event_note_outlined : Icons.school_outlined,
            color: AppTheme.blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next == null
                      ? 'Belum ada informasi kuliah terdekat'
                      : ongoing
                      ? 'Kuliah sedang berlangsung'
                      : 'Kuliah berikutnya',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  next == null
                      ? 'Informasi akan muncul setelah jadwal tersedia.'
                      : '${next.code} · ${next.title}\n${campusDate(campusWib(next.startsAt))} · ${campusTime(next.startsAt)} – ${campusTime(next.endsAt)}',
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
                if (next != null) ...[
                  const SizedBox(height: 12),
                  DashboardAction('Lihat detail', () => _classDetails(next)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Susun tombol akses cepat dalam jumlah kolom yang mengikuti lebar dan ukuran tulisan.
  Widget _quickGrid() => LayoutBuilder(
    builder: (context, bounds) {
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
      final columns = scale >= 1.8 && bounds.maxWidth < 430
          ? 1
          : ResponsiveLayout.quickColumns(bounds.maxWidth / scale);
      // Kurangi ruang antar kolom, lalu bagi sisa lebar secara merata.
      final width = (bounds.maxWidth - (columns - 1) * 12) / columns;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final entry in _quickEntries)
            SizedBox(
              width: width,
              child: PixelTapSurface(
                label: entry.label,
                onTap: () => _quickAction(entry.label),
                borderColor: AppTheme.ink,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      color: entry.color.withValues(alpha: .1),
                      child: Icon(entry.icon, color: entry.color, size: 26),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      entry.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  // Siapkan isi panel satu kali, lalu pilih susunan desktop, tablet, atau satu kolom.
  Widget _responsivePanels() => LayoutBuilder(
    builder: (context, bounds) {
      // Panel jadwal menerima kelas hari ini serta kelas terdekat untuk informasi tambahan.
      final schedule = SchedulePanel(
        key: _scheduleKey,
        emptyTitle: widget.repository is AcademicRepository
            ? ((widget.repository as AcademicRepository).latest?.liveSchedule ==
                      true
                  ? 'Tidak ada kelas hari ini'
                  : (widget.repository as AcademicRepository).latest?.stage)
            : null,
        items: todayClasses(_data.classes, _now),
        now: _now,
        next: activeOrNextClass(_data.classes, _now),
        onAll: _allSchedules,
        onOpen: _classDetails,
      );
      final study = StudyProgressPanel(key: _academicKey, data: _data);
      // Aksi pengajuan masih memberi pesan; belum mengirim permintaan konseling ke server.
      final counseling = CounselingPanel(
        items: _data.counseling,
        onApply: () => _message(
          _data.counseling.isEmpty ? 'Jadwal konseling belum tersedia.' : 'Pengajuan konseling akan disambungkan ke backend pada tahap berikutnya.',
        ),
      );
      // Pengumuman dan berita memakai komponen yang sama dengan data/judul berbeda.
      final announcements = NoticePanel(
        title: 'PENGUMUMAN',
        emptyTitle: 'Belum ada pengumuman',
        items: _data.announcements,
        icon: Icons.campaign_outlined,
        onOpen: _openNotice,
        onAll: () => _allNotices('Pengumuman', _data.announcements),
      );
      final news = NoticePanel(
        title: 'BERITA',
        emptyTitle: 'Belum ada berita',
        items: _data.news,
        icon: Icons.newspaper_outlined,
        onOpen: _openNotice,
        onAll: () => _allNotices('Berita', _data.news),
      );
      // Ketukan panduan membuka teks isinya dalam halaman detail.
      final guides = GuidesPanel(
        items: _data.guides,
        onOpen: (guide) => _details(guide.title, SelectableText(guide.content)),
      );
      final scale = MediaQuery.textScalerOf(context).scale(1);
      // Susunan 7:3 memerlukan ruang cukup agar panel kanan tidak terlalu sempit.
      // Tablet lebar tetap memakai dua kolom seimbang pada bagian informasi.
      if (bounds.maxWidth >= 1100 && scale <= 1.3) {
        return Row(
          key: const ValueKey('desktop-panels'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 7, child: _stack([study, counseling])),
            const SizedBox(width: 24),
            Expanded(
              flex: 3,
              child: _stack([schedule, announcements, news, guides]),
            ),
          ],
        );
      }
      // Tablet memakai grid informasi; grafik memakai lebar utama agar terbaca.
      if (bounds.maxWidth >= 680 && scale <= 1.3) {
        return Column(
          key: const ValueKey('tablet-panels'),
          children: [
            ResponsiveCards(
              minWidth: 300,
              maximum: 2,
              children: [schedule, announcements, news, guides],
            ),
            const SizedBox(height: 24),
            study,
            const SizedBox(height: 24),
            counseling,
          ],
        );
      }
      return _stack([
        schedule,
        announcements,
        news,
        guides,
        study,
        counseling,
      ], key: const ValueKey('phone-panels'));
    },
  );

  // Susun daftar panel ke bawah dengan jarak 24 hanya di antara panel.
  Widget _stack(List<Widget> items, {Key? key}) => Column(
    key: key,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(height: 24),
        items[i],
      ],
    ],
  );
}

// Satu paket kecil berisi tulisan menu, ikon, dan warna tampilannya.
class _MenuEntry {
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  const _MenuEntry(this.label, this.icon, [this.color = AppTheme.blue]);
  final String label;
  final IconData icon;
  final Color color;
}

// Daftar nama, ikon, dan warna akses cepat juga dipakai untuk membentuk menu geser.
const _quickEntries = [
  _MenuEntry('Smart Chatbot', Icons.smart_toy_outlined, Color(0xFF873DD1)),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('Biodata', Icons.person_outline, Color(0xFF873DD1)),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('KRS', Icons.edit_note, Color(0xFFED7D21)),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('Jadwal Kuliah', Icons.calendar_month_outlined),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('Nilai & Presensi', Icons.bar_chart_outlined),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('Tagihan', Icons.receipt_long_outlined, Color(0xFFBB851E)),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('Pembayaran', Icons.account_balance_outlined, Color(0xFFBB851E)),
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  _MenuEntry('Konseling', Icons.handshake_outlined, Color(0xFF198754)),
  _MenuEntry('Izin Online', Icons.description_outlined, Color(0xFF198754)),
];
