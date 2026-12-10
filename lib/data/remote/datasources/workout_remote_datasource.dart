import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../domain/entities/workout_entities.dart';

/// Contrato de fuente remota para sincronizar entrenamientos y consultar el catálogo de ejercicios.
abstract interface class WorkoutRemoteDataSource {
  /// Invoca `public.sincronizar_entrenamiento(p_payload)` (`SECURITY INVOKER`)
  /// y retorna el `id_sesion` generado en PostgreSQL.
  Future<int?> syncWorkout(Map<String, dynamic> payload);

  /// Consulta `"Ejercicios"` vía PostgREST + RLS nativo para sustitución temporal (`RF-11`).
  Future<List<CatalogExercise>> fetchExerciseCatalog();
}

/// Firma inyectable para pruebas unitarias de `sincronizar_entrenamiento`.
typedef SyncWorkoutInvoker =
    Future<dynamic> Function(Map<String, dynamic> payload);

/// Firma inyectable para pruebas unitarias de consulta de catálogo de ejercicios.
typedef FetchCatalogInvoker = Future<List<Map<String, dynamic>>> Function();

/// Implementación sobre [SupabaseClient] autenticada con Custom JWT (`RNF-05`).
final class SupabaseWorkoutRemoteDataSource implements WorkoutRemoteDataSource {
  static const String _catalogSelect = '''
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
  ''';

  final SyncWorkoutInvoker _syncInvoker;
  final FetchCatalogInvoker _catalogInvoker;

  /// Constructor estándar conectado a [SupabaseClient].
  SupabaseWorkoutRemoteDataSource(SupabaseClient client)
    : _syncInvoker = ((payload) => client.rpc(
        SupabaseConstants.rpcSincronizarEntrenamiento,
        params: <String, dynamic>{'p_payload': payload},
      )),
      _catalogInvoker = (() async {
        final rows = await client
            .from(SupabaseConstants.tableEjercicios)
            .select(_catalogSelect)
            .order('nombre', ascending: true);
        return List<Map<String, dynamic>>.from(rows);
      });

  /// Constructor inyectable para pruebas unitarias sin tráfico de red real.
  const SupabaseWorkoutRemoteDataSource.custom({
    required SyncWorkoutInvoker syncInvoker,
    required FetchCatalogInvoker catalogInvoker,
  }) : _syncInvoker = syncInvoker,
       _catalogInvoker = catalogInvoker;

  /// Envía [payload] a `public.sincronizar_entrenamiento` y retorna el `id_sesion` creado.
  @override
  Future<int?> syncWorkout(Map<String, dynamic> payload) async {
    final dynamic result = await _syncInvoker(payload);
    if (result == null) return null;
    if (result is int) return result;
    if (result is num) return result.toInt();
    return int.tryParse(result.toString());
  }

  /// Obtiene el catálogo completo de ejercicios ordenado alfabéticamente.
  @override
  Future<List<CatalogExercise>> fetchExerciseCatalog() async {
    final rows = await _catalogInvoker();
    return rows.map((row) {
      final relList = row['Rel_Ejercicio_Categoria'];
      String? grupoMuscular;
      if (relList is List) {
        for (final rel in relList) {
          if (rel is Map) {
            final cat = rel['Categorias_Ejercicio'];
            if (cat is Map && cat['tipo']?.toString() == 'grupo_muscular') {
              final text = cat['nombre']?.toString().trim() ?? '';
              if (text.isNotEmpty) {
                grupoMuscular = text;
                break;
              }
            }
          }
        }
      }

      final equip = row['equipamiento']?.toString().trim() ?? '';
      return CatalogExercise(
        idEjercicio: (row['id_ejercicio'] as num).toInt(),
        nombre: row['nombre']?.toString() ?? '',
        equipamiento: equip.isEmpty ? null : equip,
        grupoMuscular: grupoMuscular,
      );
    }).toList(growable: false);
  }
}
