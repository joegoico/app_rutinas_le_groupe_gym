import 'package:flutter/material.dart';

/// Tokens de color exactos del sistema de diseño **Le Groupe Athletic Minimal**
/// exportado desde Google Stitch (`docs/stitch-ui/.../le_groupe_athletic_minimal/DESIGN.md`).
///
/// Regla estricta: Modo claro plano de alto contraste. Sin modo oscuro,
/// gradientes ni efectos neón.
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Paleta Principal Cerrada (Core Swatches)
  // ---------------------------------------------------------------------------

  /// Fondo base arquitectónico (`Surface Elevation Zero` — `#F8F9FA`).
  static const Color canvas = Color(0xFFF8F9FA);

  /// Superficie pura para tarjetas, paneles e inputs (`Surface Elevation One` — `#FFFFFF`).
  static const Color cardSurface = Color(0xFFFFFFFF);

  /// Borde estructural uniforme de `1px solid` (`Border Stroke` — `#E2E8F0`).
  static const Color border = Color(0xFFE2E8F0);

  /// Primario institucional Azul Marino (`Primary Navy` — `#1B365D`).
  static const Color primaryNavy = Color(0xFF1B365D);

  /// Acción principal Rojo Carmesí mate (`Action Crimson` — `#B8293D`).
  static const Color actionCrimson = Color(0xFFB8293D);

  /// Estado hover / presionado para Rojo Carmesí (`#9E2233` según `DESIGN.md`).
  static const Color actionCrimsonPressed = Color(0xFF9E2233);

  /// Texto secundario, subtítulos, placeholders y metadatos (`Muted Slate` — `#64748B`).
  static const Color textSecondary = Color(0xFF64748B);

  // ---------------------------------------------------------------------------
  // Tokens Estructurales Complementarios de Stitch (Modo Claro)
  // ---------------------------------------------------------------------------

  /// Texto principal de máxima legibilidad sobre superficies claras (`#0B1C30`).
  static const Color textPrimary = Color(0xFF0B1C30);

  /// Azul marino profundo para insignias de alto contraste (`#002046`).
  static const Color deepNavy = Color(0xFF002046);

  /// Relleno plano sutil para bloques y resúmenes de solo lectura (`#EFF4FF`).
  static const Color surfaceLow = Color(0xFFEFF4FF);

  /// Contenedor neutro secundario para encabezados suaves y badges (`#E5EEFF`).
  static const Color surfaceContainer = Color(0xFFE5EEFF);

  /// Contenedor de contraste medio para íconos o estados desmarcados (`#DCE9FF`).
  static const Color surfaceHigh = Color(0xFFDCE9FF);

  /// Relleno hover/press para botones Ghost (`#F1F5F9`).
  static const Color ghostHover = Color(0xFFF1F5F9);

  /// Borde para controles de selección desmarcados (`#CBD5E1`).
  static const Color controlBorder = Color(0xFFCBD5E1);

  /// Indicador plano de serie completada en sala (`emerald-600` — `#059669`).
  static const Color setCompleted = Color(0xFF059669);

  /// Tinte plano carmesí suave para etiquetas de bloque secundario (`#FFDADA`).
  static const Color crimsonSoftBg = Color(0xFFFFDADA);

  /// Texto oscuro sobre etiqueta carmesí suave (`#40000B`).
  static const Color crimsonSoftText = Color(0xFF40000B);

  // ---------------------------------------------------------------------------
  // Estados de Error / Validación
  // ---------------------------------------------------------------------------

  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
}
