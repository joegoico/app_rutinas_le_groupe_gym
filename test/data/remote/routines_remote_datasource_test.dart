import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/core/errors/routines_failure.dart';
import 'package:le_groupe_gym/data/remote/datasources/routines_remote_datasource.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const alumnoId = 'cb6a15ac-b2f5-431f-9ca3-b43770300f8a';

  SupabaseRoutinesRemoteDataSource buildRemote({
    PostgrestFetchRoutines? fetchRoutinesQuery,
    PostgrestFetchStructure? fetchStructureQuery,
    PostgrestFetchLastLoads? fetchLastLoadsQuery,
    PostgrestRenameRoutine? renameRoutineQuery,
  }) {
    return SupabaseRoutinesRemoteDataSource.custom(
      fetchRoutinesQuery: fetchRoutinesQuery ?? () async => const [],
      fetchStructureQuery: fetchStructureQuery ?? (_) async => null,
      fetchLastLoadsQuery: fetchLastLoadsQuery ?? (_) async => const [],
      renameRoutineQuery: renameRoutineQuery ?? (_, _) async => null,
    );
  }

  group('SupabaseRoutinesRemoteDataSource (PostgREST + RLS)', () {
    test('fetchRoutines cuenta solo días publicados de Dias_Rutina', () async {
      final remote = buildRemote(
        fetchRoutinesQuery: () async => [
          {
            'id_rutina': 262,
            'nombre_rutina': 'Ygritte',
            'fecha_creacion': '2026-11-17',
            'Dias_Rutina': [
              {'id_dia': 1, 'publicado': true},
              {'id_dia': 2, 'publicado': false},
              {'id_dia': 3, 'publicado': true},
            ],
          },
        ],
      );

      final list = await remote.fetchRoutines(alumnoId);

      expect(list, hasLength(1));
      expect(list.first.nombreRutina, 'Ygritte');
      expect(list.first.totalDias, 2);
    });

    test('fetchRoutines omite rutinas que tienen 0 días publicados', () async {
      final remote = buildRemote(
        fetchRoutinesQuery: () async => [
          {
            'id_rutina': 10,
            'nombre_rutina': 'Sin publicar',
            'fecha_creacion': '2026-12-18',
            'Dias_Rutina': [
              {'id_dia': 1, 'publicado': false},
            ],
          },
          {
            'id_rutina': 11,
            'nombre_rutina': 'Parcial visible',
            'fecha_creacion': '2026-12-18',
            'Dias_Rutina': [
              {'id_dia': 2, 'publicado': true},
              {'id_dia': 3, 'publicado': false},
            ],
          },
        ],
      );

      final list = await remote.fetchRoutines(alumnoId);

      expect(list, hasLength(1));
      expect(list.single.idRutina, 11);
      expect(list.single.totalDias, 1);
    });

    test('fetchRoutineStructure lanza RoutineNotFoundFailure si todos los días están desmarcados', () async {
      final remote = buildRemote(
        fetchStructureQuery: (idRutina) async => {
          'id_rutina': idRutina,
          'nombre_rutina': 'Sin días publicados',
          'Dias_Rutina': [
            {
              'id_dia': 1,
              'id_rutina': idRutina,
              'nombre_dia': 'Día 1',
              'orden': 0,
              'publicado': false,
              'Bloques_Rutina': [],
            },
          ],
        },
      );

      await expectLater(
        remote.fetchRoutineStructure(alumnoId, 10),
        throwsA(isA<RoutineNotFoundFailure>()),
      );
    });

    test('fetchRoutineStructure lanza RoutineNotFoundFailure si retorna null', () async {
      final remote = buildRemote(fetchStructureQuery: (_) async => null);

      await expectLater(
        remote.fetchRoutineStructure(alumnoId, 999),
        throwsA(isA<RoutineNotFoundFailure>()),
      );
    });

    test('fetchRoutineStructure ordena días, bloques y ejercicios y extrae grupo_muscular', () async {
      final remote = buildRemote(
        fetchStructureQuery: (idRutina) async => {
          'id_rutina': idRutina,
          'nombre_rutina': 'Fuerza',
          'Dias_Rutina': [
            {
              'id_dia': 2,
              'id_rutina': idRutina,
              'nombre_dia': 'Día 2',
              'orden': 2,
              'publicado': true,
              'Bloques_Rutina': [],
            },
            {
              'id_dia': 1,
              'id_rutina': idRutina,
              'nombre_dia': 'Día 1',
              'orden': 1,
              'publicado': true,
              'Bloques_Rutina': [
                {
                  'id_bloque': 10,
                  'id_dia': 1,
                  'nombre': 'Bloque A',
                  'orden': 1,
                  'Rutina_Ejercicios': [
                    {
                      'id_detalle': 100,
                      'series': 4,
                      'repeticiones': '10',
                      'observaciones': 'Controlado',
                      'orden': 1,
                      'Ejercicios': {
                        'id_ejercicio': 305,
                        'nombre': 'Press Banca',
                        'equipamiento': 'Barra',
                        'Rel_Ejercicio_Categoria': [
                          {
                            'Categorias_Ejercicio': {
                              'id_categoria': 5,
                              'nombre': 'Pecho',
                              'tipo': 'grupo_muscular',
                            },
                          },
                        ],
                      },
                    },
                  ],
                },
              ],
            },
          ],
        },
      );

      final structure = await remote.fetchRoutineStructure(alumnoId, 262);
      expect(structure.dias.map((d) => d.nombreDia), ['Día 1', 'Día 2']);
      final ex = structure.dias.first.bloques.first.ejercicios.first;
      expect(ex.nombre, 'Press Banca');
      expect(ex.grupoMuscular, 'Pecho');
    });

    test('fetchLastLoads evita llamada si exerciseIds está vacío y deduplica por id_ejercicio', () async {
      var calls = 0;

      final remote = buildRemote(
        fetchLastLoadsQuery: (ids) async {
          calls++;
          return [
            {
              'id_ejercicio': 305,
              'peso_kg': 65,
              'repeticiones': 8,
              'numero_serie': 3,
              'created_at': '2026-11-29T19:00:00Z',
            },
            {
              'id_ejercicio': 305,
              'peso_kg': 60,
              'repeticiones': 10,
              'numero_serie': 2,
              'created_at': '2026-11-28T19:00:00Z',
            },
          ];
        },
      );

      final empty = await remote.fetchLastLoads(alumnoId, const []);
      expect(empty, isEmpty);
      expect(calls, 0);

      final result = await remote.fetchLastLoads(alumnoId, const [305, 161]);
      expect(calls, 1);
      expect(result, hasLength(1));
      expect(result.single.idEjercicio, 305);
      expect(result.single.ultimoPesoKg, 65.0);
    });

    test('mapea JWT expirado (PGRST301) a RoutinesSessionExpiredFailure', () async {
      final expiredRemote = buildRemote(
        fetchRoutinesQuery: () async => throw const PostgrestException(
          message: 'JWT expired',
          code: 'PGRST301',
        ),
      );

      await expectLater(
        expiredRemote.fetchRoutines(alumnoId),
        throwsA(isA<RoutinesSessionExpiredFailure>()),
      );
    });

    test('renameRoutine mapea PostgrestException 42501 y fallos de red', () async {
      final notFoundRemote = buildRemote(
        renameRoutineQuery: (_, _) async => throw const PostgrestException(
          message: 'No pertenece al alumno',
          code: '42501',
        ),
      );
      final offlineRemote = buildRemote(
        renameRoutineQuery: (_, _) async =>
            throw const SocketException('Network unreachable'),
      );

      await expectLater(
        notFoundRemote.renameRoutine(
          idAlumno: alumnoId,
          idRutina: 262,
          newName: 'Nueva',
        ),
        throwsA(isA<RoutineNotFoundFailure>()),
      );
      await expectLater(
        offlineRemote.renameRoutine(
          idAlumno: alumnoId,
          idRutina: 262,
          newName: 'Nueva',
        ),
        throwsA(isA<RoutinesNetworkFailure>()),
      );
    });
  });
}
