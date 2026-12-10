import '../entities/catalog_result.dart';
import '../entities/progress_entities.dart';

/// Contrato de repositorio *Offline-First* para el historial y evolución de cargas (`RF-16`).
abstract interface class ProgressRepository {
  /// Obtiene el progreso agrupado por ejercicio para [idAlumno],
  /// usando estrategia *network-first* con fallback a caché local `Hive`.
  Future<CatalogResult<List<ExerciseProgressSummary>>> getProgressHistory(
    String idAlumno,
  );

  /// Limpia toda la caché local de progreso almacenada en el dispositivo.
  Future<void> clearCache();
}
