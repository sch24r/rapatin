/// Konfigurasi build. Dipasok lewat `--dart-define-from-file=.env.json`
/// (lihat `.env.json.example`); tidak ada rahasia di kode.
class AppConfig {
  const AppConfig({
    this.useDummy = true,
    this.demoMode = true,
    this.supabaseUrl = '',
    this.supabasePublishableKey = '',
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    useDummy: bool.fromEnvironment('USE_DUMMY', defaultValue: true),
    demoMode: bool.fromEnvironment('DEMO_MODE', defaultValue: true),
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  /// true = backend in-memory (data contoh). Supabase dipasang di fase integrasi.
  final bool useDummy;

  /// Menampilkan panel dev (maju waktu, jalankan cron) di layar booking.
  final bool demoMode;

  final String supabaseUrl;
  final String supabasePublishableKey;

  bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
