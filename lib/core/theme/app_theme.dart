import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_semantic_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Tema visual centralizado para **Le Groupe Gym — App de Alumnos**.
///
/// Implementa fielmente el sistema **Le Groupe Athletic Minimal** de Google Stitch:
/// - Modo claro plano, minimalista y de alto contraste (`Brightness.light` exclusivo).
/// - Sin sombras difusas, gradientes ni efectos neón.
/// - Superficies `#FFFFFF` con borde `1px solid #E2E8F0` sobre lienzo `#F8F9FA`.
/// - Primario Azul Marino `#1B365D` y acción principal Rojo Carmesí `#B8293D`.
abstract final class AppTheme {
  /// Construye el [ThemeData] institucional en modo claro plano (`Brightness.light`).
  ///
  /// Garantiza elevación cero en tarjetas, botones y barras de navegación para
  /// evitar sombras difusas, gradientes o efectos neón prohibidos por diseño.
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primaryNavy,
      onPrimary: AppColors.cardSurface,
      primaryContainer: AppColors.surfaceContainer,
      onPrimaryContainer: AppColors.primaryNavy,
      secondary: AppColors.actionCrimson,
      onSecondary: AppColors.cardSurface,
      secondaryContainer: AppColors.crimsonSoftBg,
      onSecondaryContainer: AppColors.crimsonSoftText,
      tertiary: AppColors.deepNavy,
      onTertiary: AppColors.cardSurface,
      error: AppColors.error,
      onError: AppColors.cardSurface,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: AppColors.cardSurface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.controlBorder,
      shadow: Colors.transparent,
      scrim: Color(0x660B1C30),
      inverseSurface: AppColors.primaryNavy,
      onInverseSurface: AppColors.cardSurface,
      inversePrimary: AppColors.surfaceHigh,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas,
      canvasColor: AppColors.canvas,
      dividerColor: AppColors.border,
      splashFactory: InkRipple.splashFactory,
      textTheme: AppTypography.textTheme,

