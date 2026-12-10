import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Insignia plana `"N DÍAS / SEM"` mostrada en el encabezado de cada tarjeta de rutina.
class RoutineDaysChip extends StatelessWidget {
  final int totalDias;

  const RoutineDaysChip({super.key, required this.totalDias});

  /// Construye el chip de radio `6px` con la cantidad real de días publicados.
  @override
  Widget build(BuildContext context) {
    final unit = totalDias == 1 ? 'DÍA' : 'DÍAS';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppSpacing.borderRadiusChip,
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Text(
        '$totalDias $unit / SEM',
        style: AppTypography.labelSm.copyWith(
          color: AppColors.primaryNavy,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
