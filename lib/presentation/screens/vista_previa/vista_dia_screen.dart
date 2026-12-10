import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'widgets/block_section.dart';
import 'widgets/day_header.dart';
import 'widgets/inspection_mode_notice.dart';
import 'widgets/last_load_badge.dart';

/// Pantalla de **Vista de Día (Solo Lectura)** (`RF-06` / `RF-07`).
///
/// Muestra los bloques y ejercicios prescritos junto con las últimas cargas de
/// `obtener_ultimas_cargas`, sin incluir inputs, checkboxes ni cronómetros.
class VistaDiaScreen extends ConsumerWidget {
  final int idRutina;
  final String routineName;
  final DiaRutina dia;
  final bool isStructureFromCache;
  final DateTime? structureCachedAt;

  const VistaDiaScreen({
    super.key,
    required this.idRutina,
    required this.routineName,
    required this.dia,
    this.isStructureFromCache = false,
    this.structureCachedAt,
  });

  /// Construye el `Scaffold` de solo lectura resolviendo reactivamente `routineLastLoadsProvider`.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initials = ref.watch(
      authNotifierProvider.select((s) => s.session?.iniciales),
    );
    final loadsAsync = ref.watch(routineLastLoadsProvider(idRutina));

    // Riverpod 3 reintenta providers fallidos (estado AsyncLoading con error):
    // se prioriza `hasError` para no quedar eternamente en "Consultando...".
    final (loadStatus, loadsMap, isLoadsFromCache, loadsCachedAt) =
        loadsAsync.hasError
        ? (
            LastLoadStatus.unavailable,
            const <int, UltimaCarga>{},
            false,
            null,
          )
        : switch (loadsAsync) {
            AsyncData(:final value) => (
              LastLoadStatus.ready,
              value.data,
              value.isFromCache,
              value.cachedAt,
            ),
            _ => (
              LastLoadStatus.loading,
              const <int, UltimaCarga>{},
              false,
              null,
            ),
          };

    final showOffline = isStructureFromCache || isLoadsFromCache;
    final effectiveCachedAt = structureCachedAt ?? loadsCachedAt;

    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: BrandTopBar(
        title: dia.nombreDia,
        uppercaseBrandTitle: false,
        memberInitials: initials,
        backLabel: 'Días',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        top: false,
        child: dia.bloques.isEmpty
            ? const CatalogEmptyView(
                title: 'Sin bloques cargados',
                message: 'Este día aún no tiene bloques de ejercicios asignados.',
              )
            : Align(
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
                      if (showOffline) ...[
                        OfflineBanner(cachedAt: effectiveCachedAt),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      DayPreviewHeader(dia: dia, routineName: routineName),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        height: AppSpacing.touchHeightPrimary,
                        child: FilledButton.icon(
                          onPressed: () => ref.read(startWorkoutEntryProvider)(
                            context,
                            dia,
                            routineName,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Iniciar entrenamiento'),
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.actionCrimson,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      for (var i = 0; i < dia.bloques.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.lg),
                        BlockSection(
                          bloque: dia.bloques[i],
                          blockIndex: i,
                          loadStatus: loadStatus,
                          loadsByExercise: loadsMap,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      const InspectionModeNotice(),
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: AppBottomNavBar(
        onSelectTab: (tab) =>
            handleBottomNavTap(context, ref, tab, popToRoot: true),
      ),
    );
  }
}
