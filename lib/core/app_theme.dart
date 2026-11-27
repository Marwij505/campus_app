// Pusat pengaturan tampilan yang dipakai CampusApp.
// Warna, font, kotak input, dan pesan singkat didefinisikan sekali agar seragam.
// Mengubah nilai di sini dapat memengaruhi banyak halaman sekaligus.

import 'package:material_ui/material_ui.dart';

/// Warna dan font mengikuti index.css Figma.
// Kumpulan aturan warna dan tulisan; tidak perlu dibuat menjadi objek.
abstract final class AppTheme {
  // Palet warna bersama. Format 0xFFRRGGBB memuat kepekatan dan komponen merah/hijau/biru.
  static const ink = Color(0xFF08142A);
  static const red = Color(0xFFBD2134);
  static const blue = Color(0xFF174C8A);
  static const green = Color(0xFF22D866);
  static const paper = Color(0xFFEEF9FB);
  static const muted = Color(0xFF697581);
  static const pagePadding = EdgeInsets.all(16);
  static const contentWidth = 1100.0;
  static const controlShape = RoundedRectangleBorder();
  static const sectionTitle = TextStyle(
    fontFamily: 'SpaceMono',
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.bold,
    color: ink,
  );
  static const identityGradient = LinearGradient(
    colors: [blue, ink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Alamat gambar di dalam paket aplikasi, bukan alamat gambar dari internet.
  static const backgroundAsset = 'assets/images/pixel-campus.png';

  /// Font pixel digunakan untuk judul dan label retro.
  ///
  /// Isi form menggunakan Space Mono supaya mudah dibaca.
  // Buat gaya judul pixel dengan ukuran dari pemanggil dan warna bawaan bila tidak diisi.
  static TextStyle pixel(double size, {Color color = ink}) => TextStyle(
    fontFamily: 'PressStart2P',
    fontSize: size,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: color,
  );

  // Susun aturan visual bawaan yang akan diterima widget melalui MaterialApp.
  static ThemeData get data => ThemeData(
    useMaterial3: true,
    fontFamily: 'SpaceMono',
    scaffoldBackgroundColor: paper,

    // Pasangkan warna dengan perannya: utama, permukaan kartu, teks, dan kesalahan.
    colorScheme: ColorScheme.fromSeed(seedColor: blue)
        .copyWith(primary: blue, surface: paper, onSurface: ink, error: red),

    // Gaya teks isi dibuat lebih mudah dibaca daripada font pixel untuk judul.
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.bold,
        color: ink,
      ),
      titleLarge: sectionTitle,
      titleMedium: TextStyle(fontSize: 14, height: 1.5, color: ink),
      titleSmall: TextStyle(
        fontSize: 12,
        height: 1.5,
        fontWeight: FontWeight.bold,
        color: ink,
      ),
      bodyLarge: TextStyle(fontSize: 12, height: 1.5, color: ink),
      bodyMedium: TextStyle(fontSize: 12, height: 1.5, color: ink),
      bodySmall: TextStyle(fontSize: 11, height: 1.5, color: muted),
      labelLarge: TextStyle(
        fontSize: 12,
        height: 1.5,
        fontWeight: FontWeight.bold,
      ),
      labelMedium: TextStyle(fontSize: 11, height: 1.5),
      labelSmall: TextStyle(fontSize: 10, height: 1.5),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: red,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'SpaceMono',
        fontSize: 14,
        height: 1.4,
        color: Colors.white,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFDDE3E8),
        disabledForegroundColor: const Color(0xFF52606D),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: controlShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: blue,
        disabledForegroundColor: muted,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        side: const BorderSide(color: blue, width: 2),
        shape: controlShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: blue,
        minimumSize: const Size(48, 48),
        shape: controlShape,
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: controlShape,
      side: BorderSide(color: blue),
      selectedColor: Color(0xFFDCEBFA),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(fontFamily: 'SpaceMono', fontSize: 12, color: ink),
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: TextStyle(
        fontFamily: 'SpaceMono',
        fontSize: 12,
        height: 1.5,
        color: ink,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'SpaceMono',
        fontSize: 11,
        height: 1.5,
        color: muted,
      ),
      selectedColor: blue,
      selectedTileColor: Color(0xFFDCEBFA),
    ),

    // Atur pesan singkat yang muncul sementara di bagian bawah layar.
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
    ),

    // Gaya input diterapkan otomatis pada seluruh TextFormField.
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      hintStyle: const TextStyle(fontSize: 12, color: muted),
      labelStyle: const TextStyle(fontSize: 12, color: muted),
      border: _border(ink),
      enabledBorder: _border(ink),
      focusedBorder: _border(green),
      errorBorder: _border(red),
      focusedErrorBorder: _border(red),
      errorMaxLines: 3,
    ),
  );

  // Buat bingkai kotak bersudut tajam; warna menunjukkan keadaan input.
  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: color, width: 2),
  );
}
