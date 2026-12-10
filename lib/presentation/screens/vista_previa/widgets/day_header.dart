import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/rutina_entities.dart';

/// Encabezado contextual de `VistaDiaScreen` en modo de solo lectura (`RF-07`).
class DayPreviewHeader extends StatelessWidget {
  final DiaRutina dia;
  final String routineName;

  const DayPreviewHeader({
    super.key,
    required this.dia,
    required this.routineName,
  });

  /// Renderiza las insignias de modo lectura, cantidad de ejercicios y título del día.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final total = dia.totalEjercicios;
    final ejLabel = total == 1 ? '1 Ejercicio' : '$total Ejercicios';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colors.ghostHover,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
              child: Text(
                'VISTA PREVIA',
                style: AppTypography.labelSm.copyWith(
                  color: colors.brandAccent,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colors.cardSurface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                border: Border.all(
                  color: colors.border,
                  width: AppSpacing.strokeThin,
                ),
              ),
              child: Text(
                ejLabel,
                style: AppTypography.labelSm.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          dia.nombreDia,
          style: AppTypography.headlineLgMobile.copyWith(
            color: colors.brandAccent,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          routineName,
          style: AppTypography.bodyMd.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
