import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Recuadro numérico de `40x40px` con el índice correlativo (`orden + 1`) del día.
class DayNumberBadge extends StatelessWidget {
  final int number;

  const DayNumberBadge({super.key, required this.number});

  /// Construye el identificador numérico plano sobre superficie `#EFF4FF`.
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppSpacing.borderRadiusControl,
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Text(
        '$number',
        style: AppTypography.tabular(
          AppTypography.headlineSm.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primaryNavy,
          ),
        ),
      ),
    );
  }
}
