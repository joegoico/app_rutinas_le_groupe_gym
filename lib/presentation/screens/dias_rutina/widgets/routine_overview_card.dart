import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Tarjeta contextual superior de `DiasRutinaScreen` mostrando estado `"RUTINA ACTIVA"`
/// y la frecuencia semanal real publicada (`N Días / Semana`).
class RoutineOverviewCard extends StatelessWidget {
  final int publishedDaysCount;

  const RoutineOverviewCard({super.key, required this.publishedDaysCount});

  /// Renderiza la tarjeta `#FFFFFF` plana omitiendo métricas no respaldadas por BD (D5).
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final freqLabel = publishedDaysCount == 1
        ? '1 Día / Semana'
        : '$publishedDaysCount Días / Semana';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colors.ghostHover,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.actionCrimson,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'RUTINA ACTIVA',
                    style: AppTypography.labelSm.copyWith(
                      color: colors.brandAccent,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  freqLabel,
                  style: AppTypography.labelMd.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
