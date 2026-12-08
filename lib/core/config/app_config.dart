import 'package:flutter/foundation.dart' show kReleaseMode;

/// Konfigurasi build. Dipasok lewat `--dart-define-from-file=.env.json`
/// (lihat `.env.json.example`); tidak ada rahasia di kode.
class AppConfig {
  const AppConfig({
    this.useDummy = false,
    this.demoMode = false,
    this.supabaseUrl = '',
    this.supabasePublishableKey = '',
  });

  /// Build rilis: default Supabase (aman). Build debug (`flutter run` polos)
  /// tanpa URL/kunci Supabase dan tanpa `USE_DUMMY` eksplisit: jatuh ke mode
  /// demo supaya developer tidak menatap layar kosong.
  factory AppConfig.fromEnvironment() {
    const dummy = String.fromEnvironment('USE_DUMMY');
    const demo = String.fromEnvironment('DEMO_MODE');
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    final autoDemo =
        !kReleaseMode && dummy.isEmpty && (url.isEmpty || key.isEmpty);
    return AppConfig(
      useDummy: autoDemo || dummy == 'true',
      demoMode: demo.isEmpty ? autoDemo : demo == 'true',
      supabaseUrl: url,
      supabasePublishableKey: key,
    );
  }

  /// true = backend in-memory (data contoh). Default false supaya build rilis
  /// yang lupa konfigurasi tidak diam-diam memakai data palsu; mode demo harus
  /// diminta eksplisit (`--dart-define-from-file=env.demo.json`).
  final bool useDummy;

  /// Default false. Menampilkan panel dev (maju waktu, jalankan cron) di layar booking.
  final bool demoMode;

  final String supabaseUrl;
  final String supabasePublishableKey;

  bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
