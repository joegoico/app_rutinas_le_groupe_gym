import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/progress_entities.dart';

/// Tarjeta desplegable para elegir entre los ejercicios con historial registrado (`RF-16`).
class ExerciseSelectorCard extends StatelessWidget {
  /// Lista de ejercicios con al menos una serie registrada, ordenados por actividad reciente.
  final List<ExerciseProgressSummary> exercises;

  /// Ejercicio actualmente seleccionado.
  final ExerciseProgressSummary selected;

  /// Callback al elegir otro ejercicio.
  final ValueChanged<int> onSelected;

  const ExerciseSelectorCard({
    super.key,
    required this.exercises,
    required this.selected,
    required this.onSelected,
  });

  /// Abre un selector modal plano con la lista de ejercicios registrados.
  Future<void> _openPicker(BuildContext context) async {
    final colors = context.appColors;
    final chosenId = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: colors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusCard),
        ),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final sheetColors = ctx.appColors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Seleccionar ejercicio',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: sheetColors.brandAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: exercises.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: sheetColors.border),
                    itemBuilder: (_, index) {
                      final item = exercises[index];
                      final isSelected = item.idEjercicio == selected.idEjercicio;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        tileColor: isSelected
                            ? sheetColors.ghostHover
                            : sheetColors.cardSurface,
                        title: Text(
                          item.nombreEjercicio,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isSelected
                                ? sheetColors.brandAccent
                                : sheetColors.textPrimary,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_rounded,
                                color: sheetColors.brandAccent,
                                size: 20,
                              )
                            : null,
                        onTap: () => Navigator.of(ctx).pop(item.idEjercicio),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosenId != null && chosenId != selected.idEjercicio) {
      onSelected(chosenId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Material(
      color: colors.cardSurface,
      borderRadius: AppSpacing.borderRadiusCard,
      child: InkWell(
        key: const Key('progreso_exercise_selector'),
        onTap: exercises.length > 1 ? () => _openPicker(context) : null,
        borderRadius: AppSpacing.borderRadiusCard,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.borderRadiusCard,
            border: Border.all(
              color: colors.border,
              width: AppSpacing.strokeThin,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selected.nombreEjercicio,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.brandAccent,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (exercises.length > 1)
                Icon(
                  Icons.expand_more_rounded,
                  color: colors.brandAccent,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
