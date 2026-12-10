import '../entities/catalog_result.dart';
import '../entities/rutina_entities.dart';

/// Contrato de dominio para consulta *Offline-First* y renombrado de rutinas
/// asignadas al alumno (`RF-02`, `RF-04`, `RF-06`, `RF-07`, `RNF-01`).
abstract interface class RoutinesRepository {
  /// Obtiene las rutinas activas (`es_borrador = false`) del alumno priorizando red
  /// con timeout corto y respaldo inmediato en caché local.
  Future<CatalogResult<List<Rutina>>> getRoutines(String idAlumno);

  /// Obtiene la estructura anidada completa (días publicados, bloques y ejercicios)
  /// de [idRutina] con estrategia *network-first + local fallback*.
  Future<CatalogResult<RutinaEstructura>> getRoutineStructure(
    String idAlumno,
    int idRutina,
  );

  /// Obtiene las últimas cargas registradas (`Map<idEjercicio, UltimaCarga>`)
  /// para los ejercicios de [idRutina] usando [exerciseIds] y caché local.
  Future<CatalogResult<Map<int, UltimaCarga>>> getLastLoads({
    required String idAlumno,
    required int idRutina,
    required List<int> exerciseIds,
  });

  /// Renombra `"Rutinas"."nombre_rutina"` en línea (requiere conexión en Incremento 2)
  /// y sincroniza de inmediato la caché local de listado y estructura.
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  });

  /// Precarga silenciosamente en segundo plano la estructura y últimas cargas
  /// de todas las [routines] del socio para garantizar disponibilidad offline en sala.
  Future<void> prefetchAll({
    required String idAlumno,
    required List<Rutina> routines,
  });

  /// Elimina toda la caché de rutinas almacenada localmente (invocado en `logout`).
  Future<void> clearCache();
}
