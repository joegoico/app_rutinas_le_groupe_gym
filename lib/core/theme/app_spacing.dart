import 'package:flutter/material.dart';

/// Tokens geométricos, espaciados y áreas táctiles extraídos de Stitch
/// (`le_groupe_athletic_minimal/DESIGN.md` y RNF-07 de usabilidad con una mano).
abstract final class AppSpacing {
  // ---------------------------------------------------------------------------
  // Escala de Espaciado (Grilla base de 8pt)
  // ---------------------------------------------------------------------------
  static const double xs = 4.0; // 0.25rem (space-xs)
  static const double sm = 8.0; // 0.5rem  (space-sm)
  static const double md = 16.0; // 1.0rem  (space-md / gutter-mobile / margin-mobile)
  static const double lg = 24.0; // 1.5rem  (space-lg / gutter desktop / card padding)
  static const double xl = 32.0; // 2.0rem  (space-xl / margin desktop)

  // ---------------------------------------------------------------------------
  // Radios de Esquina Estrictos (DESIGN.md -> Shapes)
  // ---------------------------------------------------------------------------
  /// Tarjetas y contenedores (`12px`).
  static const double radiusCard = 12.0;

  /// Botones, campos de texto y selectores (`10px`).
  static const double radiusControl = 10.0;

  /// Chips, etiquetas y badges de estado (`6px`).
  static const double radiusChip = 6.0;

  /// Indicadores circulares y píldoras (`9999px`).
  static const double radiusFull = 9999.0;

  static const BorderRadius borderRadiusCard = BorderRadius.all(
    Radius.circular(radiusCard),
  );
  static const BorderRadius borderRadiusControl = BorderRadius.all(
    Radius.circular(radiusControl),
  );
  static const BorderRadius borderRadiusChip = BorderRadius.all(
    Radius.circular(radiusChip),
  );

  // ---------------------------------------------------------------------------
  // Bordes y Ergonomía Táctil en Sala (RNF-07)
  // ---------------------------------------------------------------------------
  /// Trazo estándar para tarjetas, divisores e inputs (`1px solid #E2E8F0`).
  static const double strokeThin = 1.0;

  /// Trazo reforzado para tarjeta seleccionada/activa (`2px solid #1B365D`).
  static const double strokeActive = 2.0;

  /// Altura táctil ergonómica para CTA principal e ingreso de Email (`54px`).
  static const double touchHeightPrimary = 54.0;

  /// Altura táctil mínima para acciones secundarias en sala (`44px`).
  static const double touchHeightSecondary = 44.0;

  /// Altura táctil compacta para controles de barra y botones de tarjeta (`36px`).
  static const double touchHeightCompact = 36.0;

  /// Altura táctil para botones auxiliares como "Agregar serie" o "Continuar" (`40px`).
  static const double touchHeightButtonSm = 40.0;

  /// Alto estándar del gráfico lineal de progreso (`180px`).
  static const double chartHeight = 180.0;

  /// Ancho máximo para vistas móviles centradas en tablet/web (`640px`).
  static const double maxWorkoutWidth = 640.0;
}
