// Ringkasan kemajuan belajar dalam empat kartu dan kumpulan grafik.
// Setiap batang membandingkan capaian dengan target menggunakan safeRatio.
// Angka yang belum tersedia tetap kosong; tampilan tidak menebak nilai mahasiswa.

import 'package:material_ui/material_ui.dart';

import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import '../../data/dashboard_models.dart';
import 'academic_charts.dart';
import 'dashboard_widgets.dart';

// Panel yang menyatukan ukuran kemajuan, bantuan membaca, dan grafik.
class StudyProgressPanel extends StatelessWidget {
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  const StudyProgressPanel({super.key, required this.data});
  // Paket data beranda menyediakan ringkasan dan riwayat semester untuk grafik.
  final DashboardData data;
  @override
  // build menyusun tampilan ketika Flutter memintanya.
  Widget build(BuildContext context) {
    // Nama singkat untuk bagian kemajuan agar pengaturan kartu lebih mudah dibaca.
    final p = data.progress;
    // Proporsi nilai A = jumlah mata kuliah bernilai A dibagi semua mata kuliah yang dinilai.
    final aRatio = safeRatio(p.aGrades, p.gradedCourses);
    return DashboardPanel(
      title: 'KEMAJUAN BELAJAR',
      icon: Icons.trending_up,
      action: DashboardAction(
        'Cara baca',
        // Tampilkan kotak bantuan Cara baca tanpa berpindah halaman.
        () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cara membaca kemajuan'),
            content: const SingleChildScrollView(
              child: Text(
                'Masa studi membandingkan semester yang ditempuh dengan batas studi. '
                'SKS lulus dibandingkan syarat kelulusan. IPK memakai skala 4.00. '
                'Perolehan nilai A dihitung dari mata kuliah yang sudah dinilai. '
                'Tanda — berarti data belum tersedia, bukan nilai nol. '
                'Grafik hanya muncul ketika data pendukung sudah tersedia.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
        icon: Icons.info_outline,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResponsiveCards(
            minWidth: 180,
            children: [
              _ProgressCard(
                // Bandingkan semester saat ini dengan batas semester studi.
                title: 'MASA STUDI',
                icon: Icons.hourglass_bottom,
                value: p.currentSemester?.toString(),
                suffix: p.maxSemesters == null
                    ? null
                    : '/${p.maxSemesters} smt',
                progress: safeRatio(p.currentSemester, p.maxSemesters),
                color: AppTheme.blue,
              ),
              _ProgressCard(
                // Bandingkan jumlah SKS lulus dengan SKS yang disyaratkan.
                title: 'SKS LULUS',
                icon: Icons.school_outlined,
                value: p.passedCredits?.toString(),
                suffix: p.requiredCredits == null
                    ? null
                    : '/${p.requiredCredits}',
                progress: safeRatio(p.passedCredits, p.requiredCredits),
                color: const Color(0xFF1AA95A),
              ),
              _ProgressCard(
                // Tampilkan IPK dua angka desimal dan gunakan 4 sebagai acuan batang kemajuan.
                title: 'INDEKS PRESTASI',
                icon: Icons.star_outline,
                value: p.gpa?.toStringAsFixed(2),
                suffix: p.gpa == null ? null : '/4.00',
                progress: safeRatio(p.gpa, 4),
                color: const Color(0xFFED7D21),
                caption: p.predicate,
              ),
              _ProgressCard(
                // Ubah proporsi 0..1 menjadi persen 0..100 untuk tulisan pada kartu.
                title: 'PEROLEHAN NILAI A',
                icon: Icons.emoji_events_outlined,
                value: aRatio == null
                    ? null
                    : (aRatio * 100).toStringAsFixed(0),
                suffix: aRatio == null ? null : '%',
                progress: aRatio,
                color: const Color(0xFF873DD1),
                caption: aRatio == null
                    ? null
                    : '${p.aGrades} dari ${p.gradedCourses} mata kuliah',
              ),
            ],
          ),
          const SizedBox(height: 22),
          // Teruskan paket yang sama agar grafik dan kartu membaca sumber data yang sama.
          AcademicCharts(data: data),
        ],
      ),
    );
  }
}

/// Bar abu-abu dengan tanda — berarti belum ada nilai. Tidak dianggap nilai 0%.
// Satu kartu kemajuan dengan angka, satuan, warna, dan batang beranimasi.
class _ProgressCard extends StatelessWidget {
  // Constructor menerima data/pengaturan awal ketika objek ini dibuat.
  const _ProgressCard({
    required this.title,
    required this.icon,
    required this.value,
    required this.suffix,
    required this.progress,
    required this.color,
    this.caption,
  });
  final String title;
  final IconData icon;
  // Angka sebagai teks, satuan di belakangnya, dan penjelasan tambahan boleh belum tersedia.
  final String? value, suffix, caption;
  // Panjang batang dari 0 sampai 1; null berarti belum dapat dihitung.
  final double? progress;
  final Color color;
  @override
  // build menyusun tampilan ketika Flutter memintanya.
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FBFF),
      border: Border.all(color: const Color(0xFFD5E0ED), width: 2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 4,
          children: [
            Text(value ?? '—', style: AppTheme.pixel(19)),
            if (suffix != null)
              Text(
                suffix!,
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
          ],
        ),
        const SizedBox(height: 15),
        // Jelaskan nilai kepada pembaca layar, termasuk perbedaan kosong dan nol persen.
        Semantics(
          label: progress == null
              ? '$title: belum tersedia'
              : '$title: ${(progress! * 100).round()} persen',
          child: TweenAnimationBuilder<double>(
            // Isi batang bergerak dari nol ke capaian. Jika data kosong, batang tetap kosong
            // sementara teks dan label aksesibilitas menyatakan bahwa data belum tersedia.
            tween: Tween(begin: 0, end: progress ?? 0),
            duration: AppMotion.duration(context, 600),
            builder: (context, value, child) => LinearProgressIndicator(
              value: value,
              minHeight: 7,
              color: color,
              backgroundColor: const Color(0xFFE5EDF5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          // Utamakan keterangan dari data; jika tidak ada, gunakan penjelasan umum sesuai kondisi.
          caption ??
              (value == null ? 'Data belum tersedia.' : 'Ringkasan akademik'),
          style: const TextStyle(fontSize: 10, color: AppTheme.muted),
        ),
      ],
    ),
  );
}
