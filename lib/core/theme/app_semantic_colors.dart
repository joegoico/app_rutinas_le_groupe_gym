import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Extensión semántica de tema para alternar entre Modo Claro y Modo Oscuro plano
/// respetando los exports de Google Stitch (`#F8F9FA/#FFFFFF` vs `#0F172A/#1E293B`).
@immutable
final class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  /// Fondo base de pantalla (`#F8F9FA` claro / `#0F172A` oscuro).
  final Color canvas;

  /// Superficie plana de tarjetas, barras e inputs (`#FFFFFF` claro / `#1E293B` oscuro).
  final Color cardSurface;

  /// Relleno sutil para banners, chips neutros y hover (`#F1F5F9` claro / `#334155` oscuro).
  final Color ghostHover;

  /// Borde estructural uniforme `1px solid` (`#E2E8F0` claro / `#334155` oscuro).
  final Color border;

  /// Texto principal de máximo contraste (`#0B1C30` claro / `#F8FAFC` oscuro).
  final Color textPrimary;

  /// Texto secundario y metadatos (`#64748B` claro / `#94A3B8` oscuro).
  final Color textSecondary;

  /// Color institucional para títulos, íconos y acentos primarios (`#1B365D` claro / `#A9C7FF` oscuro).
  final Color brandAccent;

  /// Acción principal Rojo Carmesí plano (`#B8293D` claro / `#C82333` oscuro).
  final Color actionCrimson;

  /// Estado completado / éxito (`#059669` claro / `#10B981` oscuro).
  final Color setCompleted;

  /// Estado de error (`#BA1A1A` claro / `#EF4444` oscuro).
  final Color error;

  const AppSemanticColors({
    required this.canvas,
    required this.cardSurface,
    required this.ghostHover,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.brandAccent,
    required this.actionCrimson,
    required this.setCompleted,
    required this.error,
  });

  /// Paleta oficial en Modo Claro plano.
  static const AppSemanticColors light = AppSemanticColors(
    canvas: AppColors.canvas,
    cardSurface: AppColors.cardSurface,
    ghostHover: AppColors.ghostHover,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    brandAccent: AppColors.primaryNavy,
    actionCrimson: AppColors.actionCrimson,
    setCompleted: AppColors.setCompleted,
    error: AppColors.error,
  );

  /// Paleta oficial en Modo Oscuro plano (`mi_progreso_modo_oscuro`).
  static const AppSemanticColors dark = AppSemanticColors(
    canvas: Color(0xFF0F172A),
    cardSurface: Color(0xFF1E293B),
    ghostHover: Color(0xFF334155),
    border: Color(0xFF334155),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    brandAccent: Color(0xFFA9C7FF),
    actionCrimson: Color(0xFFC82333),
    setCompleted: Color(0xFF10B981),
    error: Color(0xFFEF4444),
  );

  @override
  AppSemanticColors copyWith({
    Color? canvas,
    Color? cardSurface,
    Color? ghostHover,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? brandAccent,
    Color? actionCrimson,
    Color? setCompleted,
    Color? error,
  }) {
    return AppSemanticColors(
      canvas: canvas ?? this.canvas,
      cardSurface: cardSurface ?? this.cardSurface,
      ghostHover: ghostHover ?? this.ghostHover,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      brandAccent: brandAccent ?? this.brandAccent,
      actionCrimson: actionCrimson ?? this.actionCrimson,
      setCompleted: setCompleted ?? this.setCompleted,
      error: error ?? this.error,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t) ?? cardSurface,
      ghostHover: Color.lerp(ghostHover, other.ghostHover, t) ?? ghostHover,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      brandAccent: Color.lerp(brandAccent, other.brandAccent, t) ?? brandAccent,
      actionCrimson:
          Color.lerp(actionCrimson, other.actionCrimson, t) ?? actionCrimson,
      setCompleted:
          Color.lerp(setCompleted, other.setCompleted, t) ?? setCompleted,
      error: Color.lerp(error, other.error, t) ?? error,
    );
  }
}

/// Acceso ergonómico a los colores semánticos activos del tema actual.
extension AppSemanticColorsContext on BuildContext {
  /// Retorna [AppSemanticColors] del [Theme] activo (con fallback a claro/oscuro por brillo).
  AppSemanticColors get appColors {
    final theme = Theme.of(this);
    return theme.extension<AppSemanticColors>() ??
        (theme.brightness == Brightness.dark
            ? AppSemanticColors.dark
            : AppSemanticColors.light);
  }

  /// Retorna `true` cuando el tema visual efectivo es oscuro.
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
