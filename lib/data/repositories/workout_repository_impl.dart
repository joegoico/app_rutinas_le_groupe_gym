import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/workout_entities.dart';
import '../../domain/repositories/workout_repository.dart';
import '../local/datasources/workout_local_datasource.dart';
import '../remote/datasources/workout_remote_datasource.dart';

/// Implementación *Offline-First* de [WorkoutRepository] con cola Outbox transaccional (`RF-14`).
final class WorkoutRepositoryImpl implements WorkoutRepository {
  static const Duration _defaultTimeout = Duration(seconds: 6);

  final WorkoutLocalDataSource _localDataSource;
  final WorkoutRemoteDataSource _remoteDataSource;
  final Duration _timeout;

  const WorkoutRepositoryImpl({
    required WorkoutLocalDataSource localDataSource,
    required WorkoutRemoteDataSource remoteDataSource,
    Duration timeout = _defaultTimeout,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _timeout = timeout;

  /// Lee la sesión activa persistida localmente.
  @override
  Future<WorkoutSession?> getActiveSession() {
    return _localDataSource.readActiveSession();
  }

  /// Guarda la sesión activa inmediatamente en disco/`IndexedDB`.
  @override
  Future<void> saveActiveSession(WorkoutSession session) {
    return _localDataSource.writeActiveSession(session);
  }

  /// Descarta la sesión activa local sin enviar datos al servidor (`RF-08`).
  @override
  Future<void> clearActiveSession() {
    return _localDataSource.clearActiveSession();
  }

  /// Encola el entrenamiento finalizado en la Outbox, limpia la sesión activa e intenta sincronizar.
  @override
  Future<void> finishAndEnqueue(WorkoutSession session, {DateTime? now}) async {
    final finishedAt = (now ?? DateTime.now()).toUtc();
    final entry = OutboxEntry(
      id: session.localId,
      payload: session.toSyncPayload(finishedAt: finishedAt),
      createdAt: finishedAt,
    );

    await _localDataSource.enqueueOutbox(entry);
    await _localDataSource.clearActiveSession();

    // Intento inmediato best-effort; si falla por red, permanece seguro en Outbox.
    await flushOutbox();
  }

  /// Retorna la cantidad actual de ítems pendientes de sincronización en Outbox.
  @override
  Future<int> getPendingOutboxCount() async {
    final entries = await _localDataSource.readOutboxEntries();
    return entries.length;
  }

  /// Sincroniza secuencialmente los ítems de la Outbox; descarta payloads rechazados por validación permanente (`22023`) y detiene en errores transitorios.
  @override
  Future<int> flushOutbox() async {
    final entries = await _localDataSource.readOutboxEntries();
    var synced = 0;

    for (final entry in entries) {
      try {
        final idSesion = await _remoteDataSource
            .syncWorkout(entry.payload)
            .timeout(_timeout);
        if (idSesion != null) {
          await _localDataSource.removeOutboxEntry(entry.id);
          synced++;
        }
      } on PostgrestException catch (e) {
        if (e.code == '22023') {
          // Error permanente de validación de datos: se descarta para no bloquear la cola.
          await _localDataSource.removeOutboxEntry(entry.id);
          continue;
        }
        break;
      } catch (_) {
        // Detiene el barrido ante caída de red; el ítem queda intacto para el próximo reintento.
        break;
      }
    }

    return synced;
  }

  /// Obtiene el catálogo de ejercicios en red y lo cachea; si no hay red, retorna el cacheado.
  @override
  Future<List<CatalogExercise>> getExerciseCatalog() async {
    try {
      final remote = await _remoteDataSource
          .fetchExerciseCatalog()
          .timeout(_timeout);
      if (remote.isNotEmpty) {
        await _localDataSource.writeExerciseCatalog(remote);
      }
      return remote;
    } catch (_) {
      return _localDataSource.readExerciseCatalog();
    }
  }
}
