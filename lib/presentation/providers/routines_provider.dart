import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/supabase_constants.dart';
import '../../core/errors/routines_failure.dart';
import '../../data/local/datasources/routines_local_datasource.dart';
import '../../data/remote/datasources/routines_remote_datasource.dart';
import '../../data/remote/models/rutina_dtos.dart';
import '../../data/repositories/routines_repository_impl.dart';
import '../../domain/entities/catalog_result.dart';
import '../../domain/entities/rutina_entities.dart';
import '../../domain/repositories/routines_repository.dart';
import '../screens/sesion/sesion_entrenamiento_screen.dart';
import 'auth_provider.dart';
import 'workout_provider.dart';

/// Fuente local en memoria sin persistencia usada cuando la caja `Hive` no fue
/// abierta explícitamente (p. ej. en widget tests aislados de autenticación).
final class _NoOpRoutinesLocalDataSource implements RoutinesLocalDataSource {
  const _NoOpRoutinesLocalDataSource();

  @override
  Future<void> clearAll() async {}

  @override
  Future<void> removeRoutineCache(String idAlumno, int idRutina) async {}

  @override
  Future<void> pruneOrphanRoutines(
    String idAlumno,
    Set<int> validRoutineIds,
  ) async {}

  @override
  Future<CachedSnapshot<List<UltimaCargaDto>>?> readLastLoads(
    String idAlumno,
    int idRutina,
  ) async => null;

  @override
  Future<CachedSnapshot<List<RutinaDto>>?> readRoutines(
    String idAlumno,
  ) async => null;

  @override
  Future<CachedSnapshot<EstructuraRutinaDto>?> readStructure(
    String idAlumno,
    int idRutina,
  ) async => null;

  @override
  Future<void> updateRoutineName({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async {}

  @override
  Future<void> writeLastLoads(
    String idAlumno,
    int idRutina,
    List<UltimaCargaDto> loads, {
    DateTime? now,
  }) async {}

  @override
  Future<void> writeRoutines(
    String idAlumno,
    List<RutinaDto> routines, {
    DateTime? now,
  }) async {}

  @override
  Future<void> writeStructure(
    String idAlumno,
    EstructuraRutinaDto structure, {
    DateTime? now,
  }) async {}
}

/// Proveedor de la fuente local `Hive` (`IndexedDB` en Web) para caché de rutinas.
final routinesLocalDataSourceProvider = Provider<RoutinesLocalDataSource>((
  ref,
) {
  if (!Hive.isBoxOpen(SupabaseConstants.boxRoutinesCache)) {
    return const _NoOpRoutinesLocalDataSource();
  }
  final box = Hive.box<dynamic>(SupabaseConstants.boxRoutinesCache);
  return HiveRoutinesLocalDataSource(box);
});

/// Proveedor de la fuente remota de rutinas conectada a PostgREST + RLS nativo.
final routinesRemoteDataSourceProvider = Provider<RoutinesRemoteDataSource>((
  ref,
) {
  return SupabaseRoutinesRemoteDataSource(Supabase.instance.client);
});

/// Proveedor inyectable del repositorio *Offline-First* de rutinas [RoutinesRepository].
final routinesRepositoryProvider = Provider<RoutinesRepository>((ref) {
  return RoutinesRepositoryImpl(
    localDataSource: ref.watch(routinesLocalDataSourceProvider),
    remoteDataSource: ref.watch(routinesRemoteDataSourceProvider),
  );
});

/// Controlador asíncrono del listado de rutinas del alumno autenticado.
class RoutinesNotifier extends AsyncNotifier<CatalogResult<List<Rutina>>> {
  /// Carga las rutinas del socio actual y dispara `prefetchAll` en segundo plano.
  @override
  Future<CatalogResult<List<Rutina>>> build() async {
    final session = ref.watch(authNotifierProvider.select((s) => s.session));
    if (session == null) {
      return const CatalogResult<List<Rutina>>(
        data: <Rutina>[],
        origin: DataOrigin.remote,
      );
    }

    final repo = ref.watch(routinesRepositoryProvider);
    try {
      final result = await repo.getRoutines(session.idAlumno);

      if (result.origin == DataOrigin.remote && result.data.isNotEmpty) {
        unawaited(
          repo.prefetchAll(idAlumno: session.idAlumno, routines: result.data),
        );
      }
      return result;
    } on RoutinesSessionExpiredFailure {
      unawaited(ref.read(authNotifierProvider.notifier).handleSessionExpired());
      rethrow;
    }
  }

  /// Fuerza una recarga de las rutinas del alumno manteniendo manejo reactivo de errores.
  Future<void> refresh() async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(routinesRepositoryProvider);
      final result = await repo.getRoutines(session.idAlumno);
      if (result.origin == DataOrigin.remote && result.data.isNotEmpty) {
        unawaited(
          repo.prefetchAll(idAlumno: session.idAlumno, routines: result.data),
        );
      }
      return result;
    });
  }

  /// Renombra [idRutina] en línea y actualiza inmediatamente el estado en memoria.
  ///
  /// Propaga [RoutinesFailure] al llamador sin destruir la lista actualmente renderizada.
  Future<void> renameRoutine({
    required int idRutina,
    required String newName,
  }) async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null) {
      throw const RoutineNotFoundFailure();
    }

    final repo = ref.read(routinesRepositoryProvider);
    final String savedName;
    try {
      savedName = await repo.renameRoutine(
        idAlumno: session.idAlumno,
        idRutina: idRutina,
        newName: newName,
      );
    } on RoutinesSessionExpiredFailure {
      unawaited(ref.read(authNotifierProvider.notifier).handleSessionExpired());
      rethrow;
    }

    final current = state.value;
    if (current != null && ref.mounted) {
      final updatedList = current.data
          .map(
            (r) => r.idRutina == idRutina
                ? r.copyWith(nombreRutina: savedName)
                : r,
          )
          .toList(growable: false);

      state = AsyncData(
        CatalogResult<List<Rutina>>(
          data: updatedList,
          origin: current.origin,
          cachedAt: current.cachedAt,
        ),
      );
    }

    if (ref.mounted) {
      ref.invalidate(routineStructureProvider(idRutina));
    }
  }
}

