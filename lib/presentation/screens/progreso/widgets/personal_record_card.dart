import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/progress_entities.dart';

/// Tarjeta única de Récord Personal (PR) histórico del ejercicio seleccionado (`RF-16`).
class PersonalRecordCard extends StatelessWidget {
  /// Récord personal calculado para el ejercicio.
  final PersonalRecord record;

  const PersonalRecordCard({super.key, required this.record});

  /// Formatea el peso evitando `.0` innecesario.
  static String formatWeight(double kg) {
    if (kg == kg.roundToDouble()) return kg.toInt().toString();
    return kg.toStringAsFixed(1);
  }

  /// Formatea una fecha UTC como `"14 Nov 2026"`.
  static String formatDate(DateTime date) {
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
    return '$day ${months[local.month - 1]} ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Container(
      key: const Key('progreso_pr_card'),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RÉCORD PERSONAL (PR)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${formatWeight(record.pesoKg)} kg × ${record.repeticiones} reps',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.brandAccent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.ghostHover,
                  borderRadius: AppSpacing.borderRadiusControl,
                ),
                child: Icon(
                  Icons.emoji_events_outlined,
                  size: 20,
                  color: colors.brandAccent,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                formatDate(record.fecha),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.brandAccent,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
