import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/routines_failure.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/rutina_entities.dart';
import '../../providers/auth_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/routines_provider.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../widgets/brand_top_bar.dart';
import '../../widgets/catalog_state_views.dart';
import '../../widgets/offline_banner.dart';
import '../vista_previa/vista_dia_screen.dart';
import 'widgets/day_row_card.dart';
import 'widgets/routine_overview_card.dart';

/// Pantalla **Días de la Rutina** (`RF-06` / `RF-17`).
///
/// Presenta flecha de retroceso debajo del logo, barra inferior fija `"Mis rutinas"`
/// y el listado ordenado de días publicados con acciones `"Ver"` e `"Iniciar"`.
class DiasRutinaScreen extends ConsumerWidget {
  final Rutina rutina;

  const DiasRutinaScreen({super.key, required this.rutina});

  /// Navega a la vista de solo lectura del [dia] seleccionado.
  void _openDayPreview(
    BuildContext context, {
    required String routineName,
    required DiaRutina dia,
    required bool isFromCache,
    required DateTime? cachedAt,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VistaDiaScreen(
          idRutina: rutina.idRutina,
          routineName: routineName,
          dia: dia,
          isStructureFromCache: isFromCache,
          structureCachedAt: cachedAt,
        ),
      ),
    );
  }

  /// Construye el `Scaffold` observando `routineStructureProvider(rutina.idRutina)`.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initials = ref.watch(
      authNotifierProvider.select((s) => s.session?.iniciales),
    );
    final structureAsync = ref.watch(
      routineStructureProvider(rutina.idRutina),
    );
    final effectiveTitle =
        structureAsync.value?.data.nombreRutina ?? rutina.nombreRutina;

    return Scaffold(
      backgroundColor: context.appColors.canvas,
      appBar: BrandTopBar(
        title: effectiveTitle,
        uppercaseBrandTitle: false,
        memberInitials: initials,
        backLabel: 'Rutinas',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        top: false,
        child: structureAsync.when(
          loading: () => const CatalogLoadingView(
            label: 'Cargando días publicados...',
          ),
          error: (err, _) {
            final msg = err is RoutinesFailure
                ? err.message
                : 'No pudimos obtener los días de esta rutina.';
            return CatalogErrorView(
              message: msg,
              onRetry: () =>
                  ref.invalidate(routineStructureProvider(rutina.idRutina)),
            );
          },
          data: (result) {
            final dias = result.data.dias;
            if (dias.isEmpty) {
              return const CatalogEmptyView(
                icon: Icons.event_busy_outlined,
                title: 'Sin días publicados',
                message:
                    'Tu profesor todavía no publicó días de entrenamiento en esta rutina.',
              );
            }

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpacing.maxWorkoutWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xl,
                  ),
                  children: [
                    if (result.isFromCache) ...[
                      OfflineBanner(cachedAt: result.cachedAt),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    RoutineOverviewCard(publishedDaysCount: dias.length),
                    const SizedBox(height: AppSpacing.md),
                    for (var i = 0; i < dias.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      DayRowCard(
                        dia: dias[i],
                        onViewDay: () => _openDayPreview(
                          context,
                          routineName: result.data.nombreRutina,
                          dia: dias[i],
                          isFromCache: result.isFromCache,
                          cachedAt: result.cachedAt,
                        ),
                        onStartDay: () => ref.read(startWorkoutEntryProvider)(
                          context,
                          dias[i],
                          result.data.nombreRutina,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: AppBottomNavBar(
        onSelectTab: (tab) =>
            handleBottomNavTap(context, ref, tab, popToRoot: true),
      ),
    );
  }
}
