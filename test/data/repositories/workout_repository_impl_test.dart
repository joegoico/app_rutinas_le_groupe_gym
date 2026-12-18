import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:le_groupe_gym/core/constants/supabase_constants.dart';
import 'package:le_groupe_gym/data/local/datasources/workout_local_datasource.dart';
import 'package:le_groupe_gym/data/remote/datasources/workout_remote_datasource.dart';
import 'package:le_groupe_gym/data/repositories/workout_repository_impl.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/entities/workout_entities.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> activeBox;
  late Box<dynamic> outboxBox;
  late HiveWorkoutLocalDataSource localDataSource;

  WorkoutSession buildSession({String localId = 'workout-uuid-1'}) {
    return WorkoutSession.fromDay(
      localId: localId,
      idAlumno: 'alumno-1',
      idRutina: 262,
      nombreRutina: 'Ygritte',
      dia: const DiaRutina(
        idDia: 822,
        idRutina: 262,
        nombreDia: 'Día 1',
        orden: 0,
        bloques: [
          BloqueRutina(
            idBloque: 10,
            idDia: 822,
            nombre: 'Bloque A',
            orden: 0,
            ejercicios: [
              EjercicioRutina(
                idDetalle: 100,
                idEjercicio: 305,
                nombre: 'Press Banca',
                series: 1,
                repeticiones: '10',
                orden: 0,
              ),
            ],
          ),
        ],
      ),
      lastLoads: const {},
      now: DateTime.utc(2026, 12, 5, 20, 0),
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('le_groupe_workout_test_');
    Hive.init(tempDir.path);
    activeBox = await Hive.openBox<dynamic>(SupabaseConstants.boxActiveWorkout);
    outboxBox = await Hive.openBox<dynamic>(SupabaseConstants.boxSyncOutbox);
    localDataSource = HiveWorkoutLocalDataSource(
      activeWorkoutBox: activeBox,
      outboxBox: outboxBox,
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('WorkoutRepositoryImpl (Offline-First + Outbox)', () {
    test('persiste sesión activa en <= 10ms y sobrevive lectura limpia', () async {
      final repo = WorkoutRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: SupabaseWorkoutRemoteDataSource.custom(
          syncInvoker: (_) async => 101,
          catalogInvoker: () async => const [],
        ),
      );

      final session = buildSession();
      final sw = Stopwatch()..start();
      await repo.saveActiveSession(session);
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThanOrEqualTo(10));
      final restored = await repo.getActiveSession();
      expect(restored?.localId, session.localId);
    });

    test('finishAndEnqueue mantiene ítem en Outbox si falla la red y lo borra al sincronizar', () async {
      var online = false;
      final repo = WorkoutRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: SupabaseWorkoutRemoteDataSource.custom(
          syncInvoker: (_) async {
            if (!online) throw const SocketException('Offline');
            return 500;
          },
          catalogInvoker: () async => const [],
        ),
      );

      final session = buildSession();
      await repo.saveActiveSession(session);

      // Finalizar sin conexión: limpia sesión activa y conserva ítem en Outbox
      await repo.finishAndEnqueue(session);
      expect(await repo.getActiveSession(), isNull);
      expect(await repo.getPendingOutboxCount(), 1);

      // Vuelve la red: flushOutbox sincroniza y borra el ítem
      online = true;
      final synced = await repo.flushOutbox();
      expect(synced, 1);
      expect(await repo.getPendingOutboxCount(), 0);
    });

    test('getExerciseCatalog cachea ejercicios y hace fallback offline', () async {
      var failNetwork = false;
      final repo = WorkoutRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: SupabaseWorkoutRemoteDataSource.custom(
          syncInvoker: (_) async => 1,
          catalogInvoker: () async {
            if (failNetwork) throw const SocketException('Offline');
            return [
              {
                'id_ejercicio': 305,
                'nombre': 'Press Banca',
                'equipamiento': 'Barra',
                'Rel_Ejercicio_Categoria': [
                  {
                    'Categorias_Ejercicio': {
                      'id_categoria': 1,
                      'nombre': 'Pecho',
                      'tipo': 'grupo_muscular',
                    },
                  },
                ],
              },
            ];
          },
        ),
      );

      final onlineList = await repo.getExerciseCatalog();
      expect(onlineList, hasLength(1));
      expect(onlineList.first.grupoMuscular, 'Pecho');

      failNetwork = true;
      final offlineList = await repo.getExerciseCatalog();
      expect(offlineList, hasLength(1));
      expect(offlineList.first.nombre, 'Press Banca');
    });

    test('flushOutbox descarta ítem con PostgrestException 22023 y sincroniza el siguiente', () async {
      final session1 = buildSession();
      final session2 = buildSession(localId: 'workout-uuid-2');

      await localDataSource.enqueueOutbox(
        OutboxEntry(
          id: session1.localId,
          payload: session1.toSyncPayload(
            finishedAt: DateTime.utc(2026, 12, 5, 20, 30),
          ),
          createdAt: DateTime.utc(2026, 12, 5, 20, 30),
        ),
      );
      await localDataSource.enqueueOutbox(
        OutboxEntry(
          id: session2.localId,
          payload: session2.toSyncPayload(
            finishedAt: DateTime.utc(2026, 12, 5, 21, 30),
          ),
          createdAt: DateTime.utc(2026, 12, 5, 21, 30),
        ),
      );

      var attempts = 0;
      final repo = WorkoutRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: SupabaseWorkoutRemoteDataSource.custom(
          syncInvoker: (_) async {
            attempts++;
            if (attempts == 1) {
              throw const PostgrestException(
                message: 'Valores de serie fuera de rango',
                code: '22023',
              );
            }
            return 777;
          },
          catalogInvoker: () async => const [],
        ),
      );

      final synced = await repo.flushOutbox();

      expect(synced, 1);
      expect(attempts, 2);
      expect(await repo.getPendingOutboxCount(), 0);
    });

    test('flushOutbox conserva ítems ante PostgrestException 42501 o SocketException', () async {
      final session = buildSession();
      await localDataSource.enqueueOutbox(
        OutboxEntry(
          id: session.localId,
          payload: session.toSyncPayload(
            finishedAt: DateTime.utc(2026, 12, 5, 20, 30),
          ),
          createdAt: DateTime.utc(2026, 12, 5, 20, 30),
        ),
      );

      final repoAuthErr = WorkoutRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: SupabaseWorkoutRemoteDataSource.custom(
          syncInvoker: (_) async => throw const PostgrestException(
            message: 'Alumno inactivo',
            code: '42501',
          ),
          catalogInvoker: () async => const [],
        ),
      );

      expect(await repoAuthErr.flushOutbox(), 0);
      expect(await repoAuthErr.getPendingOutboxCount(), 1);
    });
  });
}
