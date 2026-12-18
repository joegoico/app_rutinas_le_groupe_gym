import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../remote/models/rutina_dtos.dart';

/// Instantánea tipada leída desde la caché local con su marca temporal de captura.
final class CachedSnapshot<T> {
  final T data;
  final DateTime cachedAt;

  const CachedSnapshot({required this.data, required this.cachedAt});
}

/// Contrato de persistencia local de solo lectura para rutinas, días y cargas (`RNF-01` / `RNF-02`).
abstract interface class RoutinesLocalDataSource {
  /// Lee la lista de rutinas cacheada para [idAlumno], o `null` si no existe o es inválida.
  Future<CachedSnapshot<List<RutinaDto>>?> readRoutines(String idAlumno);

  /// Guarda la lista de rutinas de [idAlumno] dentro de un envelope JSON fechado.
  Future<void> writeRoutines(
    String idAlumno,
    List<RutinaDto> routines, {
    DateTime? now,
  });

  /// Lee la estructura anidada cacheada de [idRutina] para [idAlumno].
  Future<CachedSnapshot<EstructuraRutinaDto>?> readStructure(
    String idAlumno,
    int idRutina,
  );

  /// Guarda la estructura anidada de una rutina en caché local.
  Future<void> writeStructure(
    String idAlumno,
    EstructuraRutinaDto structure, {
    DateTime? now,
  });

  /// Lee las últimas cargas cacheadas de los ejercicios de [idRutina].
  Future<CachedSnapshot<List<UltimaCargaDto>>?> readLastLoads(
    String idAlumno,
    int idRutina,
  );

  /// Guarda las últimas cargas de los ejercicios asociados a [idRutina].
  Future<void> writeLastLoads(
    String idAlumno,
    int idRutina,
    List<UltimaCargaDto> loads, {
    DateTime? now,
  });

  /// Actualiza en sitio el nombre de [idRutina] tanto en el listado como en la estructura cacheada.
  Future<void> updateRoutineName({
    required String idAlumno,
    required int idRutina,
    required String newName,
  });

  /// Elimina de caché la estructura, cargas y entrada del listado de [idRutina] para [idAlumno].
  Future<void> removeRoutineCache(String idAlumno, int idRutina);

  /// Purga claves huérfanas de estructura y cargas de [idAlumno] que no pertenezcan a [validRoutineIds].
  Future<void> pruneOrphanRoutines(String idAlumno, Set<int> validRoutineIds);

  /// Borra por completo la caja de caché (invocado al cerrar sesión por privacidad).
  Future<void> clearAll();
}

/// Implementación sobre `Hive` (`IndexedDB` en Web) serializando envelopes JSON como `String`
/// para evitar discrepancias de `Map<dynamic, dynamic>` entre plataformas.
final class HiveRoutinesLocalDataSource implements RoutinesLocalDataSource {
  final Box<dynamic> _box;

  const HiveRoutinesLocalDataSource(this._box);

  static String _routinesKey(String idAlumno) => 'rutinas:$idAlumno';
  static String _structureKey(String idAlumno, int idRutina) =>
      'estructura:$idAlumno:$idRutina';
  static String _loadsKey(String idAlumno, int idRutina) =>
      'cargas:$idAlumno:$idRutina';

  String _encodeEnvelope(Object data, DateTime? now) {
    final stamp = (now ?? DateTime.now()).toUtc().toIso8601String();
    return jsonEncode(<String, dynamic>{'cached_at': stamp, 'data': data});
  }

