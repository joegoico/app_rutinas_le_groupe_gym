import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/rutina_entities.dart';
import '../../../widgets/offline_banner.dart';
import 'routine_card.dart';

/// Vista desplazable que compone el encabezado de socio, el banner offline opcional
/// y la lista vertical de tarjetas [RoutineCard].
class RoutinesListView extends StatelessWidget {
  final String memberFullName;
  final List<Rutina> routines;
  final bool isFromCache;
  final DateTime? cachedAt;
  final Future<void> Function() onRefresh;
  final ValueChanged<Rutina> onEditRoutine;
  final ValueChanged<Rutina> onOpenRoutine;

  const RoutinesListView({
    super.key,
    required this.memberFullName,
    required this.routines,
    required this.isFromCache,
    required this.cachedAt,
    required this.onRefresh,
    required this.onEditRoutine,
    required this.onOpenRoutine,
  });

  /// Construye el `RefreshIndicator` con ancho máximo centrado de `640px`.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return RefreshIndicator(
      color: colors.brandAccent,
      backgroundColor: colors.cardSurface,
      onRefresh: onRefresh,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxWorkoutWidth,
          ),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              _RoutinesPageHeader(memberFullName: memberFullName),
              if (isFromCache) ...[
                const SizedBox(height: AppSpacing.md),
                OfflineBanner(cachedAt: cachedAt),
              ],
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < routines.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                RoutineCard(
                  rutina: routines[i],
                  onEditName: () => onEditRoutine(routines[i]),
                  onViewDays: () => onOpenRoutine(routines[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Encabezado tipográfico de `Mis Rutinas` mostrando también el nombre del socio activo.
class _RoutinesPageHeader extends StatelessWidget {
  final String memberFullName;

  const _RoutinesPageHeader({required this.memberFullName});

  /// Renderiza la categoría superior, el nombre del alumno, el título y la bajada.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'PLANES ACTIVOS',
              style: AppTypography.labelSm.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '·',
              style: AppTypography.labelSm.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                memberFullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMd.copyWith(
                  color: colors.brandAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'Mis Rutinas',
          style: AppTypography.headlineLgMobile.copyWith(
            color: colors.brandAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Seleccioná tu rutina para revisar los días, bloques y cargas de referencia.',
          style: AppTypography.bodyMd.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
