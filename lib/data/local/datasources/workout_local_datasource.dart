import 'package:hive_ce/hive.dart';

import '../../../domain/entities/workout_entities.dart';

/// Contrato de persistencia local inmediata para sesión activa, Outbox y catálogo de ejercicios.
abstract interface class WorkoutLocalDataSource {
  /// Lee la sesión activa almacenada en `boxActiveWorkout`.
  Future<WorkoutSession?> readActiveSession();

  /// Persiste [session] inmediatamente en `boxActiveWorkout` ($\leq 10\text{ms}$).
  Future<void> writeActiveSession(WorkoutSession session);

  /// Elimina la sesión activa de `boxActiveWorkout`.
  Future<void> clearActiveSession();

  /// Agrega [entry] a la cola `boxSyncOutbox`.
  Future<void> enqueueOutbox(OutboxEntry entry);

  /// Lista todos los ítems pendientes de `boxSyncOutbox` ordenados por `createdAt`.
  Future<List<OutboxEntry>> readOutboxEntries();

  /// Elimina un ítem sincronizado de `boxSyncOutbox` por su [id].
  Future<void> removeOutboxEntry(String id);

  /// Lee el catálogo de ejercicios cacheado para sustitución temporal offline.
  Future<List<CatalogExercise>> readExerciseCatalog();

  /// Guarda el catálogo de ejercicios en caché local.
  Future<void> writeExerciseCatalog(List<CatalogExercise> exercises);

  /// Lee el estado persistido del temporizador de descanso (`ends_at` y `preset_seconds`).
  Future<({DateTime? endsAt, int presetSeconds})?> readRestTimer();

  /// Persiste el estado del temporizador de descanso para sobrevivir al cierre de la app.
  Future<void> writeRestTimer({DateTime? endsAt, required int presetSeconds});
}

/// Implementación respaldada por `Hive` (`IndexedDB` en Web / archivos binarios en móvil).
final class HiveWorkoutLocalDataSource implements WorkoutLocalDataSource {
  static const String _activeSessionKey = 'current_active_workout';
  static const String _catalogKey = 'cached_exercise_catalog';
  static const String _restTimerKey = 'current_rest_timer';

  final Box<dynamic> _activeWorkoutBox;
  final Box<dynamic> _outboxBox;

  const HiveWorkoutLocalDataSource({
    required Box<dynamic> activeWorkoutBox,
    required Box<dynamic> outboxBox,
  }) : _activeWorkoutBox = activeWorkoutBox,
       _outboxBox = outboxBox;

  /// Recupera la sesión activa desde `boxActiveWorkout` o retorna `null` si no existe.
  @override
  Future<WorkoutSession?> readActiveSession() async {
    final dynamic raw = _activeWorkoutBox.get(_activeSessionKey);
    if (raw is! Map) return null;
    try {
      return WorkoutSession.fromMap(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  /// Persiste la sesión activa en `boxActiveWorkout`.
  @override
  Future<void> writeActiveSession(WorkoutSession session) async {
    await _activeWorkoutBox.put(_activeSessionKey, session.toMap());
  }

  /// Borra la sesión activa de `boxActiveWorkout`.
  @override
  Future<void> clearActiveSession() async {
    await _activeWorkoutBox.delete(_activeSessionKey);
  }

  /// Inserta una entrada en `boxSyncOutbox` indexada por su UUID local.
  @override
  Future<void> enqueueOutbox(OutboxEntry entry) async {
    await _outboxBox.put(entry.id, entry.toMap());
  }

  /// Lee todas las entradas pendientes en `boxSyncOutbox` en orden cronológico ascendente.
  @override
  Future<List<OutboxEntry>> readOutboxEntries() async {
    final entries = <OutboxEntry>[];
    for (final dynamic value in _outboxBox.values) {
      if (value is Map) {
        try {
          entries.add(OutboxEntry.fromMap(Map<String, dynamic>.from(value)));
        } catch (_) {
          // Ignora registros corruptos sin frenar la cola.
        }
      }
    }
    entries.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return entries;
  }

  /// Elimina una entrada ya sincronizada de `boxSyncOutbox`.
  @override
  Future<void> removeOutboxEntry(String id) async {
    await _outboxBox.delete(id);
  }

  /// Lee el catálogo de ejercicios previamente cacheado en `boxActiveWorkout`.
  @override
  Future<List<CatalogExercise>> readExerciseCatalog() async {
    final dynamic raw = _activeWorkoutBox.get(_catalogKey);
    if (raw is! List) return const <CatalogExercise>[];
    return raw
        .whereType<Map>()
        .map((m) => CatalogExercise.fromMap(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  /// Almacena el catálogo de ejercicios en `boxActiveWorkout` para uso offline.
  @override
  Future<void> writeExerciseCatalog(List<CatalogExercise> exercises) async {
    await _activeWorkoutBox.put(
      _catalogKey,
      exercises.map((e) => e.toMap()).toList(growable: false),
    );
  }

  /// Recupera el temporizador de descanso persistido en `boxActiveWorkout`.
  @override
  Future<({DateTime? endsAt, int presetSeconds})?> readRestTimer() async {
    final dynamic raw = _activeWorkoutBox.get(_restTimerKey);
    if (raw is! Map) return null;
    final preset = (raw['preset_seconds'] as num?)?.toInt() ?? 90;
    final endsAtRaw = raw['ends_at']?.toString();
    final endsAt = (endsAtRaw != null && endsAtRaw.isNotEmpty)
        ? DateTime.tryParse(endsAtRaw)?.toUtc()
        : null;
    return (endsAt: endsAt, presetSeconds: preset);
  }

  /// Guarda o limpia el `ends_at` del temporizador de descanso en `boxActiveWorkout`.
  @override
  Future<void> writeRestTimer({
    DateTime? endsAt,
    required int presetSeconds,
  }) async {
    await _activeWorkoutBox.put(_restTimerKey, <String, dynamic>{
      'preset_seconds': presetSeconds,
      'ends_at': endsAt?.toUtc().toIso8601String(),
    });
  }
}
