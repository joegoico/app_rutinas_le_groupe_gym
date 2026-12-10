/// Origen desde el cual se obtuvo un conjunto de datos del catálogo.
enum DataOrigin {
  /// Obtenido en vivo desde PostgreSQL / Supabase y persistido en caché local.
  remote,

  /// Servido desde almacenamiento local (`Hive` / `IndexedDB`) ante falta de red.
  cache,
}

/// Contenedor genérico que adjunta metadatos de origen y fecha de captura local
/// para que las pantallas informen al alumno si está navegando en modo sin señal.
final class CatalogResult<T> {
  /// Datos de dominio resultantes.
  final T data;

  /// Fuente efectiva que respondió la consulta (`remote` o `cache`).
  final DataOrigin origin;

  /// Marca temporal UTC de guardado en caché local (presente cuando `origin == cache`).
  final DateTime? cachedAt;

  const CatalogResult({
    required this.data,
    required this.origin,
    this.cachedAt,
  });

  /// Retorna `true` cuando los datos provienen de la caché offline local.
  bool get isFromCache => origin == DataOrigin.cache;
}
