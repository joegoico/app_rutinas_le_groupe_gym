import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/progress_entities.dart';

/// Selector segmentado exclusivo de métrica del eje Y + banner explicativo condicional (`RF-16`).
class MetricSegmentedControl extends StatelessWidget {
  /// Métrica actualmente seleccionada.
  final ProgressMetric selectedMetric;

  /// Callback al cambiar de métrica.
  final ValueChanged<ProgressMetric> onMetricChanged;

  const MetricSegmentedControl({
    super.key,
    required this.selectedMetric,
    required this.onMetricChanged,
  });

  /// Retorna el texto explicativo condicional para `Series / Reps` y `1RM Est.`,
  /// o `null` cuando está seleccionado `Peso (kg)`.
  String? get _infoBannerText {
    return switch (selectedMetric) {
      ProgressMetric.weight => null,
      ProgressMetric.repsVolume =>
        'Muestra el total de repeticiones acumuladas en todas las series de este ejercicio durante cada sesión.',
      ProgressMetric.estimated1Rm =>
        'El 1RM estimado calcula el peso máximo que podrías levantar en una sola repetición usando la fórmula de Epley: peso × (1 + reps / 30).',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final bannerText = _infoBannerText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: colors.cardSurface,
            borderRadius: AppSpacing.borderRadiusCard,
            border: Border.all(
              color: colors.border,
              width: AppSpacing.strokeThin,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _MetricSegmentButton(
                  key: const Key('metric_tab_weight'),
                  label: 'Peso (kg)',
                  selected: selectedMetric == ProgressMetric.weight,
                  onTap: () => onMetricChanged(ProgressMetric.weight),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MetricSegmentButton(
                  key: const Key('metric_tab_reps'),
                  label: 'Series / Reps',
                  selected: selectedMetric == ProgressMetric.repsVolume,
                  onTap: () => onMetricChanged(ProgressMetric.repsVolume),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _MetricSegmentButton(
                  key: const Key('metric_tab_1rm'),
                  label: '1RM Est.',
                  selected: selectedMetric == ProgressMetric.estimated1Rm,
                  onTap: () => onMetricChanged(ProgressMetric.estimated1Rm),
                ),
              ),
            ],
          ),
        ),
        if (bannerText != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            key: const Key('metric_info_banner'),
            borderRadius: AppSpacing.borderRadiusControl,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.ghostHover,
                border: Border(
                  top: BorderSide(color: colors.border),
                  right: BorderSide(color: colors.border),
                  bottom: BorderSide(color: colors.border),
                  left: BorderSide(color: colors.brandAccent, width: 4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: colors.brandAccent,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      bannerText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Botón individual del selector segmentado de métricas.
class _MetricSegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MetricSegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = context.isDarkMode;

    return Material(
      color: selected ? colors.brandAccent : colors.cardSurface,
      borderRadius: AppSpacing.borderRadiusControl,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusControl,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 10,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: selected
                  ? (isDark ? colors.canvas : colors.cardSurface)
                  : colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
