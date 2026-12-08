import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Satu-satunya cara menampilkan pesan singkat (snackbar) di semua peran.
/// [error] = pesan galat (latar merah).
void showToast(
  BuildContext context,
  String message, {
  bool error = false,
  Duration duration = const Duration(seconds: 4),
}) {
  showToastOn(
    ScaffoldMessenger.of(context),
    message,
    error: error,
    duration: duration,
  );
}

/// Sama dengan [showToast] untuk messenger yang diambil sebelum `await`.
void showToastOn(
  ScaffoldMessengerState messenger,
  String message, {
  bool error = false,
  Duration duration = const Duration(seconds: 4),
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        backgroundColor: error ? AppColors.danger : null,
      ),
    );
}
