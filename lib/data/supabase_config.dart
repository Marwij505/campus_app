// Konfigurasi koneksi Supabase via --dart-define agar kredensial tidak di-hardcode.
// Jalankan aplikasi dengan:
// flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...

class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.anonKey});

  static const envUrl = String.fromEnvironment('SUPABASE_URL');
  static const envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const fromEnvironment = SupabaseConfig(
    url: envUrl,
    anonKey: envAnonKey,
  );

  final String url;
  final String anonKey;

  bool get isConfigured =>
      url.trim().isNotEmpty &&
      anonKey.trim().isNotEmpty &&
      (url.trim().startsWith('https://') || url.trim().startsWith('http://'));

  Uri restUri(String table, [Map<String, String>? query]) {
    final normalized = url.trim().endsWith('/')
        ? url.trim().substring(0, url.trim().length - 1)
        : url.trim();
    return Uri.parse('$normalized/rest/v1/$table').replace(
      queryParameters: query,
    );
  }

  Map<String, String> headers({bool preferReturn = false}) => {
    'apikey': anonKey.trim(),
    'Authorization': 'Bearer ${anonKey.trim()}',
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (preferReturn) 'Prefer': 'return=representation',
  };
}
