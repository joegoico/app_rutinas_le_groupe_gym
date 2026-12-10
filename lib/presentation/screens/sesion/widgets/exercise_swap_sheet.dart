import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/workout_entities.dart';
import '../../../providers/workout_provider.dart';

/// Modal inferior para sustitución temporal de un ejercicio con filtro por grupo muscular (`RF-11`).
class ExerciseSwapSheet extends ConsumerStatefulWidget {
  /// Nombre del ejercicio actual que se desea reemplazar.
  final String currentExerciseName;

  const ExerciseSwapSheet({super.key, required this.currentExerciseName});

  /// Abre el modal inferior y retorna el [CatalogExercise] elegido o `null` si el usuario cancela.
  static Future<CatalogExercise?> show(
    BuildContext context, {
    required String currentExerciseName,
  }) {
    final colors = context.appColors;
    return showModalBottomSheet<CatalogExercise>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusCard),
        ),
      ),
      builder: (_) =>
          ExerciseSwapSheet(currentExerciseName: currentExerciseName),
    );
  }

  @override
  ConsumerState<ExerciseSwapSheet> createState() => _ExerciseSwapSheetState();
}

class _ExerciseSwapSheetState extends ConsumerState<ExerciseSwapSheet> {
  String _query = '';
  String? _selectedMuscleGroup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final catalogAsync = ref.watch(exerciseCatalogProvider);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cambiar ejercicio (solo hoy)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.brandAccent,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: colors.textSecondary),
                  ),
                ],
              ),
              Text(
                'Actual: ${widget.currentExerciseName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar ejercicio por nombre...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: catalogAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: Text(
                      'No se pudo cargar el catálogo de ejercicios.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  data: (items) {
                    final groups = items
                        .map((e) => e.grupoMuscular?.trim() ?? '')
                        .where((g) => g.isNotEmpty)
                        .toSet()
                        .toList()
                      ..sort();

                    final filtered = items.where((e) {
                      final matchesGroup =
                          _selectedMuscleGroup == null ||
                          (e.grupoMuscular?.trim() == _selectedMuscleGroup);
                      final matchesQuery =
                          _query.isEmpty ||
                          e.nombre.toLowerCase().contains(_query) ||
                          (e.grupoMuscular?.toLowerCase().contains(_query) ??
                              false);
                      return matchesGroup && matchesQuery;
                    }).toList(growable: false);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (groups.isNotEmpty) ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _MuscleGroupChip(
                                  label: 'Todos',
                                  selected: _selectedMuscleGroup == null,
                                  onTap: () => setState(
                                    () => _selectedMuscleGroup = null,
                                  ),
                                ),
                                for (final group in groups) ...[
                                  const SizedBox(width: AppSpacing.xs),
                                  _MuscleGroupChip(
                                    label: group,
                                    selected: _selectedMuscleGroup == group,
                                    onTap: () => setState(
                                      () => _selectedMuscleGroup = group,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        Expanded(
                          child: filtered.isEmpty
                              ? Center(
                                  child: Text(
                                    'Sin ejercicios coincidentes.',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) => Divider(
                                    height: 1,
                                    color: colors.border,
                                  ),
                                  itemBuilder: (context, index) {
                                    final item = filtered[index];
                                    final sub = [
                                      if (item.grupoMuscular != null)
                                        item.grupoMuscular!,
                                      if (item.equipamiento != null)
                                        item.equipamiento!,
                                    ].join(' · ');

                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        item.nombre,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: colors.textPrimary,
                                            ),
                                      ),
                                      subtitle: sub.isNotEmpty
                                          ? Text(
                                              sub,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: colors.textSecondary,
                                                  ),
                                            )
                                          : null,
                                      trailing: Icon(
                                        Icons.chevron_right_rounded,
                                        color: colors.textSecondary,
                                      ),
                                      onTap: () =>
                                          Navigator.of(context).pop(item),
                                    );
                                  },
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
      ),
    );
  }
}

/// Chip plano de filtro por grupo muscular alineado a la paleta Stitch.
class _MuscleGroupChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MuscleGroupChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = context.isDarkMode;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.brandAccent : colors.cardSurface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
          border: Border.all(
            color: selected ? colors.brandAccent : colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected
                ? (isDark ? colors.canvas : colors.cardSurface)
                : colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
