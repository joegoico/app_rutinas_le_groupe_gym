import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/routines_failure.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/alumno_session.dart';
import '../../../domain/entities/progress_entities.dart';
import '../../providers/auth_provider.dart';
import '../../providers/progress_provider.dart';
import '../../widgets/action_confirmation_dialog.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../widgets/brand_top_bar.dart';
import '../../widgets/catalog_state_views.dart';
import '../../widgets/offline_banner.dart';
import 'widgets/exercise_selector_card.dart';
import 'widgets/metric_segmented_control.dart';
import 'widgets/one_rm_summary_card.dart';
import 'widgets/personal_record_card.dart';
import 'widgets/progress_line_chart_card.dart';
import 'widgets/session_history_card.dart';

/// Pantalla **Mi Progreso** (`RF-16`, `RNF-01`, `RNF-05`).
///
/// Muestra el selector de ejercicios con actividad, tarjeta única de Récord Personal (PR),
/// selector exclusivo de métrica (`Peso (kg)` | `Series / Reps` | `1RM Est.`) con banners
/// explicativos condicionales, gráfico lineal plano y desglose cronológico por sesión.
class ProgresoScreen extends ConsumerStatefulWidget {
  final AlumnoSession session;
  final bool showBottomNavBar;

  const ProgresoScreen({
    super.key,
    required this.session,
    this.showBottomNavBar = false,
  });

  @override
  ConsumerState<ProgresoScreen> createState() => _ProgresoScreenState();
}

class _ProgresoScreenState extends ConsumerState<ProgresoScreen> {
  int? _selectedExerciseId;
  ProgressMetric _selectedMetric = ProgressMetric.weight;
  ProgressTimeframe _selectedTimeframe = ProgressTimeframe.threeMonths;

  /// Solicita confirmación centralizada antes de cerrar sesión.
  Future<void> _confirmAndLogout(BuildContext context) {
    return ActionConfirmationDialog.execute(
      context,
      config: const ActionConfirmationConfig.logout(),
      onConfirm: () => ref.read(authNotifierProvider.notifier).logout(),
    );
  }

  /// Fuerza la recarga del historial de progreso desde PostgREST/caché.
  Future<void> _refresh() async {
    ref.invalidate(progressHistoryProvider);
    try {
      await ref.read(progressHistoryProvider.future);
    } catch (_) {
      // El estado de error lo maneja el AsyncValue en build.
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressAsync = ref.watch(progressHistoryProvider);
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: BrandTopBar(
        title: 'Mi Progreso',
        uppercaseBrandTitle: false,
        memberInitials: widget.session.iniciales,
        onLogout: () => _confirmAndLogout(context),
      ),
      body: SafeArea(
        top: false,
        child: progressAsync.when(
          loading: () => const CatalogLoadingView(
            label: 'Cargando tu historial de progreso...',
          ),
          error: (err, _) {
            final msg = err is RoutinesFailure
                ? err.message
                : 'No pudimos cargar tu historial de progreso.';
            return CatalogErrorView(message: msg, onRetry: _refresh);
          },
          data: (result) {
            final exercises = result.data;
            if (exercises.isEmpty) {
              return const CatalogEmptyView(
                title: 'Todavía sin registros',
                message:
                    'Completá tu primer entrenamiento para empezar a ver tus récords y tu evolución por ejercicio.',
              );
            }

            final selected = exercises.firstWhere(
              (e) => e.idEjercicio == _selectedExerciseId,
              orElse: () => exercises.first,
            );
            final chartPoints = selected.pointsFor(
              _selectedMetric,
              _selectedTimeframe,
            );

            return RefreshIndicator(
              onRefresh: _refresh,
              color: colors.brandAccent,
              child: Align(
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
                      ExerciseSelectorCard(
                        exercises: exercises,
                        selected: selected,
                        onSelected: (id) =>
                            setState(() => _selectedExerciseId = id),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PersonalRecordCard(record: selected.personalRecord),
                      const SizedBox(height: AppSpacing.md),
                      MetricSegmentedControl(
                        selectedMetric: _selectedMetric,
                        onMetricChanged: (metric) =>
                            setState(() => _selectedMetric = metric),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (_selectedMetric == ProgressMetric.estimated1Rm)
                        OneRmSummaryCard(summary: selected)
                      else
                        ProgressLineChartCard(
                          metric: _selectedMetric,
                          timeframe: _selectedTimeframe,
                          points: chartPoints,
                          onTimeframeChanged: (tf) =>
                              setState(() => _selectedTimeframe = tf),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'HISTORIAL DE SESIONES',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          Text(
                            selected.sessions.length == 1
                                ? '1 sesión'
                                : '${selected.sessions.length} sesiones',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final log in selected.sessions)
                        SessionHistoryCard(sessionLog: log),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: widget.showBottomNavBar
          ? const AppBottomNavBar(activeTab: AppNavTab.progreso)
          : null,
    );
  }
}