  Map<String, dynamic>? _decodeEnvelope(String key) {
    final dynamic raw = _box.get(key);
    if (raw is! String || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseCachedAt(Map<String, dynamic> envelope) {
    final raw = envelope['cached_at']?.toString();
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  /// Recupera la lista de rutinas del alumno en $\leq 10\text{ms}$ tolerando corrupción.
  @override
  Future<CachedSnapshot<List<RutinaDto>>?> readRoutines(String idAlumno) async {
    final env = _decodeEnvelope(_routinesKey(idAlumno));
    if (env == null) return null;
    final stamp = _parseCachedAt(env);
    final rawList = env['data'];
    if (stamp == null || rawList is! List) return null;

    try {
      final list = rawList
          .whereType<Map>()
          .map((m) => RutinaDto.fromJson(Map<String, dynamic>.from(m)))
          .toList(growable: false);
      return CachedSnapshot<List<RutinaDto>>(data: list, cachedAt: stamp);
    } catch (_) {
      return null;
    }
  }

  /// Persiste la lista de rutinas serializada en JSON.
  @override
  Future<void> writeRoutines(
    String idAlumno,
    List<RutinaDto> routines, {
    DateTime? now,
  }) async {
    final payload = routines.map((r) => r.toJson()).toList(growable: false);
    await _box.put(_routinesKey(idAlumno), _encodeEnvelope(payload, now));
  }

  /// Recupera la estructura anidada de [idRutina] desde almacenamiento local.
  @override
  Future<CachedSnapshot<EstructuraRutinaDto>?> readStructure(
    String idAlumno,
    int idRutina,
  ) async {
    final env = _decodeEnvelope(_structureKey(idAlumno, idRutina));
    if (env == null) return null;
    final stamp = _parseCachedAt(env);
    final rawData = env['data'];
    if (stamp == null || rawData is! Map) return null;

    try {
      final dto = EstructuraRutinaDto.fromJson(
        Map<String, dynamic>.from(rawData),
      );
      return CachedSnapshot<EstructuraRutinaDto>(data: dto, cachedAt: stamp);
    } catch (_) {
      return null;
    }
  }

  /// Persiste la estructura completa de una rutina en caché local.
  @override
  Future<void> writeStructure(
    String idAlumno,
    EstructuraRutinaDto structure, {
    DateTime? now,
  }) async {
    await _box.put(
      _structureKey(idAlumno, structure.idRutina),
      _encodeEnvelope(structure.toJson(), now),
    );
  }

  /// Recupera las últimas cargas cacheadas de [idRutina].
  @override
  Future<CachedSnapshot<List<UltimaCargaDto>>?> readLastLoads(
    String idAlumno,
    int idRutina,
  ) async {
    final env = _decodeEnvelope(_loadsKey(idAlumno, idRutina));
    if (env == null) return null;
    final stamp = _parseCachedAt(env);
    final rawList = env['data'];
    if (stamp == null || rawList is! List) return null;

    try {
      final list = rawList
          .whereType<Map>()
          .map((m) => UltimaCargaDto.fromJson(Map<String, dynamic>.from(m)))
          .toList(growable: false);
      return CachedSnapshot<List<UltimaCargaDto>>(data: list, cachedAt: stamp);
    } catch (_) {
      return null;
    }
  }

  /// Persiste las últimas cargas asociadas a los ejercicios de [idRutina].
  @override
  Future<void> writeLastLoads(
    String idAlumno,
    int idRutina,
    List<UltimaCargaDto> loads, {
    DateTime? now,
  }) async {
    final payload = loads.map((l) => l.toJson()).toList(growable: false);
    await _box.put(
      _loadsKey(idAlumno, idRutina),
      _encodeEnvelope(payload, now),
    );
  }

  /// Sincroniza el nuevo nombre en las entradas cacheadas de listado y estructura.
  @override
  Future<void> updateRoutineName({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async {
    final existingRoutines = await readRoutines(idAlumno);
    if (existingRoutines != null) {
      final updatedList = existingRoutines.data
          .map(
            (r) => r.idRutina == idRutina
                ? RutinaDto(
                    idRutina: r.idRutina,
                    nombreRutina: newName,
                    fechaCreacionIso: r.fechaCreacionIso,
                    totalDias: r.totalDias,
                  )
                : r,
          )
          .toList(growable: false);
      await writeRoutines(
        idAlumno,
        updatedList,
        now: existingRoutines.cachedAt,
      );
    }

    final existingStructure = await readStructure(idAlumno, idRutina);
    if (existingStructure != null) {
      final updatedStructure = EstructuraRutinaDto(
        idRutina: existingStructure.data.idRutina,
        nombreRutina: newName,
        dias: existingStructure.data.dias,
      );
      await writeStructure(
        idAlumno,
        updatedStructure,
        now: existingStructure.cachedAt,
      );
    }
  }

  /// Elimina estructura, cargas y referencia en el listado de [idRutina] para [idAlumno].
  @override
  Future<void> removeRoutineCache(String idAlumno, int idRutina) async {
    await _box.delete(_structureKey(idAlumno, idRutina));
    await _box.delete(_loadsKey(idAlumno, idRutina));

    final existingRoutines = await readRoutines(idAlumno);
    if (existingRoutines != null) {
      final filtered = existingRoutines.data
          .where((r) => r.idRutina != idRutina)
          .toList(growable: false);
      if (filtered.length != existingRoutines.data.length) {
        await writeRoutines(
          idAlumno,
          filtered,
          now: existingRoutines.cachedAt,
        );
      }
    }
  }

  /// Purga claves huérfanas `estructura:<idAlumno>:<id>` y `cargas:<idAlumno>:<id>` ausentes en [validRoutineIds].
  @override
  Future<void> pruneOrphanRoutines(
    String idAlumno,
    Set<int> validRoutineIds,
  ) async {
    final structPrefix = 'estructura:$idAlumno:';
    final loadsPrefix = 'cargas:$idAlumno:';
    final keysToDelete = <dynamic>[];

    for (final key in _box.keys) {
      if (key is! String) continue;
      String? suffix;
      if (key.startsWith(structPrefix)) {
        suffix = key.substring(structPrefix.length);
      } else if (key.startsWith(loadsPrefix)) {
        suffix = key.substring(loadsPrefix.length);
      }
      if (suffix == null) continue;
      final idRutina = int.tryParse(suffix);
      if (idRutina != null && !validRoutineIds.contains(idRutina)) {
        keysToDelete.add(key);
      }
    }

    if (keysToDelete.isNotEmpty) {
      await _box.deleteAll(keysToDelete);
    }
  }

  /// Vacía íntegramente todas las entradas cacheadas en la caja local.
  @override
  Future<void> clearAll() async {
    await _box.clear();
  }
}
