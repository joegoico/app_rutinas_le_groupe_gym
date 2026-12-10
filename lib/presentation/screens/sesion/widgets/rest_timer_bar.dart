import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../providers/workout_provider.dart';

/// Barra plana del temporizador de descanso entre series (`RF-10`, D2: 90s default).
class RestTimerBar extends StatelessWidget {
  /// Estado actual del cronómetro de descanso.
  final RestTimerState timerState;

  /// Callback al elegir uno de los presets (`60s / 90s / 120s`).
  final ValueChanged<int> onSelectPreset;

  /// Callback al iniciar manualmente con el preset actual.
  final VoidCallback onStart;

  /// Callback al detener manualmente la cuenta regresiva.
  final VoidCallback onStop;

  const RestTimerBar({
    super.key,
    required this.timerState,
    required this.onSelectPreset,
    required this.onStart,
    required this.onStop,
  });

  /// Formatea segundos como `MM:SS`.
  static String _formatSeconds(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = context.isDarkMode;
    final running = timerState.isRunning;
    final runningFg = isDark ? colors.canvas : colors.cardSurface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: running ? colors.brandAccent : colors.cardSurface,
        border: Border(
          bottom: BorderSide(
            color: colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.hourglass_bottom_rounded,
            size: 18,
            color: running ? runningFg : colors.brandAccent,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            running
                ? 'Descanso ${_formatSeconds(timerState.remainingSeconds)}'
                : 'Descanso',
            style: theme.textTheme.labelLarge?.copyWith(
              color: running ? runningFg : colors.brandAccent,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),
          for (final preset in RestTimerState.presets) ...[
            InkWell(
              onTap: () => onSelectPreset(preset),
              borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs + 2,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: timerState.presetSeconds == preset
                      ? (running ? colors.actionCrimson : colors.brandAccent)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusChip),
                  border: Border.all(
                    color: running
                        ? runningFg.withValues(alpha: 0.4)
                        : colors.border,
                  ),
                ),
                child: Text(
                  '${preset}s',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: timerState.presetSeconds == preset
                        ? (running ? Colors.white : runningFg)
                        : (running ? runningFg : colors.textSecondary),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          const SizedBox(width: 4),
          SizedBox(
            height: 36,
            child: TextButton(
              onPressed: running ? onStop : onStart,
              style: TextButton.styleFrom(
                foregroundColor: running ? runningFg : colors.actionCrimson,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              ),
              child: Text(running ? 'Detener' : 'Iniciar'),
            ),
          ),
        ],
      ),
    );
  }
}
