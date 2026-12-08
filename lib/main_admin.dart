import 'package:flutter/material.dart';

import 'admin/admin_app.dart';
import 'core/di/service_locator.dart';

/// Entrypoint dashboard admin (web).
///
///   flutter run -d chrome -t lib/main_admin.dart
///   flutter build web -t lib/main_admin.dart
///
/// URL memakai hash (`/#/verifikasi`) supaya bisa di-hosting statis tanpa
/// aturan rewrite server.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupBackend();
  runApp(const AdminApp());
}
