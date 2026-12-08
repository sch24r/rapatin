import 'package:material_ui/material_ui.dart';

import 'admin/admin_app.dart';
import 'core/di/service_locator.dart';
import 'core/startup_error.dart';

/// Entrypoint dashboard admin (web).
///
///   flutter run -d chrome -t lib/main_admin.dart
///   flutter build web -t lib/main_admin.dart
///
/// URL memakai hash (`/#/verifikasi`) supaya bisa di-hosting statis tanpa
/// aturan rewrite server.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await setupBackend();
  } catch (e) {
    runApp(StartupErrorApp(error: e));
    return;
  }
  runApp(const AdminApp());
}
