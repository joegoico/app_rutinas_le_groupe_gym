import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Barra superior diferenciada de cada bloque de entrenamiento (`RF-06`).
///
/// Alterna entre cabecera Azul Marino profunda (bloques pares) y cabecera clara
/// con insignia carmesí (bloques impares) siguiendo `screen_vista_previa_claro/code.html`.
class BlockHeaderBar extends StatelessWidget {
  final String blockName;
  final int exerciseCount;
  final bool useCrimsonAccentVariant;

  const BlockHeaderBar({
    super.key,
    required this.blockName,
    required this.exerciseCount,
    required this.useCrimsonAccentVariant,
  });

  /// Construye la cabecera plana con nombre del bloque y contador de ejercicios.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = context.isDarkMode;
    final countText = exerciseCount == 1
        ? '1 EJERCICIO'
        : '$exerciseCount EJERCICIOS';

    if (!useCrimsonAccentVariant) {
      return Container(
        color: isDark ? colors.ghostHover : AppColors.primaryNavy,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.fitness_center_rounded,
                    size: 18,
                    color: isDark ? colors.brandAccent : AppColors.surfaceHigh,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      blockName,
                      style: AppTypography.titleMd.copyWith(
                        color: isDark ? colors.textPrimary : Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isDark ? colors.canvas : AppColors.deepNavy,
                borderRadius: AppSpacing.borderRadiusChip,
              ),
              child: Text(
                countText,
                style: AppTypography.labelSm.copyWith(
                  color: isDark ? colors.brandAccent : Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      color: isDark ? colors.ghostHover : AppColors.surfaceContainer,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.layers_rounded,
                  size: 18,
                  color: colors.actionCrimson,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    blockName,
                    style: AppTypography.titleMd.copyWith(
                      color: isDark ? colors.textPrimary : AppColors.primaryNavy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isDark
                  ? colors.actionCrimson.withValues(alpha: 0.2)
                  : AppColors.crimsonSoftBg,
              borderRadius: AppSpacing.borderRadiusChip,
            ),
            child: Text(
              countText,
              style: AppTypography.labelSm.copyWith(
                color: isDark ? Colors.white : AppColors.crimsonSoftText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
