import 'dart:typed_data';

import 'toast.dart';

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/photo_picker.dart';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// Avatar bulat: foto profil bila ada, selain itu inisial nama.
class AvatarProfil extends StatelessWidget {
  const AvatarProfil({
    super.key,
    required this.inisial,
    this.foto,
    this.image,
    this.radius = 28,
  });

  final String inisial;
  final Uint8List? foto;

  /// Gambar tersimpan (URL/Storage). Dipakai bila [foto] kosong.
  final ImageProvider? image;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final f = foto;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      foregroundImage: f != null ? MemoryImage(f) : image,
      child: Text(
        inisial,
        style: AppText.h3.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.62,
          height: 1,
        ),
      ),
    );
  }
}

/// Avatar besar dengan tombol kamera untuk mengganti atau menghapus foto.
class AvatarBisaDiubah extends StatelessWidget {
  const AvatarBisaDiubah({
    super.key,
    required this.inisial,
    required this.foto,
    required this.onChanged,
    this.radius = 48,
  });

  final String inisial;
  final Uint8List? foto;

  /// Dipanggil dengan foto baru, atau `null` bila foto dihapus.
  final ValueChanged<Uint8List?> onChanged;
  final double radius;

  Future<void> _ubah(BuildContext context) async {
    final hasil = await pilihFotoProfil(context, adaFoto: foto != null);
    switch (hasil) {
      case FotoDipilih(:final bytes):
        onChanged(bytes);
      case FotoDihapus():
        onChanged(null);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: foto == null ? 'Tambah foto profil' : 'Ganti foto profil',
      child: GestureDetector(
        onTap: () => _ubah(context),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AvatarProfil(inisial: inisial, foto: foto, radius: radius),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.bg, width: 3),
                ),
                child: const Icon(
                  LucideIcons300.camera,
                  size: 16,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hasil [pilihFotoProfil].
sealed class HasilFoto {
  const HasilFoto();
}

class FotoDipilih extends HasilFoto {
  const FotoDipilih(this.bytes);
  final Uint8List bytes;
}

class FotoDihapus extends HasilFoto {
  const FotoDihapus();
}

enum _Aksi { galeri, kamera, hapus }

/// Sheet "Foto profil": galeri, kamera, atau hapus foto. Mengembalikan
/// `null` bila dibatalkan atau foto gagal dibaca (pesan galat sudah tampil).
Future<HasilFoto?> pilihFotoProfil(
  BuildContext context, {
  required bool adaFoto,
}) async {
  final aksi = await showModalBottomSheet<_Aksi>(
    context: context,
    useSafeArea: true,
    builder: (c) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, Gap.x12),
              child: Text('Foto profil', style: AppText.h2),
            ),
            _AksiTile(
              icon: LucideIcons300.image,
              label: 'Pilih dari galeri',
              onTap: () => Navigator.pop(c, _Aksi.galeri),
            ),
            _AksiTile(
              icon: LucideIcons300.camera,
              label: 'Ambil foto',
              onTap: () => Navigator.pop(c, _Aksi.kamera),
            ),
            if (adaFoto)
              _AksiTile(
                icon: LucideIcons300.trash2,
                label: 'Hapus foto',
                danger: true,
                onTap: () => Navigator.pop(c, _Aksi.hapus),
              ),
          ],
        ),
      ),
    ),
  );
  if (aksi == null || !context.mounted) return null;
  if (aksi == _Aksi.hapus) return const FotoDihapus();
  final bytes = await _bacaFoto(
    context,
    aksi == _Aksi.kamera ? ImageSource.camera : ImageSource.gallery,
  );
  return bytes == null ? null : FotoDipilih(bytes);
}

Future<Uint8List?> _bacaFoto(BuildContext context, ImageSource sumber) async {
  void pesan(String teks) {
    if (!context.mounted) return;
    showToast(context, teks);
  }

  try {
    final file = await pickPhoto(
      context,
      sumber,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return null;
    if (await file.length() > 5 * 1024 * 1024) {
      pesan('Pilih foto berukuran maksimal 5 MB.');
      return null;
    }
    final data = await file.readAsBytes();
    // Pastikan berkasnya benar-benar gambar sebelum dipakai.
    final codec = await ui.instantiateImageCodec(data, targetWidth: 64);
    try {
      (await codec.getNextFrame()).image.dispose();
    } finally {
      codec.dispose();
    }
    return data;
  } catch (_) {
    pesan(
      'Foto gagal dibuka. Periksa izin '
      '${sumber == ImageSource.camera ? 'kamera' : 'galeri'} '
      'atau pilih gambar lain.',
    );
    return null;
  }
}

class _AksiTile extends StatelessWidget {
  const _AksiTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.danger : AppColors.text;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: Radii.mdAll),
      leading: Icon(icon, size: 22, color: fg),
      title: Text(label, style: AppText.bodyMedium.tint(fg)),
    );
  }
}
