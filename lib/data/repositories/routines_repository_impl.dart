import 'dart:async';

import '../../core/errors/routines_failure.dart';
import '../../domain/entities/catalog_result.dart';
import '../../domain/entities/rutina_entities.dart';
import '../../domain/repositories/routines_repository.dart';
import '../local/datasources/routines_local_datasource.dart';
import '../remote/datasources/routines_remote_datasource.dart';

/// Implementación *Offline-First* (`network-first` con timeout corto y respaldo
/// en `Hive` / `IndexedDB`) de [RoutinesRepository].
final class RoutinesRepositoryImpl implements RoutinesRepository {
  /// Tiempo máximo de espera de red en sala antes de resolver desde caché local (D6: 5 s).
  static const Duration defaultNetworkTimeout = Duration(seconds: 5);

  /// Longitud máxima permitida por el constraint `check_nombre_rutina` en PostgreSQL.
  static const int maxRoutineNameLength = 100;

  final RoutinesLocalDataSource _localDataSource;
  final RoutinesRemoteDataSource _remoteDataSource;
  final Duration _networkTimeout;

  const RoutinesRepositoryImpl({
    required RoutinesLocalDataSource localDataSource,
    required RoutinesRemoteDataSource remoteDataSource,
    Duration networkTimeout = defaultNetworkTimeout,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _networkTimeout = networkTimeout;

  /// Consulta las rutinas visibles del socio en red y purga rutinas huérfanas de Hive; si falla, usa caché local.
  @override
  Future<CatalogResult<List<Rutina>>> getRoutines(String idAlumno) async {
    try {
      final remoteDtos = await _remoteDataSource
          .fetchRoutines(idAlumno)
          .timeout(_networkTimeout);
      await _localDataSource.writeRoutines(idAlumno, remoteDtos);
      await _localDataSource.pruneOrphanRoutines(
        idAlumno,
        remoteDtos.map((r) => r.idRutina).toSet(),
      );
      return CatalogResult<List<Rutina>>(
        data: remoteDtos.map((d) => d.toEntity()).toList(growable: false),
        origin: DataOrigin.remote,
      );
    } on RoutinesSessionExpiredFailure {
      rethrow;
    } catch (_) {
      final cached = await _localDataSource.readRoutines(idAlumno);
      if (cached != null) {
        return CatalogResult<List<Rutina>>(
          data: cached.data.map((d) => d.toEntity()).toList(growable: false),
          origin: DataOrigin.cache,
          cachedAt: cached.cachedAt,
        );
      }
      throw const RoutinesNotCachedFailure();
    }
  }

  /// Consulta la estructura anidada de [idRutina]; si fue ocultada o borrada (`RoutineNotFoundFailure`), limpia su caché.
  @override
  Future<CatalogResult<RutinaEstructura>> getRoutineStructure(
    String idAlumno,
    int idRutina,
  ) async {
    try {
      final remoteDto = await _remoteDataSource
          .fetchRoutineStructure(idAlumno, idRutina)
          .timeout(_networkTimeout);
      await _localDataSource.writeStructure(idAlumno, remoteDto);
      return CatalogResult<RutinaEstructura>(
        data: remoteDto.toEntity(),
        origin: DataOrigin.remote,
      );
    } on RoutineNotFoundFailure {
      await _localDataSource.removeRoutineCache(idAlumno, idRutina);
      rethrow;
    } on RoutinesSessionExpiredFailure {
      rethrow;
    } catch (_) {
      final cached = await _localDataSource.readStructure(idAlumno, idRutina);
      if (cached != null) {
        return CatalogResult<RutinaEstructura>(
          data: cached.data.toEntity(),
          origin: DataOrigin.cache,
          cachedAt: cached.cachedAt,
        );
      }
      throw const RoutinesNotCachedFailure();
    }
  }

  /// Consulta las últimas cargas registradas por ejercicio y construye un mapa por `idEjercicio`.
  @override
  Future<CatalogResult<Map<int, UltimaCarga>>> getLastLoads({
    required String idAlumno,
    required int idRutina,
    required List<int> exerciseIds,
  }) async {
    try {
      final remoteDtos = await _remoteDataSource
          .fetchLastLoads(idAlumno, exerciseIds)
          .timeout(_networkTimeout);
      await _localDataSource.writeLastLoads(idAlumno, idRutina, remoteDtos);
      return CatalogResult<Map<int, UltimaCarga>>(
        data: {
          for (final dto in remoteDtos) dto.idEjercicio: dto.toEntity(),
        },
        origin: DataOrigin.remote,
      );
    } on RoutinesSessionExpiredFailure {
      rethrow;
    } catch (_) {
      final cached = await _localDataSource.readLastLoads(idAlumno, idRutina);
      if (cached != null) {
        return CatalogResult<Map<int, UltimaCarga>>(
          data: {
            for (final dto in cached.data) dto.idEjercicio: dto.toEntity(),
          },
          origin: DataOrigin.cache,
          cachedAt: cached.cachedAt,
        );
      }
      throw const RoutinesNotCachedFailure();
    }
  }

  /// Valida y renombra `"Rutinas"."nombre_rutina"` exigiendo conexión activa (D2).
  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed.length > maxRoutineNameLength) {
      throw const InvalidRoutineNameFailure();
    }

    try {
      final savedName = await _remoteDataSource
          .renameRoutine(
            idAlumno: idAlumno,
            idRutina: idRutina,
            newName: trimmed,
          )
          .timeout(_networkTimeout);

      await _localDataSource.updateRoutineName(
        idAlumno: idAlumno,
        idRutina: idRutina,
        newName: savedName,
      );
      return savedName;
    } on TimeoutException {
      throw const RoutinesNetworkFailure();
    }
  }

  /// Precarga en segundo plano las estructuras y cargas de [routines] ignorando errores.
  @override
  Future<void> prefetchAll({
    required String idAlumno,
    required List<Rutina> routines,
  }) async {
    for (final routine in routines) {
      try {
        final structureRes = await getRoutineStructure(
          idAlumno,
          routine.idRutina,
        );
        final exerciseIds = structureRes.data.allExerciseIds;
        await getLastLoads(
          idAlumno: idAlumno,
          idRutina: routine.idRutina,
          exerciseIds: exerciseIds,
        );
      } catch (_) {
        // Best-effort silencioso: no interrumpe al usuario si la señal cae durante el prefetch.
      }
    }
  }

  /// Limpia toda la caché local de rutinas almacenada en el dispositivo.
  @override
  Future<void> clearCache() {
    return _localDataSource.clearAll();
  }
}
