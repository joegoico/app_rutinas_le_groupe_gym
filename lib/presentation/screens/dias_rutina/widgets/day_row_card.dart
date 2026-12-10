import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/rutina_entities.dart';
import 'day_number_badge.dart';

/// Fila individual de día publicado en `DiasRutinaScreen` con acciones `"Ver"` e `"Iniciar"`
/// fiel a `vista_dias_rutina_claro/code.html`.
class DayRowCard extends StatelessWidget {
  final DiaRutina dia;
  final VoidCallback onViewDay;
  final VoidCallback onStartDay;

  const DayRowCard({
    super.key,
    required this.dia,
    required this.onViewDay,
    required this.onStartDay,
  });

  String _buildSummarySubtitle() {
    final bCount = dia.bloques.length;
    final eCount = dia.totalEjercicios;
    final bText = bCount == 1 ? '1 bloque' : '$bCount bloques';
    final eText = eCount == 1 ? '1 ejercicio' : '$eCount ejercicios';
    return '$bText · $eText';
  }

  /// Construye la tarjeta `#FFFFFF` con insignia numérica, título y los dos botones táctiles.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            DayNumberBadge(number: dia.numeroDia),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dia.nombreDia,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.headlineSm.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colors.brandAccent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _buildSummarySubtitle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: AppSpacing.touchHeightSecondary,
              child: OutlinedButton(
                key: Key('view_day_${dia.idDia}'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(56, AppSpacing.touchHeightSecondary),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onViewDay();
                },
                child: const Text('Ver'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: AppSpacing.touchHeightSecondary,
              child: ElevatedButton.icon(
                key: Key('start_day_${dia.idDia}'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(88, AppSpacing.touchHeightSecondary),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onStartDay();
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  'Iniciar',
                  style: AppTypography.labelMd.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