/// Proveedor principal del catálogo de rutinas para `MisRutinasScreen`.
final routinesProvider =
    AsyncNotifierProvider<RoutinesNotifier, CatalogResult<List<Rutina>>>(
      RoutinesNotifier.new,
    );

/// Proveedor por `idRutina` que obtiene la estructura completa de días, bloques y ejercicios.
final routineStructureProvider =
    FutureProvider.family<CatalogResult<RutinaEstructura>, int>((
      ref,
      idRutina,
    ) async {
      final session = ref.watch(authNotifierProvider.select((s) => s.session));
      if (session == null) {
        throw const RoutineNotFoundFailure();
      }
      final repo = ref.watch(routinesRepositoryProvider);
      try {
        return await repo.getRoutineStructure(session.idAlumno, idRutina);
      } on RoutinesSessionExpiredFailure {
        unawaited(
          ref.read(authNotifierProvider.notifier).handleSessionExpired(),
        );
        rethrow;
      }
    });

/// Proveedor independiente por `idRutina` para las últimas cargas registradas del socio.
///
/// Su separación respecto a [routineStructureProvider] permite renderizar los
/// bloques y ejercicios aunque falle la consulta histórica de cargas.
final routineLastLoadsProvider =
    FutureProvider.family<CatalogResult<Map<int, UltimaCarga>>, int>((
      ref,
      idRutina,
    ) async {
      final session = ref.watch(authNotifierProvider.select((s) => s.session));
      if (session == null) {
        return const CatalogResult<Map<int, UltimaCarga>>(
          data: <int, UltimaCarga>{},
          origin: DataOrigin.remote,
        );
      }

      final structure = await ref.watch(
        routineStructureProvider(idRutina).future,
      );
      final repo = ref.watch(routinesRepositoryProvider);
      return repo.getLastLoads(
        idAlumno: session.idAlumno,
        idRutina: idRutina,
        exerciseIds: structure.data.allExerciseIds,
      );
    });

/// Firma del disparador para iniciar una sesión activa sobre un día publicado.
typedef StartWorkoutCallback =
    void Function(BuildContext context, DiaRutina dia, String routineName);

/// Punto de entrada real hacia la Sesión Activa Offline-First (Incremento 3).
final startWorkoutEntryProvider = Provider<StartWorkoutCallback>((ref) {
  return (context, dia, routineName) async {
    Map<int, UltimaCarga> lastLoads = const <int, UltimaCarga>{};
    try {
      final result = await ref.read(
        routineLastLoadsProvider(dia.idRutina).future,
      );
      lastLoads = result.data;
    } catch (_) {
      lastLoads =
          ref.read(routineLastLoadsProvider(dia.idRutina)).value?.data ??
          const <int, UltimaCarga>{};
    }

    await ref
        .read(activeWorkoutProvider.notifier)
        .startWorkout(
          dia: dia,
          nombreRutina: routineName,
          lastLoads: lastLoads,
        );

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SesionEntrenamientoScreen(),
      ),
    );
  };
});
