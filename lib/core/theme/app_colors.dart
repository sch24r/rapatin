import 'package:material_ui/material_ui.dart';

/// Token warna Rapatin: espresso modern di atas netral hangat.
///
/// Cokelat dibuat lebih dalam dan kurang jenuh (bukan cokelat-oranye), aksen
/// karamel menggantikan kuning mustard, dan latar off-white tidak lagi
/// kekuningan. Kontras teks utama dan teks redup di atas putih/latar ≥ 4,5:1.
abstract final class AppColors {
  static const primary = Color(0xFF5B3A29);
  static const primaryPressed = Color(0xFF472D20);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primarySoft = Color(0xFFF2E9E3);

  static const bg = Color(0xFFF9F7F5);
  static const card = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF3EFEB);
  static const border = Color(0xFFECE7E2);
  static const paper = Color(0xFFF6F1EA);
  static const paperLine = Color(0xFFE6DDD2);

  static const text = Color(0xFF1F1611);
  static const textMuted = Color(0xFF75685F);

  static const accent = Color(0xFFD4A373);
  static const accentSoft = Color(0xFFF8EEE3);

  static const success = Color(0xFF2B7350);
  static const successSoft = Color(0xFFE4F2EA);
  static const warning = Color(0xFF94570A);
  static const warningSoft = Color(0xFFFBF0DF);
  static const danger = Color(0xFFB03A27);
  static const dangerSoft = Color(0xFFFCE8E4);
  static const neutral = Color(0xFFB5ABA3);
  static const neutralSoft = Color(0xFFEFEBE7);

  /// Bayangan lembut untuk permukaan yang mengambang (nav, bar aksi, tombol).
  static const shadow = Color(0x141F1611);
}

/// Spasi dan radius (space/4–32, radius sm/md/lg/pill).
abstract final class Gap {
  static const x4 = 4.0;
  static const x8 = 8.0;
  static const x12 = 12.0;
  static const x16 = 16.0;
  static const x20 = 20.0;
  static const x24 = 24.0;
  static const x32 = 32.0;
}

abstract final class Radii {
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const pill = 999.0;

  static final smAll = BorderRadius.circular(sm);
  static final mdAll = BorderRadius.circular(md);
  static final lgAll = BorderRadius.circular(lg);
  static final pillAll = BorderRadius.circular(pill);
}
