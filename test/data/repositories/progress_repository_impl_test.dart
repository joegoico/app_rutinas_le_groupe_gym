import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:le_groupe_gym/core/constants/supabase_constants.dart';
import 'package:le_groupe_gym/core/errors/routines_failure.dart';
import 'package:le_groupe_gym/data/local/datasources/progress_local_datasource.dart';
import 'package:le_groupe_gym/data/remote/datasources/progress_remote_datasource.dart';
import 'package:le_groupe_gym/data/repositories/progress_repository_impl.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> progressBox;
  late HiveProgressLocalDataSource localDataSource;

  const alumnoId = 'cb6a15ac-b2f5-431f-9ca3-b43770300f8a';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('le_groupe_progress_test_');
    Hive.init(tempDir.path);
    progressBox = await Hive.openBox<dynamic>(
      SupabaseConstants.boxProgressCache,
    );
    localDataSource = HiveProgressLocalDataSource(progressBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ProgressRepositoryImpl (Offline-First)', () {
    test('consulta remoto, cachea en Hive y hace fallback offline con cachedAt', () async {
      var failNetwork = false;
      final remote = SupabaseProgressRemoteDataSource.custom(
        query: () async {
          if (failNetwork) throw const SocketException('Offline');
          return [
            {
              'id_serie': 1,
              'id_sesion': 10,
              'id_ejercicio': 305,
              'numero_serie': 1,
              'peso_kg': 85,
              'repeticiones': 6,
              'created_at': '2026-12-01T18:00:00Z',
              'Ejercicios': {'nombre': 'Press Banca'},
              'Sesiones_Entrenamiento': {
                'fecha_inicio': '2026-12-01T17:30:00Z',
              },
            },
          ];
        },
      );

      final repo = ProgressRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: remote,
      );

      final online = await repo.getProgressHistory(alumnoId);
      expect(online.origin, DataOrigin.remote);
      expect(online.data, hasLength(1));
      expect(online.data.first.personalRecord.pesoKg, 85.0);

      failNetwork = true;
      final offline = await repo.getProgressHistory(alumnoId);
      expect(offline.origin, DataOrigin.cache);
      expect(offline.cachedAt, isNotNull);
      expect(offline.data.first.nombreEjercicio, 'Press Banca');

      await repo.clearCache();
      await expectLater(
        repo.getProgressHistory(alumnoId),
        throwsA(isA<RoutinesNotCachedFailure>()),
      );
    });
  });
}
