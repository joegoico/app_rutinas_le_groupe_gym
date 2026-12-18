import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:le_groupe_gym/core/constants/supabase_constants.dart';
import 'package:le_groupe_gym/core/errors/routines_failure.dart';
import 'package:le_groupe_gym/data/local/datasources/auth_local_datasource.dart';
import 'package:le_groupe_gym/data/local/datasources/routines_local_datasource.dart';
import 'package:le_groupe_gym/data/remote/datasources/auth_remote_datasource.dart';
import 'package:le_groupe_gym/data/remote/datasources/routines_remote_datasource.dart';
import 'package:le_groupe_gym/data/remote/models/rutina_dtos.dart';
import 'package:le_groupe_gym/data/repositories/auth_repository_impl.dart';
import 'package:le_groupe_gym/data/repositories/routines_repository_impl.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';

class _StubRoutinesRemote implements RoutinesRemoteDataSource {
  Future<List<RutinaDto>> Function(String idAlumno)? onFetchRoutines;
  Future<EstructuraRutinaDto> Function(String idAlumno, int idRutina)?
  onFetchStructure;
  Future<List<UltimaCargaDto>> Function(String idAlumno, List<int> ids)?
  onFetchLoads;
  Future<String> Function(String idAlumno, int idRutina, String newName)?
  onRename;

  @override
  Future<List<RutinaDto>> fetchRoutines(String idAlumno) {
    return onFetchRoutines!(idAlumno);
  }

  @override
  Future<EstructuraRutinaDto> fetchRoutineStructure(
    String idAlumno,
    int idRutina,
  ) {
    return onFetchStructure!(idAlumno, idRutina);
  }

  @override
  Future<List<UltimaCargaDto>> fetchLastLoads(
    String idAlumno,
    List<int> exerciseIds,
  ) {
    return onFetchLoads!(idAlumno, exerciseIds);
  }

  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) {
    return onRename!(idAlumno, idRutina, newName);
  }
}

