import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/workout_entities.dart';

/// Banner superior en `MisRutinasScreen` para reanudar una sesión activa (D3)
/// y/o mostrar entrenamientos pendientes de sincronización en Outbox (`RF-14`).
class ActiveWorkoutBanner extends StatelessWidget {
  /// Sesión activa en curso si existe.
  final WorkoutSession? activeSession;

  /// Cantidad de entrenamientos pendientes en la cola Outbox.
  final int pendingOutboxCount;

  /// Indica si la cola Outbox está sincronizando actualmente.
  final bool isSyncingOutbox;

  /// Callback al tocar `"Continuar"` para abrir `SesionEntrenamientoScreen`.
  final VoidCallback onResumeWorkout;

  /// Callback al tocar `"Sincronizar"` para disparar `flush()` manual.
  final VoidCallback onRetrySync;

  const ActiveWorkoutBanner({
    super.key,
    required this.activeSession,
    required this.pendingOutboxCount,
    required this.isSyncingOutbox,
    required this.onResumeWorkout,
    required this.onRetrySync,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (activeSession == null && pendingOutboxCount == 0) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (activeSession != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              color: AppColors.primaryNavy,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.border,
                  width: AppSpacing.strokeThin,
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.fitness_center_rounded,
                  size: 18,
                  color: AppColors.cardSurface,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Entrenamiento en curso',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.cardSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${activeSession!.nombreDia} · ${activeSession!.nombreRutina}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.cardSurface.withValues(alpha: 0.85),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                FilledButton(
                  onPressed: onResumeWorkout,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.actionCrimson,
                    foregroundColor: AppColors.cardSurface,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                  ),
                  child: const Text('Continuar'),
                ),
              ],
            ),
          ),
        if (pendingOutboxCount > 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: const BoxDecoration(
              color: AppColors.cardSurface,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.border,
                  width: AppSpacing.strokeThin,
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_upload_outlined,
                  size: 16,
                  color: AppColors.primaryNavy,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    pendingOutboxCount == 1
                        ? '1 entrenamiento pendiente de sincronizar'
                        : '$pendingOutboxCount entrenamientos pendientes de sincronizar',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryNavy,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: isSyncingOutbox ? null : onRetrySync,
                  child: Text(isSyncingOutbox ? 'Sincronizando...' : 'Reintentar'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
