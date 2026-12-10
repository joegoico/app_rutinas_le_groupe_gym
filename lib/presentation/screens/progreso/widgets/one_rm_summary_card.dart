import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/progress_entities.dart';
import 'personal_record_card.dart';

/// Tarjeta KPI de **1RM Estimado** (Opción 2): valor principal, mejora respecto al
/// primer registro, barra horizontal plana y métricas reales de respaldo (`RF-16`).
class OneRmSummaryCard extends StatelessWidget {
  final ExerciseProgressSummary summary;

  const OneRmSummaryCard({super.key, required this.summary});

  /// Formatea el valor de 1RM en kg redondeado si es entero o con 1 decimal.
  static String _formatKg(double value) {
    if (value == value.roundToDouble()) return '${value.round()} kg';
    return '${value.toStringAsFixed(1)} kg';
  }

  /// Formatea una fecha corta como `"10 Mar"`.
  static String _shortDate(DateTime date) {
    const months = <String>[
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    return '$day ${months[local.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    final bestEntry = summary.best1RmEntry;
    final current1Rm = bestEntry?.estimated1Rm ?? 0.0;
    final initial1Rm = summary.initial1Rm;
    final initialDate = summary.initial1RmDate;
    final diffKg = current1Rm - initial1Rm;
    final hasImprovement =
        summary.sessions.length > 1 && initial1Rm > 0 && diffKg > 0.05;
    final pct = initial1Rm > 0 ? (diffKg / initial1Rm) * 100 : 0.0;
    final progressRatio = current1Rm > 0
        ? (initial1Rm / current1Rm).clamp(0.1, 1.0)
        : 0.0;

    return Container(
      key: const Key('progreso_1rm_summary_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppSpacing.borderRadiusCard,
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '1RM ESTIMADO (EPLEY)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (hasImprovement && initialDate != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.setCompleted.withValues(alpha: 0.14),
                    borderRadius: AppSpacing.borderRadiusChip,
                  ),
                  child: Text(
                    '+${_formatKg(diffKg)} (+${pct.toStringAsFixed(1)}%) desde ${_shortDate(initialDate)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.setCompleted,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            current1Rm > 0 ? _formatKg(current1Rm) : '—',
            style: theme.textTheme.displaySmall?.copyWith(
              color: colors.actionCrimson,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (current1Rm > 0 && initial1Rm > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Inicial: ${_formatKg(initial1Rm)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Actual: ${_formatKg(current1Rm)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.brandAccent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: AppSpacing.borderRadiusChip,
              child: Container(
                height: 10,
                color: colors.ghostHover,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progressRatio,
                  child: Container(
                    color: colors.brandAccent,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: colors.border),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'MEJOR SERIE BASE',
                  value: bestEntry != null
                      ? '${PersonalRecordCard.formatWeight(bestEntry.pesoKg)} kg × ${bestEntry.repeticiones} reps'
                      : '—',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _MiniStat(
                  label: 'SESIONES REGISTRADAS',
                  value: '${summary.sessions.length}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bloque compacto de métrica secundaria dentro de [OneRmSummaryCard].
class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.brandAccent,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