void main() {
  late Directory tempDir;
  late Box<dynamic> cacheBox;
  late Box<dynamic> authBox;
  late HiveRoutinesLocalDataSource localDataSource;
  late _StubRoutinesRemote remoteStub;
  late RoutinesRepositoryImpl repository;

  const alumnoId = '6e1a3466-c62f-4753-90c1-526238d1c831';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('le_groupe_repo_test_');
    Hive.init(tempDir.path);
    cacheBox = await Hive.openBox<dynamic>(SupabaseConstants.boxRoutinesCache);
    authBox = await Hive.openBox<dynamic>(SupabaseConstants.boxAuthSession);
    localDataSource = HiveRoutinesLocalDataSource(cacheBox);
    remoteStub = _StubRoutinesRemote();
    repository = RoutinesRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteStub,
      networkTimeout: const Duration(milliseconds: 50),
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('RoutinesRepositoryImpl — Network-first + Fallback Offline', () {
    test('éxito remoto persiste caché y retorna DataOrigin.remote', () async {
      remoteStub.onFetchRoutines = (_) async => const [
        RutinaDto(idRutina: 253, nombreRutina: 'picante3', totalDias: 2),
      ];

      final res = await repository.getRoutines(alumnoId);

      expect(res.origin, DataOrigin.remote);
      expect(res.isFromCache, isFalse);
      expect(res.data.single.nombreRutina, 'picante3');

      final cached = await localDataSource.readRoutines(alumnoId);
      expect(cached?.data.single.nombreRutina, 'picante3');
    });

    test('fallo o timeout de red hace fallback a caché con cachedAt', () async {
      final stamp = DateTime.utc(2026, 12, 3, 20, 0);
      await localDataSource.writeRoutines(alumnoId, const [
        RutinaDto(idRutina: 253, nombreRutina: 'En Caché', totalDias: 2),
      ], now: stamp);

      // Simula red colgada superando el timeout de 50ms
      remoteStub.onFetchRoutines = (_) => Completer<List<RutinaDto>>().future;

      final res = await repository.getRoutines(alumnoId);

      expect(res.origin, DataOrigin.cache);
      expect(res.cachedAt, stamp);
      expect(res.data.single.nombreRutina, 'En Caché');
    });

    test('sin red y sin caché lanza RoutinesNotCachedFailure', () async {
      remoteStub.onFetchRoutines = (_) async =>
          throw const RoutinesNetworkFailure();

      await expectLater(
        repository.getRoutines(alumnoId),
        throwsA(isA<RoutinesNotCachedFailure>()),
      );
    });

    test('lista remota vacía válida pisa caché antigua', () async {
      await localDataSource.writeRoutines(alumnoId, const [
        RutinaDto(idRutina: 253, nombreRutina: 'Antigua', totalDias: 2),
      ]);
      remoteStub.onFetchRoutines = (_) async => const [];

      final res = await repository.getRoutines(alumnoId);
      expect(res.origin, DataOrigin.remote);
      expect(res.data, isEmpty);

      final cached = await localDataSource.readRoutines(alumnoId);
      expect(cached!.data, isEmpty);
    });

    test('getLastLoads devuelve mapa indexado por idEjercicio y soporta fallback', () async {
      remoteStub.onFetchLoads = (_, _) async => const [
        UltimaCargaDto(
          idEjercicio: 305,
          ultimoPesoKg: 60,
          ultimasRepeticiones: 10,
          fechaRegistroIso: '2026-11-28T19:00:00Z',
        ),
      ];

      final online = await repository.getLastLoads(
        idAlumno: alumnoId,
        idRutina: 253,
        exerciseIds: const [305, 999],
      );
      expect(online.origin, DataOrigin.remote);
      expect(online.data[305]?.pesoFormateado, '60 kg');
      expect(online.data[999], isNull);

      remoteStub.onFetchLoads = (_, _) async =>
          throw const RoutinesNetworkFailure();

      final offline = await repository.getLastLoads(
        idAlumno: alumnoId,
        idRutina: 253,
        exerciseIds: const [305, 999],
      );
      expect(offline.origin, DataOrigin.cache);
      expect(offline.data[305]?.ultimasRepeticiones, 10);
    });

    test('renameRoutine valida localmente sin red, exige conexión y sincroniza caché', () async {
      var remoteCalled = false;
      remoteStub.onRename = (_, _, name) async {
        remoteCalled = true;
        return name;
      };

      // 1. Vacío o > 100 chars falla sin tocar red
      await expectLater(
        repository.renameRoutine(
          idAlumno: alumnoId,
          idRutina: 253,
          newName: '   ',
        ),
        throwsA(isA<InvalidRoutineNameFailure>()),
      );
      await expectLater(
        repository.renameRoutine(
          idAlumno: alumnoId,
          idRutina: 253,
          newName: 'A' * 101,
        ),
        throwsA(isA<InvalidRoutineNameFailure>()),
      );
      expect(remoteCalled, isFalse);

      // 2. Éxito online actualiza caché de lista y estructura
      await localDataSource.writeRoutines(alumnoId, const [
        RutinaDto(idRutina: 253, nombreRutina: 'Viejo', totalDias: 2),
      ]);
      await localDataSource.writeStructure(
        alumnoId,
        const EstructuraRutinaDto(
          idRutina: 253,
          nombreRutina: 'Viejo',
          dias: [],
        ),
      );

      final saved = await repository.renameRoutine(
        idAlumno: alumnoId,
        idRutina: 253,
        newName: '  Fuerza Superior  ',
      );
      expect(saved, 'Fuerza Superior');
      expect(
        (await localDataSource.readRoutines(alumnoId))!
            .data
            .single
            .nombreRutina,
        'Fuerza Superior',
      );
      expect(
        (await localDataSource.readStructure(alumnoId, 253))!
            .data
            .nombreRutina,
        'Fuerza Superior',
      );

      // 3. Sin conexión falla y conserva la caché intacta
      remoteStub.onRename = (_, _, _) async =>
          throw const RoutinesNetworkFailure();
      await expectLater(
        repository.renameRoutine(
          idAlumno: alumnoId,
          idRutina: 253,
          newName: 'Intento Offline',
        ),
        throwsA(isA<RoutinesNetworkFailure>()),
      );
      expect(
        (await localDataSource.readRoutines(alumnoId))!
            .data
            .single
            .nombreRutina,
        'Fuerza Superior',
      );
    });

    test('prefetchAll descarga estructuras y cargas sin propagar errores', () async {
      remoteStub.onFetchStructure = (_, idRutina) async {
        if (idRutina == 222) throw const RoutinesNetworkFailure();
        return const EstructuraRutinaDto(
          idRutina: 253,
          nombreRutina: 'picante3',
          dias: [
            DiaRutinaDto(
              idDia: 700,
              idRutina: 253,
              nombreDia: 'Día 1',
              orden: 0,
              bloques: [
                BloqueRutinaDto(
                  idBloque: 1,
                  idDia: 700,
                  nombre: 'Bloque 1',
                  orden: 0,
                  ejercicios: [
                    EjercicioRutinaDto(
                      idDetalle: 10,
                      idEjercicio: 305,
                      nombre: 'Press',
                      series: 3,
                      repeticiones: '10',
                      orden: 0,
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
      };
      remoteStub.onFetchLoads = (_, ids) async => [
        UltimaCargaDto(
          idEjercicio: ids.first,
          ultimoPesoKg: 50,
          ultimasRepeticiones: 10,
          fechaRegistroIso: '2026-11-28T19:00:00Z',
        ),
      ];

      final list = [
        const RutinaDto(
          idRutina: 253,
          nombreRutina: 'picante3',
          totalDias: 1,
        ).toEntity(),
        const RutinaDto(
          idRutina: 222,
          nombreRutina: 'fallida',
          totalDias: 1,
        ).toEntity(),
      ];

      await repository.prefetchAll(idAlumno: alumnoId, routines: list);

      expect(await localDataSource.readStructure(alumnoId, 253), isNotNull);
      expect(await localDataSource.readLastLoads(alumnoId, 253), isNotNull);
    });

    test('AuthRepositoryImpl.logout ejecuta limpieza de caché de rutinas', () async {
      await localDataSource.writeRoutines(alumnoId, const [
        RutinaDto(idRutina: 253, nombreRutina: 'picante3', totalDias: 2),
      ]);

      final authRepo = AuthRepositoryImpl(
        localDataSource: HiveAuthLocalDataSource(authBox),
        remoteDataSource: SupabaseAuthRemoteDataSource.custom(
          functionInvoker: (_, _) async =>
              FunctionResponse(status: 401, data: const <String, dynamic>{}),
        ),
        onLogoutCleanup: repository.clearCache,
      );

      await authRepo.logout();
      expect(await localDataSource.readRoutines(alumnoId), isNull);
    });

    test('getRoutines remoto purga de Hive estructura y cargas de rutinas que ya no están visibles', () async {
      await localDataSource.writeStructure(
        alumnoId,
        const EstructuraRutinaDto(
          idRutina: 999,
          nombreRutina: 'Vieja oculta',
          dias: [],
        ),
      );
      await localDataSource.writeLastLoads(alumnoId, 999, const []);
      await localDataSource.writeStructure(
        alumnoId,
        const EstructuraRutinaDto(
          idRutina: 253,
          nombreRutina: 'Vigente',
          dias: [],
        ),
      );

      remoteStub.onFetchRoutines = (_) async => const [
        RutinaDto(idRutina: 253, nombreRutina: 'Vigente', totalDias: 1),
      ];

      await repository.getRoutines(alumnoId);

      expect(await localDataSource.readStructure(alumnoId, 253), isNotNull);
      expect(await localDataSource.readStructure(alumnoId, 999), isNull);
      expect(await localDataSource.readLastLoads(alumnoId, 999), isNull);
    });

    test('getRoutineStructure ante RoutineNotFoundFailure limpia la rutina de Hive', () async {
      await localDataSource.writeRoutines(alumnoId, const [
        RutinaDto(idRutina: 253, nombreRutina: 'Despublicada', totalDias: 1),
      ]);
      await localDataSource.writeStructure(
        alumnoId,
        const EstructuraRutinaDto(
          idRutina: 253,
          nombreRutina: 'Despublicada',
          dias: [],
        ),
      );
      await localDataSource.writeLastLoads(alumnoId, 253, const []);

      remoteStub.onFetchStructure = (_, _) async =>
          throw const RoutineNotFoundFailure();

      await expectLater(
        repository.getRoutineStructure(alumnoId, 253),
        throwsA(isA<RoutineNotFoundFailure>()),
      );

      expect(await localDataSource.readStructure(alumnoId, 253), isNull);
      expect(await localDataSource.readLastLoads(alumnoId, 253), isNull);
      expect((await localDataSource.readRoutines(alumnoId))!.data, isEmpty);
    });

    test('getRoutineStructure conserva caché offline intacta ante timeout o error de red', () async {
      final stamp = DateTime.utc(2026, 12, 18, 10, 0);
      await localDataSource.writeStructure(
        alumnoId,
        const EstructuraRutinaDto(
          idRutina: 253,
          nombreRutina: 'Cacheada',
          dias: [],
        ),
        now: stamp,
      );
      remoteStub.onFetchStructure = (_, _) =>
          Completer<EstructuraRutinaDto>().future;

      final res = await repository.getRoutineStructure(alumnoId, 253);

      expect(res.origin, DataOrigin.cache);
      expect(res.cachedAt, stamp);
      expect(res.data.nombreRutina, 'Cacheada');
    });
  });
}
