import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Aviso plano de lectura offline cuando los datos provienen de la caché local (`RNF-01`).
class OfflineBanner extends StatelessWidget {
  /// Fecha UTC en la que se guardó por última vez la copia local.
  final DateTime? cachedAt;

  const OfflineBanner({super.key, this.cachedAt});

  /// Formatea `dd/MM HH:mm` en hora local para informar vigencia de los datos.
  String _formatTimestamp(DateTime utc) {
    final local = utc.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month $hour:$minute';
  }

  /// Construye el banner sin sombras sobre `#EFF4FF` con borde `1px solid #E2E8F0`.
  @override
  Widget build(BuildContext context) {
    final detail = cachedAt != null
        ? 'Sin conexión · Copia local del ${_formatTimestamp(cachedAt!)}'
        : 'Sin conexión · Mostrando copia guardada en el dispositivo';

    return Container(
      key: const Key('offline_cache_banner'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppSpacing.borderRadiusControl,
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: AppColors.primaryNavy,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              detail,
              style: AppTypography.labelMd.copyWith(
                color: AppColors.primaryNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
