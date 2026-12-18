import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../core/errors/routines_failure.dart';
import '../models/rutina_dtos.dart';

/// Contrato de fuente remota para consultar y renombrar rutinas vía PostgREST + RLS nativo.
abstract interface class RoutinesRemoteDataSource {
  /// Consulta `"Rutinas"` visibles (al menos 1 día con `publicado = true`) y cuenta sus días publicados.
  Future<List<RutinaDto>> fetchRoutines(String idAlumno);

  /// Consulta la estructura anidada de `"Rutinas"` -> `"Dias_Rutina"` -> `"Bloques_Rutina"` -> `"Rutina_Ejercicios"`.
  ///
  /// Lanza [RoutineNotFoundFailure] si la consulta retorna `null`.
  Future<EstructuraRutinaDto> fetchRoutineStructure(
    String idAlumno,
    int idRutina,
  );

  /// Consulta `"Series_Registro"` para obtener la última carga por cada ejercicio en [exerciseIds].
  Future<List<UltimaCargaDto>> fetchLastLoads(
    String idAlumno,
    List<int> exerciseIds,
  );

  /// Actualiza `"Rutinas"."nombre_rutina"` protegido por política RLS `UPDATE`.
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  });
}

/// Firma de consulta inyectable para pruebas unitarias deterministas de PostgREST.
typedef PostgrestFetchRoutines = Future<List<Map<String, dynamic>>> Function();

/// Firma de consulta inyectable para estructura anidada de una rutina.
typedef PostgrestFetchStructure =
    Future<Map<String, dynamic>?> Function(int idRutina);

/// Firma de consulta inyectable para historial reciente en `"Series_Registro"`.
typedef PostgrestFetchLastLoads =
    Future<List<Map<String, dynamic>>> Function(List<int> exerciseIds);

/// Firma de actualización inyectable para renombrar `"Rutinas"."nombre_rutina"`.
typedef PostgrestRenameRoutine =
    Future<Map<String, dynamic>?> Function(int idRutina, String newName);

