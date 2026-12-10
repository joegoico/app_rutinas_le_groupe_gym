import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/progress_entities.dart';
import 'personal_record_card.dart';

/// Tarjeta cronológica con el desglose serie por serie de una sesión (`RF-16`).
class SessionHistoryCard extends StatelessWidget {
  /// Datos agrupados de las series realizadas en esa fecha.
  final ExerciseSessionLog sessionLog;

  const SessionHistoryCard({super.key, required this.sessionLog});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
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
              Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: colors.brandAccent,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  PersonalRecordCard.formatDate(sessionLog.fecha),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.brandAccent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (sessionLog.isPrSession)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.ghostHover,
                    borderRadius: AppSpacing.borderRadiusChip,
                  ),
                  child: Text(
                    'PR',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.actionCrimson,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final setEntry in sessionLog.series)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colors.border,
                    width: AppSpacing.strokeThin,
                  ),
                ),
              ),
              child: Text(
                'Serie ${setEntry.numeroSerie}: ${PersonalRecordCard.formatWeight(setEntry.pesoKg)} kg × ${setEntry.repeticiones} reps',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
