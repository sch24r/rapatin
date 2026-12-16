import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../core/photo_store.dart';
import '../core/theme/app_colors.dart';

/// Foto bukti (laporan, tanggapan): miniatur yang bisa diketuk untuk
/// diperbesar. Gambar privat diunduh dengan sesi pengguna (RLS Storage).
class GaleriBukti extends StatelessWidget {
  const GaleriBukti({super.key, required this.paths});
  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    if (paths.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: Gap.x8,
      runSpacing: Gap.x8,
      children: [
        for (var i = 0; i < paths.length; i++)
          InkWell(
            key: ValueKey('bukti-${paths[i]}'),
            borderRadius: Radii.smAll,
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(
                child: InteractiveViewer(
                  child: Image(
                    image: photoProvider(paths[i]),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const _Gagal(),
                  ),
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: Radii.smAll,
              child: Image(
                image: photoProvider(paths[i]),
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const SizedBox(width: 72, height: 72, child: _Gagal()),
              ),
            ),
          ),
      ],
    );
  }
}

class _Gagal extends StatelessWidget {
  const _Gagal();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.neutralSoft,
    child: Center(
      child: Icon(LucideIcons300.imageOff, color: AppColors.textMuted),
    ),
  );
}
