import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Vista plana de carga centrada para pantallas del catálogo.
class CatalogLoadingView extends StatelessWidget {
  final String label;

  const CatalogLoadingView({
    super.key,
    this.label = 'Cargando planificación...',
  });

  /// Renderiza un indicador circular sobrio en Azul Marino y texto secundario.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              label,
              style: AppTypography.bodyMd.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta plana para estados vacíos (ej. sin rutinas o sin días publicados).
class CatalogEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const CatalogEmptyView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.fitness_center_outlined,
  });

  /// Construye la tarjeta `#FFFFFF` con borde `1px solid #E2E8F0` explicando el estado vacío.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: AppSpacing.borderRadiusControl,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Icon(icon, color: AppColors.primaryNavy, size: 24),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    style: AppTypography.headlineSm,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta plana de fallo con acción táctil para reintentar la consulta.
class CatalogErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const CatalogErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  /// Renderiza el aviso de error y el botón `'Reintentar'`.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.crimsonSoftBg,
                      borderRadius: AppSpacing.borderRadiusControl,
                    ),
                    child: const Icon(
                      Icons.wifi_off_rounded,
                      color: AppColors.actionCrimson,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'No pudimos cargar los datos',
                    style: AppTypography.headlineSm,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    height: AppSpacing.touchHeightSecondary,
                    child: ElevatedButton.icon(
                      key: const Key('catalog_retry_button'),
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Reintentar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
