import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/workout_limits.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/workout_entities.dart';

/// Fila editable de una serie individual con peso (kg), repeticiones, tilde y eliminar (`RF-09`).
class WorkoutSetRow extends StatefulWidget {
  /// Datos actuales de la serie.
  final WorkoutSet setItem;

  /// Indica si se permite eliminar esta serie (se requiere al menos 1 serie restante).
  final bool canRemove;

  /// Callback al modificar el peso en kilogramos mientras escribe.
  final ValueChanged<double> onWeightChanged;

  /// Callback al terminar de escribir el peso (pérdida de foco o Enter) para propagar a posteriores.
  final ValueChanged<double>? onWeightSubmitted;

  /// Callback al modificar las repeticiones.
  final ValueChanged<int> onRepsChanged;

  /// Callback al tildar/destildar la serie como completada.
  final ValueChanged<bool> onToggleCompleted;

  /// Callback al pulsar el botón de eliminar serie.
  final VoidCallback? onRemove;

  const WorkoutSetRow({
    super.key,
    required this.setItem,
    this.canRemove = false,
    required this.onWeightChanged,
    this.onWeightSubmitted,
    required this.onRepsChanged,
    required this.onToggleCompleted,
    this.onRemove,
  });

  @override
  State<WorkoutSetRow> createState() => _WorkoutSetRowState();
}

class _WorkoutSetRowState extends State<WorkoutSetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final FocusNode _weightFocusNode;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: _formatWeight(widget.setItem.pesoKg),
    );
    _repsController = TextEditingController(
      text: widget.setItem.repeticiones.toString(),
    );
    _weightFocusNode = FocusNode()..addListener(_handleWeightFocusChange);
  }

  /// Propaga el peso cuando el campo pierde el foco tras terminar de escribir.
  void _handleWeightFocusChange() {
    if (!_weightFocusNode.hasFocus) {
      final parsed =
          double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0;
      final clamped = WorkoutLimits.clampWeight(parsed);
      final formatted = _formatWeight(clamped);
      if (_weightController.text != formatted) {
        _weightController.text = formatted;
      }
      widget.onWeightSubmitted?.call(clamped);
    }
  }

  @override
  void didUpdateWidget(covariant WorkoutSetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.setItem.pesoKg != widget.setItem.pesoKg &&
        !_weightFocusNode.hasFocus) {
      final formatted = _formatWeight(widget.setItem.pesoKg);
      if (_weightController.text != formatted) {
        _weightController.text = formatted;
      }
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _weightFocusNode.dispose();
    super.dispose();
  }

  /// Formatea el peso evitando `.0` innecesario.
  static String _formatWeight(double kg) {
    if (kg == kg.roundToDouble()) return kg.toInt().toString();
    return kg.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = context.isDarkMode;
    final done = widget.setItem.completada;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: done
            ? colors.brandAccent.withValues(alpha: 0.08)
            : colors.canvas,
        borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
        border: Border.all(
          color: done ? colors.brandAccent : colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '#${widget.setItem.numeroSerie}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.brandAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _weightController,
              focusNode: _weightFocusNode,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Peso (kg)',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 10,
                ),
              ),
              onChanged: (value) {
                final parsed = double.tryParse(value.replaceAll(',', '.')) ?? 0;
                final clamped = WorkoutLimits.clampWeight(parsed);
                if (parsed > WorkoutLimits.maxWeightKg) {
                  final formatted = _formatWeight(clamped);
                  _weightController.value = TextEditingValue(
                    text: formatted,
                    selection: TextSelection.collapsed(
                      offset: formatted.length,
                    ),
                  );
                }
                widget.onWeightChanged(clamped);
              },
              onSubmitted: (value) {
                final parsed = double.tryParse(value.replaceAll(',', '.')) ?? 0;
                final clamped = WorkoutLimits.clampWeight(parsed);
                widget.onWeightSubmitted?.call(clamped);
              },
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: TextField(
              controller: _repsController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Reps',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 10,
                ),
              ),
              onChanged: (value) {
                final parsed = int.tryParse(value) ?? 0;
                final clamped = WorkoutLimits.clampReps(parsed);
                if (parsed > WorkoutLimits.maxReps) {
                  final formatted = clamped.toString();
                  _repsController.value = TextEditingValue(
                    text: formatted,
                    selection: TextSelection.collapsed(
                      offset: formatted.length,
                    ),
                  );
                }
                widget.onRepsChanged(clamped);
              },
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              onPressed: () => widget.onToggleCompleted(!done),
              tooltip: done ? 'Desmarcar serie' : 'Marcar serie completada',
              style: IconButton.styleFrom(
                backgroundColor: done
                    ? colors.brandAccent
                    : colors.cardSurface,
                foregroundColor: done
                    ? (isDark ? colors.canvas : colors.cardSurface)
                    : colors.brandAccent,
                side: BorderSide(color: colors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
                ),
              ),
              icon: Icon(
                done ? Icons.check_rounded : Icons.check_box_outline_blank,
                size: 20,
              ),
            ),
          ),
          if (widget.canRemove) ...[
            const SizedBox(width: 2),
            SizedBox(
              width: 40,
              height: 44,
              child: IconButton(
                onPressed: widget.onRemove,
                tooltip: 'Eliminar serie',
                padding: EdgeInsets.zero,
                color: colors.actionCrimson,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
