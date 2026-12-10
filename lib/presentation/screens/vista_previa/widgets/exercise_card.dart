import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/rutina_entities.dart';
import 'exercise_prescription_row.dart';
import 'last_load_badge.dart';

/// Tarjeta individual de ejercicio en modo de solo lectura (`RF-06` / `RF-07`).
///
/// No contiene inputs, selectores ni checkboxes interactivos.
class ExercisePreviewCard extends StatelessWidget {
  final EjercicioRutina ejercicio;
  final LastLoadStatus loadStatus;
  final UltimaCarga? ultimaCarga;

  const ExercisePreviewCard({
    super.key,
    required this.ejercicio,
    required this.loadStatus,
    this.ultimaCarga,
  });

  /// Construye la tarjeta `#FFFFFF` con nombre, grupo/equipamiento, objetivo y última carga.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final subtitulo = ejercicio.subtituloTecnico;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppSpacing.borderRadiusControl,
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ejercicio.nombre,
                      style: AppTypography.titleMd.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.brandAccent,
                      ),
                    ),
                    if (subtitulo != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        style: AppTypography.bodyMd.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.ghostHover,
                  borderRadius: AppSpacing.borderRadiusControl,
                ),
                child: Icon(
                  Icons.fitness_center_rounded,
                  size: 19,
                  color: colors.brandAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExercisePrescriptionRow(
            objetivo: ejercicio.objetivoPrescrito,
            observaciones: ejercicio.observaciones,
          ),
          const SizedBox(height: 10),
          LastLoadBadge(status: loadStatus, carga: ultimaCarga),
        ],
      ),
    );
  }
}
