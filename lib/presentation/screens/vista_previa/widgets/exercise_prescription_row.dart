import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Recuadro técnico de solo lectura con objetivo (`series × repeticiones`)
/// y notas opcionales del profesor (`observaciones`).
class ExercisePrescriptionRow extends StatelessWidget {
  final String objetivo;
  final String? observaciones;

  const ExercisePrescriptionRow({
    super.key,
    required this.objetivo,
    this.observaciones,
  });

  /// Renderiza la prescripción de entrenamiento sin incluir métricas ficticias.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasNotes = observaciones != null && observaciones!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.ghostHover,
        borderRadius: AppSpacing.borderRadiusChip,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OBJETIVO',
                    style: AppTypography.labelSm.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    objetivo,
                    style: AppTypography.tabular(
                      AppTypography.labelMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (hasNotes) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'NOTAS DEL PROFESOR',
              style: AppTypography.labelSm.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              observaciones!.trim(),
              style: AppTypography.bodyMd.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
