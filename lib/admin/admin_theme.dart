import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_colors.dart';

/// Token visual dashboard admin.
///
/// Arah visual: monokrom minimalis (kanvas abu hangat, panel putih bersudut
/// besar, aksen tinta espresso) supaya tetap satu keluarga dengan app Android.
abstract final class AdminColors {
  static const canvas = Color(0xFFF0ECE7);
  static const panel = Color(0xFFFFFFFF);
  static const subtle = Color(0xFFF7F4F0);
  static const line = Color(0xFFE9E3DC);

  /// Tinta utama: tombol utama, menu aktif, batang grafik.
  static const ink = AppColors.text;
  static const inkHover = Color(0xFF45332A);
  static const onInk = Color(0xFFFFFFFF);

  static const text = AppColors.text;
  static const muted = AppColors.textMuted;
  static const barSoft = Color(0xFFDCD3C9);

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
      GoogleFonts.poppins(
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
      fontFamily: GoogleFonts.poppins().fontFamily,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
        primary: AdminColors.ink,
        onPrimary: AdminColors.onInk,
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
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AdminColors.ink,
          borderRadius: AdminRadii.controlAll,
        ),
        textStyle: AdminText.label.copyWith(color: AdminColors.onInk),
        waitDuration: const Duration(milliseconds: 400),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AdminColors.ink,
        contentTextStyle: AdminText.body.copyWith(color: AdminColors.onInk),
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
        thumbColor: WidgetStateProperty.all(AdminColors.barSoft),
        radius: const Radius.circular(8),
        thickness: WidgetStateProperty.all(6),
      ),
    );
  }
}
