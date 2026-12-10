import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:le_groupe_gym/core/constants/supabase_constants.dart';
import 'package:le_groupe_gym/data/local/datasources/routines_local_datasource.dart';
import 'package:le_groupe_gym/data/remote/models/rutina_dtos.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> cacheBox;
  late HiveRoutinesLocalDataSource localDataSource;

  const alumnoId = 'cb6a15ac-b2f5-431f-9ca3-b43770300f8a';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('le_groupe_routines_test_');
    Hive.init(tempDir.path);
    cacheBox = await Hive.openBox<dynamic>(SupabaseConstants.boxRoutinesCache);
    localDataSource = HiveRoutinesLocalDataSource(cacheBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('HiveRoutinesLocalDataSource (Caché Offline <= 10ms)', () {
    test('escribe y lee rutinas, estructura y cargas en <= 10ms con cachedAt', () async {
      final stamp = DateTime.utc(2026, 12, 3, 22, 0);
      const routines = [
        RutinaDto(
          idRutina: 262,
          nombreRutina: 'Ygritte',
          fechaCreacionIso: '2026-11-17',
          totalDias: 3,
        ),
      ];
      const structure = EstructuraRutinaDto(
        idRutina: 262,
        nombreRutina: 'Ygritte',
        dias: [
          DiaRutinaDto(
            idDia: 822,
            idRutina: 262,
            nombreDia: 'Día 1',
            orden: 0,
            bloques: [],
          ),
        ],
      );
      const loads = [
        UltimaCargaDto(
          idEjercicio: 305,
          ultimoPesoKg: 60.0,
          ultimasRepeticiones: 10,
          fechaRegistroIso: '2026-11-28T19:00:00Z',
        ),
      ];

      await localDataSource.writeRoutines(alumnoId, routines, now: stamp);
      await localDataSource.writeStructure(alumnoId, structure, now: stamp);
      await localDataSource.writeLastLoads(alumnoId, 262, loads, now: stamp);

      final sw = Stopwatch()..start();
      final readRoutines = await localDataSource.readRoutines(alumnoId);
      final readStructure = await localDataSource.readStructure(alumnoId, 262);
      final readLoads = await localDataSource.readLastLoads(alumnoId, 262);
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThanOrEqualTo(10));
      expect(readRoutines?.cachedAt, stamp);
      expect(readRoutines?.data.first.nombreRutina, 'Ygritte');
      expect(readStructure?.data.dias.first.nombreDia, 'Día 1');
      expect(readLoads?.data.first.ultimoPesoKg, 60.0);
    });

    test('updateRoutineName sincroniza el nombre tanto en listado como en estructura', () async {
      await localDataSource.writeRoutines(alumnoId, const [
        RutinaDto(idRutina: 262, nombreRutina: 'Viejo', totalDias: 3),
        RutinaDto(idRutina: 242, nombreRutina: 'Otra', totalDias: 2),
      ]);
      await localDataSource.writeStructure(
        alumnoId,
        const EstructuraRutinaDto(
          idRutina: 262,
          nombreRutina: 'Viejo',
          dias: [],
        ),
      );

      await localDataSource.updateRoutineName(
        idAlumno: alumnoId,
        idRutina: 262,
        newName: 'Nuevo Nombre',
      );

      final routines = await localDataSource.readRoutines(alumnoId);
      final structure = await localDataSource.readStructure(alumnoId, 262);

      expect(routines!.data[0].nombreRutina, 'Nuevo Nombre');
      expect(routines.data[1].nombreRutina, 'Otra');
      expect(structure!.data.nombreRutina, 'Nuevo Nombre');
    });

    test('tolera registros corruptos devolviendo null y clearAll limpia la caja', () async {
      await cacheBox.put('rutinas:$alumnoId', '{json_corrupto');
      await cacheBox.put('estructura:$alumnoId:262', 12345);

      expect(await localDataSource.readRoutines(alumnoId), isNull);
      expect(await localDataSource.readStructure(alumnoId, 262), isNull);

      await localDataSource.clearAll();
      expect(cacheBox.isEmpty, isTrue);
    });
  });
}
