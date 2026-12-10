import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/core/errors/routines_failure.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/domain/repositories/routines_repository.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';
import 'package:le_groupe_gym/presentation/providers/routines_provider.dart';

class _StubAuthRepo implements AuthRepository {
  final AlumnoSession? session;
  const _StubAuthRepo(this.session);

  @override
  Future<AlumnoSession?> getSavedSession() async => session;

  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

class _FakeRoutinesRepo implements RoutinesRepository {
  List<Rutina> routines;
  bool failRenameOffline = false;
  int prefetchCalls = 0;
  String? lastQueriedAlumnoId;

  _FakeRoutinesRepo({required this.routines});

  @override
  Future<CatalogResult<List<Rutina>>> getRoutines(String idAlumno) async {
    lastQueriedAlumnoId = idAlumno;
    return CatalogResult<List<Rutina>>(
      data: List<Rutina>.unmodifiable(routines),
      origin: DataOrigin.remote,
    );
  }

  @override
  Future<CatalogResult<RutinaEstructura>> getRoutineStructure(
    String idAlumno,
    int idRutina,
  ) async {
    return CatalogResult<RutinaEstructura>(
      data: RutinaEstructura(
        idRutina: idRutina,
        nombreRutina: routines
            .firstWhere((r) => r.idRutina == idRutina)
            .nombreRutina,
        dias: const [
          DiaRutina(
            idDia: 822,
            idRutina: 262,
            nombreDia: 'Día 1',
            orden: 0,
            bloques: [
              BloqueRutina(
                idBloque: 1,
                idDia: 822,
                nombre: 'Bloque 1',
                orden: 0,
                ejercicios: [
                  EjercicioRutina(
                    idDetalle: 10,
                    idEjercicio: 305,
                    nombre: 'Press Banca',
                    series: 3,
                    repeticiones: '10',
                    orden: 0,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      origin: DataOrigin.remote,
    );
  }

  @override
  Future<CatalogResult<Map<int, UltimaCarga>>> getLastLoads({
    required String idAlumno,
    required int idRutina,
    required List<int> exerciseIds,
  }) async {
    return CatalogResult<Map<int, UltimaCarga>>(
      data: {
        for (final id in exerciseIds)
          id: UltimaCarga(
            idEjercicio: id,
            ultimoPesoKg: 60,
            ultimasRepeticiones: 10,
            fechaRegistro: DateTime.utc(2026, 11, 28),
          ),
      },
      origin: DataOrigin.remote,
    );
  }

  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async {
    if (failRenameOffline) {
      throw const RoutinesNetworkFailure();
    }
    final trimmed = newName.trim();
    routines = routines
        .map(
          (r) => r.idRutina == idRutina
              ? r.copyWith(nombreRutina: trimmed)
              : r,
        )
        .toList(growable: false);
    return trimmed;
  }

  @override
  Future<void> prefetchAll({
    required String idAlumno,
    required List<Rutina> routines,
  }) async {
    prefetchCalls++;
  }

  @override
  Future<void> clearCache() async {}
}

void main() {
  final testSession = AlumnoSession(
    idAlumno: 'cb6a15ac-b2f5-431f-9ca3-b43770300f8a',
    nombre: 'Carolina',
    apellido: 'Flores',
    mail: 'carofloresmara@gmail.com',
    authenticatedAt: DateTime.utc(2026, 12, 3, 21, 0),
  );

  group('Routines Providers (Riverpod)', () {
    test('carga rutinas del idAlumno autenticado y dispara prefetch en origen remoto', () async {
      final fakeRepo = _FakeRoutinesRepo(
        routines: const [
          Rutina(idRutina: 262, nombreRutina: 'Ygritte', totalDias: 3),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_StubAuthRepo(testSession)),
          routinesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);

      final res = await container.read(routinesProvider.future);
      await Future<void>.delayed(Duration.zero);

      expect(fakeRepo.lastQueriedAlumnoId, testSession.idAlumno);
      expect(res.data.single.nombreRutina, 'Ygritte');
      expect(fakeRepo.prefetchCalls, 1);
    });

    test('renameRoutine actualiza estado en sitio y preserva lista si falla sin red', () async {
      final fakeRepo = _FakeRoutinesRepo(
        routines: const [
          Rutina(idRutina: 262, nombreRutina: 'Ygritte', totalDias: 3),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_StubAuthRepo(testSession)),
          routinesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      await container.read(routinesProvider.future);

      await container
          .read(routinesProvider.notifier)
          .renameRoutine(idRutina: 262, newName: 'Hipertrofia Full');

      final updated = container.read(routinesProvider).value;
      expect(updated?.data.single.nombreRutina, 'Hipertrofia Full');

      // Si luego cae la red, lanza fallo al llamador pero mantiene la lista cargada
      fakeRepo.failRenameOffline = true;
      await expectLater(
        container
            .read(routinesProvider.notifier)
            .renameRoutine(idRutina: 262, newName: 'Sin Red'),
        throwsA(isA<RoutinesNetworkFailure>()),
      );
      expect(
        container.read(routinesProvider).value?.data.single.nombreRutina,
        'Hipertrofia Full',
      );
    });

    test('routineStructureProvider y routineLastLoadsProvider resuelven jerarquía y cargas', () async {
      final fakeRepo = _FakeRoutinesRepo(
        routines: const [
          Rutina(idRutina: 262, nombreRutina: 'Ygritte', totalDias: 3),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_StubAuthRepo(testSession)),
          routinesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);

      final structure = await container.read(
        routineStructureProvider(262).future,
      );
      final loads = await container.read(routineLastLoadsProvider(262).future);

      expect(structure.data.dias.single.nombreDia, 'Día 1');
      expect(loads.data[305]?.pesoFormateado, '60 kg');
    });
  });
}
