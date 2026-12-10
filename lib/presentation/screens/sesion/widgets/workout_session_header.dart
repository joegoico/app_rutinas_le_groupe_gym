import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/workout_entities.dart';

/// Cabecera fija de `SesionEntrenamientoScreen` con cronómetro efectivo y controles (`RF-08`).
class WorkoutSessionHeader extends StatefulWidget {
  /// Sesión activa actual.
  final WorkoutSession session;

  /// Callback al alternar pausa / reanudación.
  final VoidCallback onTogglePause;

  /// Callback al solicitar cancelación (dispara `ActionConfirmationDialog`).
  final VoidCallback onCancel;

  /// Callback al solicitar finalización (valida `RF-13` y dispara confirmación).
  final VoidCallback onFinish;

  const WorkoutSessionHeader({
    super.key,
    required this.session,
    required this.onTogglePause,
    required this.onCancel,
    required this.onFinish,
  });

  @override
  State<WorkoutSessionHeader> createState() => _WorkoutSessionHeaderState();
}

class _WorkoutSessionHeaderState extends State<WorkoutSessionHeader> {
  Timer? _ticker;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _syncElapsed();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _syncElapsed());
  }

  @override
  void didUpdateWidget(covariant WorkoutSessionHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncElapsed();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Recalcula la duración efectiva desde los timestamps absolutos de la sesión.
  void _syncElapsed() {
    final seconds = widget.session.elapsedSecondsAt(DateTime.now().toUtc());
    if (mounted && seconds != _elapsedSeconds) {
      setState(() => _elapsedSeconds = seconds);
    }
  }

  /// Formatea [totalSeconds] como `MM:SS` o `HH:MM:SS`.
  static String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isPaused = widget.session.status == WorkoutSessionStatus.paused;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        border: Border(
          bottom: BorderSide(
            color: colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.session.nombreDia,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.brandAccent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.session.nombreRutina,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isPaused
                      ? colors.border
                      : colors.brandAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPaused ? Icons.pause_rounded : Icons.timer_outlined,
                      size: 16,
                      color: colors.brandAccent,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      _formatDuration(_elapsedSeconds),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.brandAccent,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: widget.onTogglePause,
                    icon: Icon(
                      isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      size: 18,
                    ),
                    label: Text(isPaused ? 'Reanudar' : 'Pausar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.brandAccent,
                      side: BorderSide(color: colors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: widget.onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.actionCrimson,
                    side: BorderSide(color: colors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: widget.onFinish,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.actionCrimson,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                    ),
                    child: const Text('Finalizar'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
