import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/workout_entities.dart';
import '../../providers/workout_provider.dart';
import '../../widgets/action_confirmation_dialog.dart';
import '../../widgets/brand_top_bar.dart';
import 'widgets/exercise_swap_sheet.dart';
import 'widgets/rest_timer_bar.dart';
import 'widgets/workout_exercise_card.dart';
import 'widgets/workout_session_header.dart';

/// Pantalla de sesión de entrenamiento activa *Offline-First* (`RF-08`..`RF-14`).
class SesionEntrenamientoScreen extends ConsumerWidget {
  const SesionEntrenamientoScreen({super.key});

  /// Ejecuta la confirmación centralizada y cancelación de la sesión actual (`RF-08`).
  Future<void> _handleCancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await ActionConfirmationDialog.show(
      context,
      config: ActionConfirmationConfig.cancelWorkout(),
    );
    if (!confirmed || !context.mounted) return;

    await ref.read(activeWorkoutProvider.notifier).cancelWorkout();
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  /// Valida bloques incompletos (`RF-13`), solicita confirmación y finaliza en Outbox (`RF-14`).
  Future<void> _handleFinish(
    BuildContext context,
    WidgetRef ref,
    WorkoutSession session,
  ) async {
    final pending = session.incompleteBlockSummaries;
    final confirmed = await ActionConfirmationDialog.show(
      context,
      config: ActionConfirmationConfig.finishWorkout(incompleteItems: pending),
    );
    if (!confirmed || !context.mounted) return;

    await ref.read(activeWorkoutProvider.notifier).finishWorkout();
    if (!context.mounted) return;

    final pendingSync = ref.read(outboxSyncProvider).pendingCount;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            pendingSync == 0
                ? 'Entrenamiento guardado y sincronizado.'
                : 'Entrenamiento guardado localmente. Se sincronizará al recuperar señal.',
          ),
        ),
      );
    Navigator.of(context).pop();
  }

  /// Abre el modal de sustitución temporal (`RF-11`) y confirma vía `ActionConfirmationDialog`.
  Future<void> _handleSwapExercise(
    BuildContext context,
    WidgetRef ref, {
    required int idBloque,
    required WorkoutExercise exercise,
  }) async {
    final replacement = await ExerciseSwapSheet.show(
      context,
      currentExerciseName: exercise.nombre,
    );
    if (replacement == null || !context.mounted) return;

    final confirmed = await ActionConfirmationDialog.show(
      context,
      config: ActionConfirmationConfig.swapExercise(
        currentExercise: exercise.nombre,
        newExercise: replacement.nombre,
      ),
    );
    if (!confirmed) return;

    await ref
        .read(activeWorkoutProvider.notifier)
        .swapExercise(
          idBloque: idBloque,
          idDetalle: exercise.idDetalle,
          replacement: replacement,
        );
  }

  /// Confirma y omite temporalmente un ejercicio directamente desde su tarjeta (`RF-11`).
  Future<void> _handleOmitExercise(
    BuildContext context,
    WidgetRef ref, {
    required int idBloque,
    required WorkoutExercise exercise,
  }) async {
    final confirmed = await ActionConfirmationDialog.show(
      context,
      config: ActionConfirmationConfig.omitExercise(
        exerciseName: exercise.nombre,
      ),
    );
    if (!confirmed) return;

    await ref
        .read(activeWorkoutProvider.notifier)
        .omitExercise(idBloque: idBloque, idDetalle: exercise.idDetalle);
  }

  /// Confirma vía `ActionConfirmationDialog` y elimina la serie [numeroSerie].
  Future<void> _handleRemoveSet(
    BuildContext context,
    WidgetRef ref, {
    required int idBloque,
    required WorkoutExercise exercise,
    required int numeroSerie,
  }) async {
    final confirmed = await ActionConfirmationDialog.show(
      context,
      config: ActionConfirmationConfig.removeSet(
        setNumber: numeroSerie,
        exerciseName: exercise.nombre,
      ),
    );
    if (!confirmed) return;

    await ref
        .read(activeWorkoutProvider.notifier)
        .removeSet(
          idBloque: idBloque,
          idDetalle: exercise.idDetalle,
          numeroSerie: numeroSerie,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeWorkoutProvider);
    final restTimer = ref.watch(restTimerProvider);
    final theme = Theme.of(context);
    final colors = context.appColors;

    if (session == null) {
      return Scaffold(
        backgroundColor: colors.canvas,
        appBar: const BrandTopBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'No hay una sesión de entrenamiento activa.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.brandAccent,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Volver a Mis rutinas'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Finalizá o cancelá el entrenamiento para salir.',
              ),
            ),
          );
      },
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: const BrandTopBar(),
        body: Column(
          children: [
            WorkoutSessionHeader(
              session: session,
              onTogglePause: () =>
                  ref.read(activeWorkoutProvider.notifier).togglePause(),
              onCancel: () => _handleCancel(context, ref),
              onFinish: () => _handleFinish(context, ref, session),
            ),
            RestTimerBar(
              timerState: restTimer,
              onSelectPreset: (secs) =>
                  ref.read(restTimerProvider.notifier).selectPreset(secs),
              onStart: () => ref.read(restTimerProvider.notifier).start(),
              onStop: () => ref.read(restTimerProvider.notifier).stop(),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: session.bloques.length,
                itemBuilder: (context, blockIndex) {
                  final block = session.bloques[blockIndex];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.xs,
                          bottom: AppSpacing.sm,
                        ),
                        child: Text(
                          block.nombre.toUpperCase(),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      for (final exercise in block.ejercicios)
                        WorkoutExerciseCard(
                          exercise: exercise,
                          onSwapPressed: () => _handleSwapExercise(
                            context,
                            ref,
                            idBloque: block.idBloque,
                            exercise: exercise,
                          ),
                          onOmitPressed: () => _handleOmitExercise(
                            context,
                            ref,
                            idBloque: block.idBloque,
                            exercise: exercise,
                          ),
                          onRestorePressed: () => ref
                              .read(activeWorkoutProvider.notifier)
                              .restoreExercise(
                                idBloque: block.idBloque,
                                idDetalle: exercise.idDetalle,
                              ),
                          onSetUpdated: (
                            numeroSerie, {
                            pesoKg,
                            repeticiones,
                            completada,
                            propagateWeight = false,
                          }) {
                            ref
                                .read(activeWorkoutProvider.notifier)
                                .updateSet(
                                  idBloque: block.idBloque,
                                  idDetalle: exercise.idDetalle,
                                  numeroSerie: numeroSerie,
                                  pesoKg: pesoKg,
                                  repeticiones: repeticiones,
                                  completada: completada,
                                  propagateWeight: propagateWeight,
                                );
                            if (completada == true) {
                              ref.read(restTimerProvider.notifier).start();
                            }
                          },
                          onRemoveSet: (numeroSerie) => _handleRemoveSet(
                            context,
                            ref,
                            idBloque: block.idBloque,
                            exercise: exercise,
                            numeroSerie: numeroSerie,
                          ),
                          onAddSet: () => ref
                              .read(activeWorkoutProvider.notifier)
                              .addSet(
                                idBloque: block.idBloque,
                                idDetalle: exercise.idDetalle,
                              ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
