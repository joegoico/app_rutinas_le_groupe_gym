import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/supabase_constants.dart';
import '../../core/errors/routines_failure.dart';
import '../../data/local/datasources/progress_local_datasource.dart';
import '../../data/remote/datasources/progress_remote_datasource.dart';
import '../../data/repositories/progress_repository_impl.dart';
import '../../domain/entities/catalog_result.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/repositories/progress_repository.dart';
import 'auth_provider.dart';

/// Fuente local en memoria sin persistencia usada cuando `boxProgressCache` no está abierta en tests.
final class _NoOpProgressLocalDataSource implements ProgressLocalDataSource {
  const _NoOpProgressLocalDataSource();

  @override
  Future<void> clearAll() async {}

  @override
  Future<ProgressCachedSnapshot?> readEntries(String idAlumno) async => null;

  @override
  Future<void> writeEntries(
    String idAlumno,
    List<RecordedSetEntry> entries, {
    DateTime? now,
  }) async {}
}

/// Proveedor de la fuente local `Hive` para caché de progreso.
final progressLocalDataSourceProvider = Provider<ProgressLocalDataSource>((
  ref,
) {
  if (!Hive.isBoxOpen(SupabaseConstants.boxProgressCache)) {
    return const _NoOpProgressLocalDataSource();
  }
  return HiveProgressLocalDataSource(
    Hive.box<dynamic>(SupabaseConstants.boxProgressCache),
  );
});

/// Proveedor de la fuente remota de progreso con resolución perezosa de `SupabaseClient`.
final progressRemoteDataSourceProvider = Provider<ProgressRemoteDataSource>((
  ref,
) {
  return SupabaseProgressRemoteDataSource.custom(
    query: () async {
      final rows = await Supabase.instance.client
          .from(SupabaseConstants.tableSeriesRegistro)
          .select('''
            id_serie,
            id_sesion,
            id_ejercicio,
            numero_serie,
            peso_kg,
            repeticiones,
            created_at,
            Ejercicios(nombre),
            Sesiones_Entrenamiento(fecha_inicio)
          ''')
          .order('created_at', ascending: false)
          .order('numero_serie', ascending: true);
      return List<Map<String, dynamic>>.from(rows);
    },
  );
});

/// Proveedor del repositorio *Offline-First* de progreso [ProgressRepository].
final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepositoryImpl(
    localDataSource: ref.watch(progressLocalDataSourceProvider),
    remoteDataSource: ref.watch(progressRemoteDataSourceProvider),
  );
});

/// Proveedor asíncrono del historial de progreso agrupado por ejercicio para `ProgresoScreen`.
final progressHistoryProvider =
    FutureProvider<CatalogResult<List<ExerciseProgressSummary>>>((ref) async {
      final session = ref.watch(authNotifierProvider.select((s) => s.session));
      if (session == null) {
        return const CatalogResult<List<ExerciseProgressSummary>>(
          data: <ExerciseProgressSummary>[],
          origin: DataOrigin.remote,
        );
      }

      final repo = ref.watch(progressRepositoryProvider);
      try {
        return await repo.getProgressHistory(session.idAlumno);
      } on RoutinesSessionExpiredFailure {
        unawaited(
          ref.read(authNotifierProvider.notifier).handleSessionExpired(),
        );
        rethrow;
      }
    });
