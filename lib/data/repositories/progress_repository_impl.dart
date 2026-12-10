import 'dart:async';

import '../../core/errors/routines_failure.dart';
import '../../domain/entities/catalog_result.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/repositories/progress_repository.dart';
import '../local/datasources/progress_local_datasource.dart';
import '../remote/datasources/progress_remote_datasource.dart';

/// Implementación *Offline-First* (`network-first` 5 s + fallback `Hive`) de [ProgressRepository].
final class ProgressRepositoryImpl implements ProgressRepository {
  static const Duration defaultTimeout = Duration(seconds: 5);

  final ProgressLocalDataSource _localDataSource;
  final ProgressRemoteDataSource _remoteDataSource;
  final Duration _timeout;

  const ProgressRepositoryImpl({
    required ProgressLocalDataSource localDataSource,
    required ProgressRemoteDataSource remoteDataSource,
    Duration timeout = defaultTimeout,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _timeout = timeout;

  /// Consulta `"Series_Registro"` en red y cachea en `Hive`; ante fallo de red, lee desde caché.
  @override
  Future<CatalogResult<List<ExerciseProgressSummary>>> getProgressHistory(
    String idAlumno,
  ) async {
    try {
      final entries = await _remoteDataSource
          .fetchRecordedSets()
          .timeout(_timeout);
      await _localDataSource.writeEntries(idAlumno, entries);
      return CatalogResult<List<ExerciseProgressSummary>>(
        data: ExerciseProgressSummary.buildFromEntries(entries),
        origin: DataOrigin.remote,
      );
    } on RoutinesSessionExpiredFailure {
      rethrow;
    } catch (_) {
      final cached = await _localDataSource.readEntries(idAlumno);
      if (cached != null) {
        return CatalogResult<List<ExerciseProgressSummary>>(
          data: ExerciseProgressSummary.buildFromEntries(cached.entries),
          origin: DataOrigin.cache,
          cachedAt: cached.cachedAt,
        );
      }
      throw const RoutinesNotCachedFailure();
    }
  }

  /// Borra la caché local de progreso almacenada en `Hive`.
  @override
  Future<void> clearCache() {
    return _localDataSource.clearAll();
  }
}
