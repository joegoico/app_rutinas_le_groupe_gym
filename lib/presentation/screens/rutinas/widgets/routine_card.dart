import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/rutina_entities.dart';
import 'routine_days_chip.dart';

/// Tarjeta plana de rutina en modo claro (`#FFFFFF`, borde `1px solid #E2E8F0`)
/// con chip de frecuencia publicada, botón de renombrado y acción `"Ver días"`.
class RoutineCard extends StatelessWidget {
  final Rutina rutina;
  final VoidCallback onEditName;
  final VoidCallback onViewDays;

  const RoutineCard({
    super.key,
    required this.rutina,
    required this.onEditName,
    required this.onViewDays,
  });

  /// Construye la tarjeta ergonómica respetando `le_groupe_athletic_minimal/DESIGN.md`.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: RoutineDaysChip(totalDias: rutina.totalDias),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    rutina.nombreRutina,
                    style: AppTypography.headlineSm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.brandAccent,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _EditRoutineNameButton(
                  idRutina: rutina.idRutina,
                  nombreRutina: rutina.nombreRutina,
                  onPressed: onEditName,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                key: Key('view_days_${rutina.idRutina}'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onViewDays();
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Ver días',
                      style: AppTypography.labelLg.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(Icons.arrow_forward_rounded, size: 19),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón táctil cuadrado de `40x40px` para abrir el diálogo de edición de nombre.
class _EditRoutineNameButton extends StatelessWidget {
  final int idRutina;
  final String nombreRutina;
  final VoidCallback onPressed;

  const _EditRoutineNameButton({
    required this.idRutina,
    required this.nombreRutina,
    required this.onPressed,
  });

  /// Renderiza el lápiz sobre superficie con borde `1px solid`.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      label: 'Editar nombre de la rutina $nombreRutina',
      button: true,
      child: Material(
        color: colors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusControl,
          side: BorderSide(
            color: colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
        child: InkWell(
          key: Key('edit_routine_$idRutina'),
          borderRadius: AppSpacing.borderRadiusControl,
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              Icons.edit_outlined,
              size: 18,
              color: colors.brandAccent,
            ),
          ),
        ),
      ),
    );
  }
}
