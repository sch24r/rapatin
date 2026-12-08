import 'package:material_ui/material_ui.dart';

/// Ditampilkan bila backend gagal disiapkan saat start (konfigurasi salah,
/// Supabase tak terjangkau), supaya tidak berakhir sebagai layar putih.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Aplikasi gagal dimulai',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SelectableText('$error'),
                  const SizedBox(height: 12),
                  const Text(
                    'Jalankan dengan --dart-define-from-file=env.demo.json '
                    '(data contoh) atau .env.json (Supabase).',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
