import 'package:hive_ce/hive.dart';

import '../../../domain/entities/progress_entities.dart';

/// Instantánea cacheada del historial de series con marca temporal UTC.
final class ProgressCachedSnapshot {
  final List<RecordedSetEntry> entries;
  final DateTime cachedAt;

  const ProgressCachedSnapshot({required this.entries, required this.cachedAt});
}

/// Contrato de persistencia local en `Hive` para el historial de progreso (`RNF-01` / `RNF-02`).
abstract interface class ProgressLocalDataSource {
  /// Lee el historial de series cacheado para [idAlumno], o `null` si no existe.
  Future<ProgressCachedSnapshot?> readEntries(String idAlumno);

  /// Guarda las series registradas de [idAlumno] con marca temporal `cachedAt`.
  Future<void> writeEntries(
    String idAlumno,
    List<RecordedSetEntry> entries, {
    DateTime? now,
  });

  /// Borra toda la caché de progreso (p. ej. al cerrar sesión).
  Future<void> clearAll();
}

/// Implementación respaldada por `Hive` (`boxProgressCache`).
final class HiveProgressLocalDataSource implements ProgressLocalDataSource {
  final Box<dynamic> _box;

  const HiveProgressLocalDataSource(this._box);

  /// Clave aislada por alumno dentro de `boxProgressCache`.
  static String _keyFor(String idAlumno) => 'progress_$idAlumno';

  /// Recupera y deserializa el historial de [idAlumno] desde `Hive`.
  @override
  Future<ProgressCachedSnapshot?> readEntries(String idAlumno) async {
    final dynamic raw = _box.get(_keyFor(idAlumno));
    if (raw is! Map) return null;

    final cachedAtIso = raw['cached_at']?.toString() ?? '';
    final cachedAt = DateTime.tryParse(cachedAtIso)?.toUtc();
    final rawList = raw['entries'];
    if (cachedAt == null || rawList is! List) return null;

    final entries = rawList
        .whereType<Map>()
        .map((m) => RecordedSetEntry.fromMap(Map<String, dynamic>.from(m)))
        .toList(growable: false);

    return ProgressCachedSnapshot(entries: entries, cachedAt: cachedAt);
  }

  /// Persiste el snapshot JSON en `Hive` en $\leq 10\text{ms}$.
  @override
  Future<void> writeEntries(
    String idAlumno,
    List<RecordedSetEntry> entries, {
    DateTime? now,
  }) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    await _box.put(_keyFor(idAlumno), <String, dynamic>{
      'cached_at': timestamp.toIso8601String(),
      'entries': entries.map((e) => e.toMap()).toList(growable: false),
    });
  }

  /// Limpia todas las entradas de la caja local de progreso.
  @override
  Future<void> clearAll() async {
    await _box.clear();
  }
}
