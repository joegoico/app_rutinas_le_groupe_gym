import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/workout_entities.dart';
import 'workout_set_row.dart';

/// Tarjeta interactiva de un ejercicio durante la sesión activa (`RF-09` / `RF-11`).
class WorkoutExerciseCard extends StatelessWidget {
  /// Ejercicio de la sesión activa.
  final WorkoutExercise exercise;

  /// Callback al presionar `"Cambiar"` para sustitución temporal (`RF-11`).
  final VoidCallback onSwapPressed;

  /// Callback al presionar `"Omitir"` directamente desde la tarjeta (`RF-11`).
  final VoidCallback onOmitPressed;

  /// Callback al presionar `"Restaurar"` cuando el ejercicio está omitido.
  final VoidCallback onRestorePressed;

  /// Callback al modificar una serie.
  final void Function(
    int numeroSerie, {
    double? pesoKg,
    int? repeticiones,
    bool? completada,
    bool propagateWeight,
  })
  onSetUpdated;

  /// Callback al eliminar una serie.
  final ValueChanged<int> onRemoveSet;

  /// Callback al agregar una nueva serie al ejercicio.
  final VoidCallback onAddSet;

  const WorkoutExerciseCard({
    super.key,
    required this.exercise,
    required this.onSwapPressed,
    required this.onOmitPressed,
    required this.onRestorePressed,
    required this.onSetUpdated,
    required this.onRemoveSet,
    required this.onAddSet,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    if (exercise.omitido) {
      return Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.canvas,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          border: Border.all(
            color: colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.do_not_disturb_on_outlined,
              size: 18,
              color: colors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                '${exercise.nombre} (omitido en esta sesión)',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ),
            TextButton(
              onPressed: onRestorePressed,
              child: const Text('Restaurar'),
            ),
          ],
        ),
      );
    }

    final subtitleParts = <String>[
      if (exercise.grupoMuscular != null && exercise.grupoMuscular!.isNotEmpty)
        exercise.grupoMuscular!,
      if (exercise.equipamiento != null && exercise.equipamiento!.isNotEmpty)
        exercise.equipamiento!,
      'Objetivo: ${exercise.repeticionesObjetivo} reps',
    ];

    final isDone = exercise.isFullyCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(
          color: isDone ? colors.setCompleted : colors.border,
          width: isDone ? 1.5 : AppSpacing.strokeThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            exercise.nombre,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.brandAccent,
                            ),
                          ),
                        ),
                        if (isDone) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs + 2,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colors.setCompleted.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusChip,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: colors.setCompleted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Completado',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.setCompleted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              OutlinedButton.icon(
                onPressed: onSwapPressed,
                icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                label: const Text('Cambiar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.brandAccent,
                  side: BorderSide(color: colors.border),
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onOmitPressed,
                icon: const Icon(Icons.do_not_disturb_on_outlined, size: 16),
                label: const Text('Omitir'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.actionCrimson,
                  side: BorderSide(color: colors.border),
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                ),
              ),
            ],
          ),
          if (exercise.esSustitucionTemporal) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs + 2,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: colors.actionCrimson.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
              ),
              child: Text(
                'Sustitución temporal',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.actionCrimson,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (exercise.observaciones != null &&
              exercise.observaciones!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Obs: ${exercise.observaciones}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (exercise.ultimoPesoKg != null &&
              exercise.ultimasRepeticiones != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Último registro: ${exercise.ultimoPesoKg} kg × ${exercise.ultimasRepeticiones} reps',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.brandAccent,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          for (final setItem in exercise.series)
            WorkoutSetRow(
              key: ValueKey(
                '${exercise.idDetalle}_${exercise.idEjercicio}_${setItem.numeroSerie}',
              ),
              setItem: setItem,
              canRemove: exercise.series.length > 1,
              onWeightChanged: (kg) =>
                  onSetUpdated(setItem.numeroSerie, pesoKg: kg),
              onWeightSubmitted: (kg) => onSetUpdated(
                setItem.numeroSerie,
                pesoKg: kg,
                propagateWeight: true,
              ),
              onRepsChanged: (reps) =>
                  onSetUpdated(setItem.numeroSerie, repeticiones: reps),
              onToggleCompleted: (done) =>
                  onSetUpdated(setItem.numeroSerie, completada: done),
              onRemove: () => onRemoveSet(setItem.numeroSerie),
            ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            height: AppSpacing.touchHeightButtonSm,
            child: OutlinedButton.icon(
              onPressed: onAddSet,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Agregar serie'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.brandAccent,
                side: BorderSide(color: colors.border),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
