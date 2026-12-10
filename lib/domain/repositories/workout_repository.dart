import '../entities/workout_entities.dart';

/// Contrato de repositorio *Offline-First* para sesiones activas y cola Outbox (`RF-08`..`RF-14`).
abstract interface class WorkoutRepository {
  /// Lee la sesión activa guardada localmente en `Hive` (o `null` si no hay ninguna).
  Future<WorkoutSession?> getActiveSession();

  /// Persiste la sesión activa en almacenamiento local en $\leq 10\text{ms}$ (`RNF-02`).
  Future<void> saveActiveSession(WorkoutSession session);

  /// Elimina la sesión activa local sin sincronizar (p. ej. al cancelar entrenamiento).
  Future<void> clearActiveSession();

  /// Finaliza [session]: encola el payload en Outbox, borra la sesión activa y
  /// dispara un intento inmediato de sincronización best-effort (`RF-14`).
  Future<void> finishAndEnqueue(WorkoutSession session, {DateTime? now});

  /// Retorna la cantidad de entrenamientos pendientes en la cola Outbox local.
  Future<int> getPendingOutboxCount();

  /// Procesa secuencialmente los ítems pendientes de la Outbox contra `sincronizar_entrenamiento`.
  ///
  /// Retorna la cantidad de sesiones sincronizadas exitosamente en este ciclo.
  Future<int> flushOutbox();

  /// Obtiene el catálogo de ejercicios para sustitución temporal (`RF-11`),
  /// usando PostgREST + caché local offline.
  Future<List<CatalogExercise>> getExerciseCatalog();
}