      // Barra superior plana con divisor inferior de 1px
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cardSurface,
        foregroundColor: AppColors.primaryNavy,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: AppTypography.headlineSm,
        iconTheme: const IconThemeData(color: AppColors.primaryNavy, size: 22),
        shape: const Border(
          bottom: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.cardSurface,
        ),
      ),

      // Tarjetas planas (#FFFFFF, radio 12px, borde 1px #E2E8F0, sin sombra)
      cardTheme: const CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusCard,
          side: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),

      // Acción Primaria: Rojo Carmesí #B8293D (hover/press #9E2233), radio 10px, sin sombra
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          minimumSize: const WidgetStatePropertyAll(
            Size(64, AppSpacing.touchHeightPrimary),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusControl,
            ),
          ),
          foregroundColor: const WidgetStatePropertyAll(AppColors.cardSurface),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.border;
            }
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return AppColors.actionCrimsonPressed;
            }
            return AppColors.actionCrimson;
          }),
          textStyle: WidgetStatePropertyAll(AppTypography.labelLg),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(
            Size(64, AppSpacing.touchHeightPrimary),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusControl,
            ),
          ),
          foregroundColor: const WidgetStatePropertyAll(AppColors.cardSurface),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.border;
            }
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return AppColors.actionCrimsonPressed;
            }
            return AppColors.actionCrimson;
          }),
          textStyle: WidgetStatePropertyAll(AppTypography.labelLg),
        ),
      ),

      // Acción Secundaria / Neutra: Fondo #FFFFFF, texto #1B365D, borde 1px #E2E8F0 -> #1B365D
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: const WidgetStatePropertyAll(AppColors.cardSurface),
          foregroundColor: const WidgetStatePropertyAll(AppColors.primaryNavy),
          overlayColor: const WidgetStatePropertyAll(AppColors.ghostHover),
          minimumSize: const WidgetStatePropertyAll(
            Size(64, AppSpacing.touchHeightSecondary),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusControl,
            ),
          ),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.focused)) {
              return const BorderSide(
                color: AppColors.primaryNavy,
                width: AppSpacing.strokeThin,
              );
            }
            return const BorderSide(
              color: AppColors.border,
              width: AppSpacing.strokeThin,
            );
          }),
          textStyle: WidgetStatePropertyAll(
            AppTypography.labelMd.copyWith(color: AppColors.primaryNavy),
          ),
        ),
      ),

      // Botón Ghost: Transparente, texto #1B365D, hover #F1F5F9
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(AppColors.primaryNavy),
          overlayColor: const WidgetStatePropertyAll(AppColors.ghostHover),
          minimumSize: const WidgetStatePropertyAll(
            Size(48, AppSpacing.touchHeightSecondary),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusControl,
            ),
          ),
          textStyle: WidgetStatePropertyAll(
            AppTypography.labelMd.copyWith(color: AppColors.primaryNavy),
          ),
        ),
      ),

      // Campos de texto e inputs (radio 10px, fondo #FFFFFF, foco 1px #1B365D sin glow)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardSurface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        hintStyle: AppTypography.bodyMd.copyWith(
          color: AppColors.textSecondary,
        ),
        labelStyle: AppTypography.labelMd.copyWith(
          color: AppColors.primaryNavy,
        ),
        errorStyle: AppTypography.labelSm.copyWith(
          color: AppColors.error,
          letterSpacing: 0,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: AppColors.primaryNavy,
            width: AppSpacing.strokeThin,
          ),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: AppColors.error,
            width: AppSpacing.strokeThin,
          ),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: AppColors.error,
            width: AppSpacing.strokeActive,
          ),
        ),
      ),

      // Controles de selección (18px, borde #CBD5E1, activo #B8293D con check blanco)
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: const BorderSide(
          color: AppColors.controlBorder,
          width: AppSpacing.strokeThin,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.cardSurface),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.actionCrimson;
          }
          return AppColors.cardSurface;
        }),
      ),

      // Filter Chips (radio 6px, #FFFFFF con borde #E2E8F0; activo #1B365D texto blanco)
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cardSurface,
        selectedColor: AppColors.primaryNavy,
        disabledColor: AppColors.canvas,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusChip,
          side: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        labelStyle: AppTypography.labelSm.copyWith(
          color: AppColors.primaryNavy,
        ),
        secondaryLabelStyle: AppTypography.labelSm.copyWith(
          color: AppColors.cardSurface,
        ),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
      ),

      // Barra de progreso plana (track #E2E8F0 de 8px, relleno #B8293D)
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.actionCrimson,
        linearTrackColor: AppColors.border,
        linearMinHeight: 8,
      ),

      // Divisores uniformes de 1px
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: AppSpacing.strokeThin,
        space: AppSpacing.strokeThin,
      ),

      // Modales y hojas inferiores planos con borde estructural 1px
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardSurface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTypography.headlineSm,
        contentTextStyle: AppTypography.bodyMd,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusCard,
          side: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cardSurface,
        elevation: 0,
        modalElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusCard),
          ),
          side: BorderSide(
            color: AppColors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),

      // Barra de navegación inferior ("Mis rutinas")
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cardSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppTypography.labelSm.copyWith(
              color: AppColors.actionCrimson,
            );
          }
          return AppTypography.labelSm.copyWith(color: AppColors.textSecondary);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(
              color: AppColors.actionCrimson,
              size: 24,
            );
          }
          return const IconThemeData(color: AppColors.textSecondary, size: 24);
        }),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.primaryNavy,
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: AppColors.cardSurface,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusControl,
        ),
      ),
      extensions: const <ThemeExtension<dynamic>>[AppSemanticColors.light],
    );
  }

  /// Construye el [ThemeData] institucional en modo oscuro plano (`Brightness.dark`)
  /// basado en el export de Google Stitch (`#0F172A`, `#1E293B`, `#334155`, `#C82333`).
  static ThemeData get darkTheme {
    const dark = AppSemanticColors.dark;
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: dark.brandAccent,
      onPrimary: Color(0xFF0F172A),
      primaryContainer: dark.ghostHover,
      onPrimaryContainer: dark.textPrimary,
      secondary: dark.actionCrimson,
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFF4C111A),
      onSecondaryContainer: Color(0xFFFFDADA),
      tertiary: dark.brandAccent,
      onTertiary: Color(0xFF0F172A),
      error: dark.error,
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFF4C111A),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: dark.cardSurface,
      onSurface: dark.textPrimary,
      onSurfaceVariant: dark.textSecondary,
      outline: dark.border,
      outlineVariant: dark.border,
      shadow: Colors.transparent,
      scrim: Color(0x99000000),
      inverseSurface: dark.textPrimary,
      onInverseSurface: dark.canvas,
      inversePrimary: AppColors.primaryNavy,
      surfaceTint: Colors.transparent,
    );

    final darkTextTheme = AppTypography.textTheme.apply(
      bodyColor: dark.textPrimary,
      displayColor: dark.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: dark.canvas,
      canvasColor: dark.canvas,
      dividerColor: dark.border,
      splashFactory: InkRipple.splashFactory,
      textTheme: darkTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: dark.cardSurface,
        foregroundColor: dark.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: AppTypography.headlineSm.copyWith(
          color: dark.textPrimary,
        ),
        iconTheme: IconThemeData(color: dark.textPrimary, size: 22),
        shape: Border(
          bottom: BorderSide(color: dark.border, width: AppSpacing.strokeThin),
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: dark.cardSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: dark.cardSurface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusCard,
          side: BorderSide(color: dark.border, width: AppSpacing.strokeThin),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: dark.actionCrimson,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(64, AppSpacing.touchHeightPrimary),
          textStyle: AppTypography.labelLg.copyWith(color: Colors.white),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.borderRadiusControl,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark.textPrimary,
          textStyle: AppTypography.labelMd.copyWith(color: dark.textPrimary),
          side: BorderSide(color: dark.border, width: AppSpacing.strokeThin),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.borderRadiusControl,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(
            Size(64, AppSpacing.touchHeightSecondary),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusControl,
            ),
          ),
          backgroundColor: WidgetStatePropertyAll(dark.actionCrimson),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          textStyle: WidgetStatePropertyAll(
            AppTypography.labelLg.copyWith(color: Colors.white),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(dark.brandAccent),
          textStyle: WidgetStatePropertyAll(
            AppTypography.labelMd.copyWith(color: dark.brandAccent),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusControl,
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark.cardSurface,
        hintStyle: AppTypography.bodyMd.copyWith(color: dark.textSecondary),
        labelStyle: AppTypography.labelMd.copyWith(color: dark.textSecondary),
        border: OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: dark.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: dark.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          borderSide: BorderSide(
            color: dark.brandAccent,
            width: AppSpacing.strokeActive,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark.ghostHover,
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: dark.textPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusControl,
        ),
      ),
      extensions: const <ThemeExtension<dynamic>>[AppSemanticColors.dark],
    );
  }
}
