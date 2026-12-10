/// Identificadores exactos del esquema PostgreSQL / Supabase de Le Groupe Gym.
///
/// Respeta estrictamente el casing PascalCase de las tablas existentes (CON-01)
/// y las firmas de las funciones RPC definidas en `supabase/migrations/`.
abstract final class SupabaseConstants {
  // ---------------------------------------------------------------------------
  // Tablas (PascalCase en PostgreSQL)
  // ---------------------------------------------------------------------------
  static const String tableAlumno = 'Alumno';
  static const String tableRutinas = 'Rutinas';
  static const String tableDiasRutina = 'Dias_Rutina';
  static const String tableBloquesRutina = 'Bloques_Rutina';
  static const String tableRutinaEjercicios = 'Rutina_Ejercicios';
  static const String tableEjercicios = 'Ejercicios';
  static const String tableCategoriasEjercicio = 'Categorias_Ejercicio';
  static const String tableRelEjercicioCategoria = 'Rel_Ejercicio_Categoria';
  static const String tableSesionesEntrenamiento = 'Sesiones_Entrenamiento';
  static const String tableSeriesRegistro = 'Series_Registro';
  static const String tableSolicitudesCambioEjercicio =
      'Solicitudes_Cambio_Ejercicio';

  // ---------------------------------------------------------------------------
  // Vistas Analíticas
  // ---------------------------------------------------------------------------
  static const String viewProgreso1Rm = 'v_progreso_1rm';

  // ---------------------------------------------------------------------------
  // Edge Functions y Funciones RPC
  // ---------------------------------------------------------------------------
  /// Edge Function `auth-alumno`: valida email en `"Alumno"` y firma Custom JWT HS256.
  static const String edgeFunctionAuthAlumno = 'auth-alumno';

  /// `sincronizar_entrenamiento(p_payload jsonb)` (`SECURITY INVOKER`)
  /// Retorna: `bigint` (`id_sesion`)
  static const String rpcSincronizarEntrenamiento = 'sincronizar_entrenamiento';

  // ---------------------------------------------------------------------------
  // Cajas / Claves de Almacenamiento Local (Hive CE / IndexedDB)
  // ---------------------------------------------------------------------------
  static const String boxAuthSession = 'le_groupe_session';
  static const String boxActiveWorkout = 'le_groupe_active_workout';
  static const String boxSyncOutbox = 'le_groupe_sync_outbox';
  static const String boxRoutinesCache = 'le_groupe_routines_cache';
  static const String boxProgressCache = 'le_groupe_progress_cache';
}
