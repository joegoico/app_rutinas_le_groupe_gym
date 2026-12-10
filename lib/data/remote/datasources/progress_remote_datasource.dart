import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../core/errors/routines_failure.dart';
import '../../../domain/entities/progress_entities.dart';

/// Contrato de fuente remota para consultar `"Series_Registro"` bajo RLS nativo (`RNF-05`).
abstract interface class ProgressRemoteDataSource {
  /// Consulta todas las series registradas del alumno autenticado vía PostgREST + RLS.
  Future<List<RecordedSetEntry>> fetchRecordedSets();
}

/// Firma inyectable para pruebas unitarias deterministas de PostgREST.
typedef PostgrestFetchRecordedSets =
    Future<List<Map<String, dynamic>>> Function();

/// Implementación sobre [SupabaseClient] sin `SECURITY DEFINER`, protegida por RLS.
final class SupabaseProgressRemoteDataSource
    implements ProgressRemoteDataSource {
  static const String _selectQuery = '''
    id_serie,
    id_sesion,
    id_ejercicio,
    numero_serie,
    peso_kg,
    repeticiones,
    created_at,
    Ejercicios(nombre),
    Sesiones_Entrenamiento(fecha_inicio)
  ''';

  final PostgrestFetchRecordedSets _query;

  /// Constructor estándar conectado a [SupabaseClient].
  SupabaseProgressRemoteDataSource(SupabaseClient client)
    : _query = (() async {
        final rows = await client
            .from(SupabaseConstants.tableSeriesRegistro)
            .select(_selectQuery)
            .order('created_at', ascending: false)
            .order('numero_serie', ascending: true);
        return List<Map<String, dynamic>>.from(rows);
      });

  /// Constructor inyectable para pruebas unitarias sin tráfico de red real.
  const SupabaseProgressRemoteDataSource.custom({
    required PostgrestFetchRecordedSets query,
  }) : _query = query;

  /// Consulta `"Series_Registro"` con join a `"Ejercicios"` y `"Sesiones_Entrenamiento"`.
  @override
  Future<List<RecordedSetEntry>> fetchRecordedSets() async {
    try {
      final rows = await _query();
      return rows
          .map((row) => RecordedSetEntry.fromMap(row))
          .toList(growable: false);
    } on PostgrestException catch (e) {
      final code = (e.code ?? '').toUpperCase();
      final msg = e.message.toLowerCase();
      if (code == 'PGRST301' ||
          code == 'PGRST302' ||
          code == '401' ||
          msg.contains('jwt') ||
          msg.contains('unauthorized')) {
        throw const RoutinesSessionExpiredFailure();
      }
      throw const RoutinesNetworkFailure();
    } catch (_) {
      throw const RoutinesNetworkFailure();
    }
  }
}
