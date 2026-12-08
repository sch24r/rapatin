import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// Dialog konfirmasi tunggal untuk aplikasi penyewa dan mitra. Tombol batal
/// selalu "Batal"; aksi yang merusak/tak bisa dibatalkan berwarna merah.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(title, style: AppText.h2),
      content: Text(message, style: AppText.body.muted),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: destructive
              ? TextButton.styleFrom(foregroundColor: AppColors.danger)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}
