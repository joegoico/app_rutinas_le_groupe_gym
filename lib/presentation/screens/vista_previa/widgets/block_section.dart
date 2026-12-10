import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/rutina_entities.dart';
import 'block_header_bar.dart';
import 'exercise_card.dart';
import 'last_load_badge.dart';

/// Contenedor visual diferenciado por bloque dentro de un día (`RF-06`).
///
/// Los bloques impares en pantalla (`blockIndex.isOdd`) incorporan la franja vertical
/// izquierda en Rojo Carmesí (`#B8293D`) definida en `screen_vista_previa_claro/code.html`.
class BlockSection extends StatelessWidget {
  final BloqueRutina bloque;
  final int blockIndex;
  final LastLoadStatus loadStatus;
  final Map<int, UltimaCarga> loadsByExercise;

  const BlockSection({
    super.key,
    required this.bloque,
    required this.blockIndex,
    required this.loadStatus,
    required this.loadsByExercise,
  });

  /// Construye el bloque con su cabecera temática y la pila de tarjetas de ejercicios.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = context.isDarkMode;
    final useCrimsonVariant = blockIndex.isOdd;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? colors.cardSurface : const Color(0xFFEFF4FF),
        borderRadius: AppSpacing.borderRadiusCard,
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (useCrimsonVariant)
              ColoredBox(
                color: colors.actionCrimson,
                child: const SizedBox(width: 5),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BlockHeaderBar(
                    blockName: bloque.nombre,
                    exerciseCount: bloque.ejercicios.length,
                    useCrimsonAccentVariant: useCrimsonVariant,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < bloque.ejercicios.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          ExercisePreviewCard(
                            ejercicio: bloque.ejercicios[i],
                            loadStatus: loadStatus,
                            ultimaCarga:
                                loadsByExercise[bloque
                                    .ejercicios[i]
                                    .idEjercicio],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
