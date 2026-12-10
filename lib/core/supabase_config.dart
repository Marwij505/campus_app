// Konfigurasi koneksi Supabase untuk SIAKAD FASILKOM (campus_app).

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class SupabaseConfig {
  static const String supabaseUrl = 'https://lilplylspxutdhajzzbz.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_iAJOhIeLSD5xzdfQuuQjhg_8IIOO2yy';

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  /// Menginisialisasi Supabase client dengan aman (fallback jika offline).
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabasePublishableKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Peringatan inisialisasi Supabase: $e');
    }
  }

  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;
}
