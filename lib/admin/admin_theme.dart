import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_colors.dart';

/// Token visual dashboard admin.
///
/// Semua warna diambil dari [AppColors] (koleksi "Rapatin" di Figma), jadi
/// dashboard selalu sewarna dengan aplikasi Android: kanvas netral hangat,
/// panel putih bersudut besar, aksen espresso.
abstract final class AdminColors {
  static const canvas = AppColors.surfaceMuted;
  static const panel = AppColors.card;
  static const subtle = AppColors.bg;
  static const line = AppColors.border;

  /// Warna utama: tombol utama, menu aktif, batang grafik, gelembung admin.
  static const ink = AppColors.primary;
  static const inkHover = AppColors.primaryPressed;
  static const onInk = AppColors.onPrimary;

  /// Aksen sekunder (karamel), sama dengan app.
  static const accent = AppColors.accent;
  static const accentSoft = AppColors.accentSoft;

  static const text = AppColors.text;
  static const muted = AppColors.textMuted;

  /// Latte lembut: menu aktif dan kartu antrian terpilih (sama dengan
  /// indikator bottom nav di aplikasi).
  static const inkSoft = AppColors.primarySoft;

  /// Latte sedikit lebih tegas untuk batang grafik dan track progres, supaya
  /// tetap terlihat di atas panel putih.
  static const barSoft = Color(0xFFE8DCD2);

  static const success = AppColors.success;
  static const successSoft = AppColors.successSoft;
  static const warning = AppColors.warning;
  static const warningSoft = AppColors.warningSoft;
  static const danger = AppColors.danger;
  static const dangerSoft = AppColors.dangerSoft;
  static const neutralSoft = AppColors.neutralSoft;
}

abstract final class AdminRadii {
  static const panel = 22.0;
  static const tile = 16.0;
  static const control = 12.0;

  static final panelAll = BorderRadius.circular(panel);
  static final tileAll = BorderRadius.circular(tile);
  static final controlAll = BorderRadius.circular(control);
  static final pillAll = BorderRadius.circular(999);
}

/// Skala teks padat untuk layar kerja (body 14, tabel 13, label 12).
abstract final class AdminText {
  static TextStyle _p(double size, double height, FontWeight w, [Color? c]) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        height: height / size,
        fontWeight: w,
        color: c ?? AdminColors.text,
      );

  static final pageTitle = _p(24, 32, FontWeight.w700);
  static final panelTitle = _p(16, 24, FontWeight.w600);
  static final statValue = _p(22, 28, FontWeight.w700);
  static final bigMoney = _p(26, 34, FontWeight.w700);
  static final body = _p(14, 22, FontWeight.w400);
  static final bodyStrong = _p(14, 22, FontWeight.w600);
  static final table = _p(13, 20, FontWeight.w400);
  static final tableStrong = _p(13, 20, FontWeight.w600);
  static final caption = _p(12, 18, FontWeight.w400, AdminColors.muted);
  static final label = _p(12, 16, FontWeight.w500);
  static final button = _p(13, 18, FontWeight.w600);

  static final mono = GoogleFonts.jetBrainsMono(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: AdminColors.text,
  );
  static final monoLabel = GoogleFonts.jetBrainsMono(
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.9,
    color: AdminColors.muted,
  );
}

abstract final class AdminTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
        primary: AdminColors.ink,
        onPrimary: AdminColors.onInk,
        primaryContainer: AppColors.primarySoft,
        onPrimaryContainer: AdminColors.text,
        secondary: AdminColors.accent,
        onSecondary: AdminColors.text,
        surface: AdminColors.panel,
        onSurface: AdminColors.text,
        onSurfaceVariant: AdminColors.muted,
        outline: AdminColors.line,
        outlineVariant: AdminColors.line,
        error: AdminColors.danger,
      ),
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: AdminRadii.controlAll,
      borderSide: BorderSide(color: c, width: w),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AdminColors.canvas,
      textTheme: base.textTheme.apply(
        bodyColor: AdminColors.text,
        displayColor: AdminColors.text,
      ),
      dividerTheme: const DividerThemeData(
        color: AdminColors.line,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminColors.subtle,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: AdminText.table.copyWith(color: AdminColors.muted),
        border: border(AdminColors.line),
        enabledBorder: border(AdminColors.line),
        focusedBorder: border(AdminColors.ink, 1.5),
        errorBorder: border(AdminColors.danger),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AdminColors.ink,
        linearTrackColor: AdminColors.barSoft,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AdminColors.ink,
        selectionColor: AppColors.primarySoft,
        selectionHandleColor: AdminColors.ink,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AdminColors.text,
          borderRadius: AdminRadii.controlAll,
        ),
        textStyle: AdminText.label.copyWith(color: Colors.white),
        waitDuration: const Duration(milliseconds: 400),
      ),
      // Sama dengan app: snackbar & tooltip memakai teks gelap, bukan cokelat.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AdminColors.text,
        actionTextColor: AdminColors.accent,
        contentTextStyle: AdminText.body.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: AdminRadii.controlAll),
        width: 420,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AdminColors.panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AdminRadii.panelAll),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: const BorderSide(color: AdminColors.muted, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AdminColors.ink : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AdminColors.ink
              : AdminColors.muted,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.neutral),
        radius: const Radius.circular(8),
        thickness: WidgetStateProperty.all(6),
      ),
    );
  }
}
