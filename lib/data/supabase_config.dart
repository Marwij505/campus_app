// Konfigurasi koneksi Supabase untuk campus_app.
class SupabaseConfig {
  static const url = 'https://aaotomrodylonchlwlwz.supabase.co';

  // Ganti nilai di bawah ini dengan anon/publishable key dari Supabase Dashboard.
  static const anonKey = 'sb_publishable_GXPHJEgkLZPF6iBbtoifUQ_lx9ntb8j';

  static bool get isConfigured =>
      anonKey.isNotEmpty && !anonKey.startsWith('PASTE_');
}
