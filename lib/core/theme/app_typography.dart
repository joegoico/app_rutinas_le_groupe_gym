import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Escala tipográfica exacta de **Le Groupe Athletic Minimal**
/// (`Plus Jakarta Sans` — `docs/stitch-ui/.../le_groupe_athletic_minimal/DESIGN.md`).
abstract final class AppTypography {
  /// Construye un [TextStyle] con `Plus Jakarta Sans`, evitando errores de carga
  /// remota cuando `GoogleFonts.config.allowRuntimeFetching` está deshabilitado
  /// (por ejemplo en suites de `flutter test` o entornos aislados sin caché).
  static TextStyle _plusJakarta({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    required double letterSpacing,
    required Color color,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// Display (48px, w800, line-height 56px, tracking -0.03em).
  static TextStyle get display => _plusJakarta(
    fontSize: 48,
    fontWeight: FontWeight.w800,
    height: 56 / 48,
    letterSpacing: -1.44,
    color: AppColors.primaryNavy,
  );

  /// Display Mobile (36px, w800, line-height 44px, tracking -0.02em).
  static TextStyle get displayMobile => _plusJakarta(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    height: 44 / 36,
    letterSpacing: -0.72,
    color: AppColors.primaryNavy,
  );

  /// Headline LG (32px, w700, line-height 40px, tracking -0.02em).
  static TextStyle get headlineLg => _plusJakarta(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 40 / 32,
    letterSpacing: -0.64,
    color: AppColors.primaryNavy,
  );

  /// Headline LG Mobile (26px, w700, line-height 34px, tracking -0.01em).
  static TextStyle get headlineLgMobile => _plusJakarta(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 34 / 26,
    letterSpacing: -0.26,
    color: AppColors.primaryNavy,
  );

  /// Headline MD (24px, w700, line-height 32px, tracking -0.01em).
  static TextStyle get headlineMd => _plusJakarta(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 32 / 24,
    letterSpacing: -0.24,
    color: AppColors.primaryNavy,
  );

  /// Headline SM (20px, w600, line-height 28px, tracking 0em).
  static TextStyle get headlineSm => _plusJakarta(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 28 / 20,
    letterSpacing: 0,
    color: AppColors.primaryNavy,
  );

  /// Title MD (16px, w600, line-height 24px, tracking 0em).
  static TextStyle get titleMd => _plusJakarta(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 24 / 16,
    letterSpacing: 0,
    color: AppColors.primaryNavy,
  );

  /// Body LG (16px, w400, line-height 26px, tracking 0em).
  static TextStyle get bodyLg => _plusJakarta(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 26 / 16,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Body MD (14px, w400, line-height 22px, tracking 0em).
  static TextStyle get bodyMd => _plusJakarta(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 22 / 14,
    letterSpacing: 0,
    color: AppColors.textPrimary,
  );

  /// Label LG para botones táctiles primarios (14px, w700, line-height 20px).
  static TextStyle get labelLg => _plusJakarta(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 20 / 14,
    letterSpacing: 0.4,
    color: AppColors.cardSurface,
  );

  /// Label MD (13px, w600, line-height 18px, tracking 0.02em).
  static TextStyle get labelMd => _plusJakarta(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
    letterSpacing: 0.26,
    color: AppColors.textSecondary,
  );

  /// Label SM (11px, w700, line-height 16px, tracking 0.05em).
  static TextStyle get labelSm => _plusJakarta(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 16 / 11,
    letterSpacing: 0.55,
    color: AppColors.textSecondary,
  );

  /// Aplica cifras tabulares (`tnum`) sobre [base] para cargas (kg),
  /// repeticiones y cronómetros en sala sin desplazamientos horizontales.
  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Mapeo completo de la escala Stitch hacia `TextTheme` de Material 3.
  static TextTheme get textTheme => TextTheme(
    displayLarge: display,
    displayMedium: displayMobile,
    displaySmall: headlineLg,
    headlineLarge: headlineLgMobile,
    headlineMedium: headlineMd,
    headlineSmall: headlineSm,
    titleLarge: headlineSm,
    titleMedium: titleMd,
    titleSmall: labelMd.copyWith(color: AppColors.primaryNavy),
    bodyLarge: bodyLg,
    bodyMedium: bodyMd,
    bodySmall: bodyMd.copyWith(fontSize: 12, color: AppColors.textSecondary),
    labelLarge: labelLg,
    labelMedium: labelMd,
    labelSmall: labelSm,
  );
}
