import 'package:flutter/material.dart';

import 'admin/admin_app.dart';

/// Entrypoint dashboard admin (web).
///
///   flutter run -d chrome -t lib/main_admin.dart
///   flutter build web -t lib/main_admin.dart
///
/// URL memakai hash (`/#/verifikasi`) supaya bisa di-hosting statis tanpa
/// aturan rewrite server.
void main() => runApp(const AdminApp());
