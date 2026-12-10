import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/routines_failure.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../domain/entities/alumno_session.dart';
import '../../../domain/entities/rutina_entities.dart';
import '../../providers/auth_provider.dart';
import '../../providers/routines_provider.dart';
import '../../providers/workout_provider.dart';
import '../../widgets/action_confirmation_dialog.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../widgets/brand_top_bar.dart';
import '../../widgets/catalog_state_views.dart';
import '../../widgets/rename_routine_sheet.dart';
import '../dias_rutina/dias_rutina_screen.dart';
import '../sesion/sesion_entrenamiento_screen.dart';
import 'widgets/active_workout_banner.dart';
import 'widgets/routines_list_view.dart';

/// Pantalla principal **Mis Rutinas** (`RF-02`, `RF-04`, `RF-17`, `RNF-01`).
///
/// Lista las rutinas activas (`es_borrador = false`) del socio autenticado,
/// permite renombrar `"Rutinas"."nombre_rutina"` con confirmación centralizada
/// y navega a los días publicados de cada plan.
class MisRutinasScreen extends ConsumerWidget {
  final AlumnoSession session;
  final bool showBottomNavBar;

  const MisRutinasScreen({
    super.key,
    required this.session,
    this.showBottomNavBar = true,
  });

  /// Solicita confirmación centralizada antes de cerrar sesión en el dispositivo.
  Future<void> _confirmAndLogout(BuildContext context, WidgetRef ref) {
    return ActionConfirmationDialog.execute(
      context,
      config: const ActionConfirmationConfig.logout(),
      onConfirm: () => ref.read(authNotifierProvider.notifier).logout(),
    );
  }

  /// Orquesta la edición de nombre mediante [RenameRoutineSheet] + [ActionConfirmationDialog].
  Future<void> _handleEditRoutineName(
    BuildContext context,
    WidgetRef ref,
    Rutina rutina,
  ) async {
    final proposed = await RenameRoutineSheet.show(
      context,
      initialName: rutina.nombreRutina,
    );

    if (proposed == null ||
        proposed == rutina.nombreRutina ||
        !context.mounted) {
      return;
    }

    await ActionConfirmationDialog.execute(
      context,
      config: ActionConfirmationConfig.renameRoutine(newName: proposed),
      onConfirm: () async {
        try {
          await ref
              .read(routinesProvider.notifier)
              .renameRoutine(idRutina: rutina.idRutina, newName: proposed);
          if (context.mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('Nombre de la rutina actualizado.'),
                ),
              );
          }
        } on RoutinesFailure catch (failure) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(failure.message)));
          }
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('No pudimos actualizar el nombre. Reintentá.'),
                ),
              );
          }
        }
      },
    );
  }

  /// Navega al listado de días publicados de [rutina].
  void _openRoutineDays(BuildContext context, Rutina rutina) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiasRutinaScreen(rutina: rutina),
      ),
    );
  }

  /// Construye el `Scaffold` con [BrandTopBar], estados del catálogo y [AppBottomNavBar].
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routinesAsync = ref.watch(routinesProvider);
    final activeSession = ref.watch(activeWorkoutProvider);
    final outboxState = ref.watch(outboxSyncProvider);

    return Scaffold(
      backgroundColor: context.appColors.canvas,
      appBar: BrandTopBar(
        memberInitials: session.iniciales,
        onLogout: () => _confirmAndLogout(context, ref),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            ActiveWorkoutBanner(
              activeSession: activeSession,
              pendingOutboxCount: outboxState.pendingCount,
              isSyncingOutbox: outboxState.isSyncing,
              onResumeWorkout: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SesionEntrenamientoScreen(),
                  ),
                );
              },
              onRetrySync: () => ref.read(outboxSyncProvider.notifier).flush(),
            ),
            Expanded(
              child: routinesAsync.when(
                loading: () => const CatalogLoadingView(
                  label: 'Cargando tus rutinas asignadas...',
                ),
                error: (err, _) {
                  final msg = err is RoutinesFailure
                      ? err.message
                      : 'Ocurrió un inconveniente al consultar tus rutinas.';
                  return CatalogErrorView(
                    message: msg,
                    onRetry: () => ref.read(routinesProvider.notifier).refresh(),
                  );
                },
                data: (result) {
                  if (result.data.isEmpty) {
                    return CatalogEmptyView(
                      title: 'Hola, ${session.nombreCompleto}',
                      message:
                          'Todavía no tenés rutinas activas publicadas. Consultá con tu profesor en sala.',
                    );
                  }

                  return RoutinesListView(
                    memberFullName: session.nombreCompleto,
                    routines: result.data,
                    isFromCache: result.isFromCache,
                    cachedAt: result.cachedAt,
                    onRefresh: () =>
                        ref.read(routinesProvider.notifier).refresh(),
                    onEditRoutine: (rutina) =>
                        _handleEditRoutineName(context, ref, rutina),
                    onOpenRoutine: (rutina) => _openRoutineDays(context, rutina),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: showBottomNavBar ? const AppBottomNavBar() : null,
    );
  }
}