/// Implementación conectada a `SupabaseClient` usando PostgREST estándar + RLS nativo (`RNF-05`).
final class SupabaseRoutinesRemoteDataSource
    implements RoutinesRemoteDataSource {
  static const String _routinesSelect =
      'id_rutina, nombre_rutina, fecha_creacion, Dias_Rutina(id_dia, publicado)';

  static const String _structureSelect = '''
    id_rutina,
    nombre_rutina,
    Dias_Rutina(
      id_dia,
      id_rutina,
      nombre_dia,
      orden,
      publicado,
      Bloques_Rutina(
        id_bloque,
        id_dia,
        nombre,
        orden,
        Rutina_Ejercicios(
          id_detalle,
          series,
          repeticiones,
          observaciones,
          orden,
          Ejercicios(
            id_ejercicio,
            nombre,
            equipamiento,
            Rel_Ejercicio_Categoria(
              Categorias_Ejercicio(
                id_categoria,
                nombre,
                tipo
              )
            )
          )
        )
      )
    )
  ''';

  final PostgrestFetchRoutines _fetchRoutinesQuery;
  final PostgrestFetchStructure _fetchStructureQuery;
  final PostgrestFetchLastLoads _fetchLastLoadsQuery;
  final PostgrestRenameRoutine _renameRoutineQuery;

  /// Constructor estándar respaldado por una instancia de [SupabaseClient] con Custom JWT.
  SupabaseRoutinesRemoteDataSource(SupabaseClient client)
    : _fetchRoutinesQuery = (() async {
        final rows = await client
            .from(SupabaseConstants.tableRutinas)
            .select(_routinesSelect)
            .order('fecha_creacion', ascending: false)
            .order('id_rutina', ascending: false);
        return List<Map<String, dynamic>>.from(rows);
      }),
      _fetchStructureQuery = ((idRutina) async {
        final row = await client
            .from(SupabaseConstants.tableRutinas)
            .select(_structureSelect)
            .eq('id_rutina', idRutina)
            .maybeSingle();
        return row == null ? null : Map<String, dynamic>.from(row);
      }),
      _fetchLastLoadsQuery = ((exerciseIds) async {
        final rows = await client
            .from(SupabaseConstants.tableSeriesRegistro)
            .select('id_ejercicio, peso_kg, repeticiones, numero_serie, created_at')
            .inFilter('id_ejercicio', exerciseIds)
            .order('created_at', ascending: false)
            .order('numero_serie', ascending: false);
        return List<Map<String, dynamic>>.from(rows);
      }),
      _renameRoutineQuery = ((idRutina, newName) async {
        final updated = await client
            .from(SupabaseConstants.tableRutinas)
            .update({'nombre_rutina': newName})
            .eq('id_rutina', idRutina)
            .select('nombre_rutina')
            .maybeSingle();
        return updated == null ? null : Map<String, dynamic>.from(updated);
      });

  /// Constructor inyectable para pruebas unitarias deterministas sin tráfico de red.
  const SupabaseRoutinesRemoteDataSource.custom({
    required PostgrestFetchRoutines fetchRoutinesQuery,
    required PostgrestFetchStructure fetchStructureQuery,
    required PostgrestFetchLastLoads fetchLastLoadsQuery,
    required PostgrestRenameRoutine renameRoutineQuery,
  }) : _fetchRoutinesQuery = fetchRoutinesQuery,
       _fetchStructureQuery = fetchStructureQuery,
       _fetchLastLoadsQuery = fetchLastLoadsQuery,
       _renameRoutineQuery = renameRoutineQuery;

  /// Determina si una excepción de PostgREST corresponde a un JWT expirado o `401`.
  static bool _isUnauthorizedError(Object error) {
    if (error is PostgrestException) {
      final code = (error.code ?? '').toUpperCase();
      final msg = error.message.toLowerCase();
      return code == 'PGRST301' ||
          code == 'PGRST302' ||
          code == '401' ||
          msg.contains('jwt') ||
          msg.contains('unauthorized');
    }
    return false;
  }

  /// Obtiene las rutinas visibles (con al menos 1 día publicado) filtradas por RLS.
  @override
  Future<List<RutinaDto>> fetchRoutines(String idAlumno) async {
    try {
      final rows = await _fetchRoutinesQuery();
      final result = <RutinaDto>[];
      for (final row in rows) {
        final diasRaw = row['Dias_Rutina'];
        final totalDias = diasRaw is List
            ? diasRaw.where((d) => d is Map && d['publicado'] != false).length
            : (row['total_dias'] as num?)?.toInt() ?? 0;

        if (totalDias <= 0) continue;

        result.add(
          RutinaDto.fromJson(<String, dynamic>{
            'id_rutina': row['id_rutina'],
            'nombre_rutina': row['nombre_rutina'],
            'fecha_creacion': row['fecha_creacion'],
            'total_dias': totalDias,
          }),
        );
      }
      return List<RutinaDto>.unmodifiable(result);
    } on RoutinesFailure {
      rethrow;
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        throw const RoutinesSessionExpiredFailure();
      }
      throw const RoutinesNetworkFailure();
    }
  }

  /// Obtiene el árbol completo de días publicados, bloques y ejercicios de [idRutina].
  ///
  /// Lanza [RoutineNotFoundFailure] si la rutina no existe o no tiene días publicados.
  @override
  Future<EstructuraRutinaDto> fetchRoutineStructure(
    String idAlumno,
    int idRutina,
  ) async {
    try {
      final row = await _fetchStructureQuery(idRutina);
      if (row == null) {
        throw const RoutineNotFoundFailure();
      }
      final structure = _parseNestedStructure(row);
      if (structure.dias.isEmpty) {
        throw const RoutineNotFoundFailure();
      }
      return structure;
    } on RoutinesFailure {
      rethrow;
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        throw const RoutinesSessionExpiredFailure();
      }
      throw const RoutinesNetworkFailure();
    }
  }

  /// Obtiene la última carga registrada por ejercicio consultando `"Series_Registro"`.
  @override
  Future<List<UltimaCargaDto>> fetchLastLoads(
    String idAlumno,
    List<int> exerciseIds,
  ) async {
    if (exerciseIds.isEmpty) return const <UltimaCargaDto>[];

    try {
      final rows = await _fetchLastLoadsQuery(exerciseIds);
      final latestByExercise = <int, UltimaCargaDto>{};

      for (final row in rows) {
        final idEjercicio = (row['id_ejercicio'] as num?)?.toInt();
        if (idEjercicio == null || latestByExercise.containsKey(idEjercicio)) {
          continue;
        }
        latestByExercise[idEjercicio] = UltimaCargaDto.fromJson(
          <String, dynamic>{
            'id_ejercicio': idEjercicio,
            'ultimo_peso_kg': row['peso_kg'] ?? row['ultimo_peso_kg'],
            'ultimas_repeticiones':
                row['repeticiones'] ?? row['ultimas_repeticiones'],
            'fecha_registro': row['created_at'] ?? row['fecha_registro'],
          },
        );
      }

      return latestByExercise.values.toList(growable: false);
    } on RoutinesFailure {
      rethrow;
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        throw const RoutinesSessionExpiredFailure();
      }
      throw const RoutinesNetworkFailure();
    }
  }

  /// Actualiza `"Rutinas"."nombre_rutina"` directamente vía PostgREST + RLS.
  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    try {
      final updated = await _renameRoutineQuery(idRutina, trimmed);
      if (updated == null) {
        throw const RoutineNotFoundFailure();
      }
      final saved = updated['nombre_rutina']?.toString().trim() ?? '';
      return saved.isEmpty ? trimmed : saved;
    } on PostgrestException catch (e) {
      if (_isUnauthorizedError(e)) {
        throw const RoutinesSessionExpiredFailure();
      }
      if (e.code == '42501') {
        throw const RoutineNotFoundFailure();
      }
      if (e.code == '22023' || e.code == '23514') {
        throw const InvalidRoutineNameFailure();
      }
      throw const RoutinesNetworkFailure();
    } on RoutinesFailure {
      rethrow;
    } catch (_) {
      throw const RoutinesNetworkFailure();
    }
  }

  /// Transforma y ordena la respuesta anidada de PostgREST en [EstructuraRutinaDto].
  static EstructuraRutinaDto _parseNestedStructure(Map<String, dynamic> row) {
    final diasRaw = row['Dias_Rutina'];
    final diasMaps = diasRaw is List
        ? diasRaw
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .where((d) => d['publicado'] != false)
              .toList()
        : <Map<String, dynamic>>[];

    diasMaps.sort((a, b) {
      final byOrder = _asInt(a['orden']).compareTo(_asInt(b['orden']));
      return byOrder != 0
          ? byOrder
          : _asInt(a['id_dia']).compareTo(_asInt(b['id_dia']));
    });

    final diasJson = diasMaps.map((dia) {
      final bloquesRaw = dia['Bloques_Rutina'];
      final bloquesMaps = bloquesRaw is List
          ? bloquesRaw
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList()
          : <Map<String, dynamic>>[];

      bloquesMaps.sort((a, b) {
        final byOrder = _asInt(a['orden']).compareTo(_asInt(b['orden']));
        return byOrder != 0
            ? byOrder
            : _asInt(a['id_bloque']).compareTo(_asInt(b['id_bloque']));
      });

      final bloquesJson = bloquesMaps.map((bloque) {
        final ejerciciosRaw = bloque['Rutina_Ejercicios'];
        final ejerciciosMaps = ejerciciosRaw is List
            ? ejerciciosRaw
                  .whereType<Map>()
                  .map((m) => Map<String, dynamic>.from(m))
                  .toList()
            : <Map<String, dynamic>>[];

        ejerciciosMaps.sort((a, b) {
          final byOrder = _asInt(a['orden']).compareTo(_asInt(b['orden']));
          return byOrder != 0
              ? byOrder
              : _asInt(a['id_detalle']).compareTo(_asInt(b['id_detalle']));
        });

        final ejerciciosJson = ejerciciosMaps.map((re) {
          final ejRaw = re['Ejercicios'];
          final ej = ejRaw is Map
              ? Map<String, dynamic>.from(ejRaw)
              : const <String, dynamic>{};

          return <String, dynamic>{
            'id_detalle': re['id_detalle'],
            'id_ejercicio': ej['id_ejercicio'],
            'nombre': ej['nombre'] ?? '',
            'grupo_muscular': _extractGrupoMuscular(ej['Rel_Ejercicio_Categoria']),
            'equipamiento': _trimOrNull(ej['equipamiento']),
            'series': re['series'],
            'repeticiones': re['repeticiones'],
            'observaciones': _trimOrNull(re['observaciones']),
            'orden': re['orden'],
          };
        }).toList(growable: false);

        return <String, dynamic>{
          'id_bloque': bloque['id_bloque'],
          'id_dia': bloque['id_dia'],
          'nombre': bloque['nombre'],
          'orden': bloque['orden'],
          'ejercicios': ejerciciosJson,
        };
      }).toList(growable: false);

      return <String, dynamic>{
        'id_dia': dia['id_dia'],
        'id_rutina': dia['id_rutina'],
        'nombre_dia': dia['nombre_dia'],
        'orden': dia['orden'],
        'bloques': bloquesJson,
      };
    }).toList(growable: false);

    return EstructuraRutinaDto.fromJson(<String, dynamic>{
      'id_rutina': row['id_rutina'],
      'nombre_rutina': row['nombre_rutina'],
      'dias': diasJson,
    });
  }

  /// Extrae el primer nombre de categoría con `tipo == 'grupo_muscular'` ordenado por `id_categoria`.
  static String? _extractGrupoMuscular(dynamic relList) {
    if (relList is! List) return null;
    final candidates = <Map<String, dynamic>>[];
    for (final rel in relList) {
      if (rel is! Map) continue;
      final cat = rel['Categorias_Ejercicio'];
      if (cat is Map && cat['tipo']?.toString() == 'grupo_muscular') {
        candidates.add(Map<String, dynamic>.from(cat));
      }
    }
    if (candidates.isEmpty) return null;
    candidates.sort(
      (a, b) => _asInt(a['id_categoria']).compareTo(_asInt(b['id_categoria'])),
    );
    return _trimOrNull(candidates.first['nombre']);
  }

  /// Convierte un valor dinámico numérico a entero con valor por defecto `0`.
  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Recorta espacios en blanco o retorna `null` si la cadena resulta vacía.
  static String? _trimOrNull(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
