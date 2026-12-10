// Konfigurasi koneksi Supabase untuk campus_app.
class SupabaseConfig {
  static const url = 'https://aaotomrodylonchlwlwz.supabase.co';

  // Ganti nilai di bawah ini dengan anon/publishable key dari Supabase Dashboard.
  static const anonKey = 'PASTE_ANON_KEY_ANDA_DI_SINI';

  static bool get isConfigured =>
      anonKey.isNotEmpty && !anonKey.startsWith('PASTE_');
}
