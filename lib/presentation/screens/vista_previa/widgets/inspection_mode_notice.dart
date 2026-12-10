import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Aviso estático inferior `"Modo de Inspección"` exportado de Stitch (`RF-07`).
class InspectionModeNotice extends StatelessWidget {
  const InspectionModeNotice({super.key});

  /// Renderiza la tarjeta informativa confirmando que la vista no altera registros.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = context.isDarkMode;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.brandAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.verified_outlined,
                color: isDark ? colors.canvas : colors.cardSurface,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Modo de Inspección',
                    style: AppTypography.labelMd.copyWith(
                      color: colors.brandAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Esta vista es solo de consulta. Tus pesos sugeridos se precargarán automáticamente cuando inicies la sesión de entrenamiento.',
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
