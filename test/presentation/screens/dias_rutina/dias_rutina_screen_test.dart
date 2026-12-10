import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/domain/repositories/routines_repository.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';
import 'package:le_groupe_gym/presentation/providers/routines_provider.dart';
import 'package:le_groupe_gym/presentation/screens/dias_rutina/dias_rutina_screen.dart';
import 'package:le_groupe_gym/presentation/screens/vista_previa/vista_dia_screen.dart';

class _StubAuthRepo implements AuthRepository {
  final AlumnoSession session;
  const _StubAuthRepo(this.session);

  @override
  Future<AlumnoSession?> getSavedSession() async => session;

  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

class _StubStructureRepo implements RoutinesRepository {
  final List<DiaRutina> dias;
  const _StubStructureRepo(this.dias);

  @override
  Future<CatalogResult<List<Rutina>>> getRoutines(String idAlumno) async =>
      const CatalogResult(data: [], origin: DataOrigin.remote);

  @override
  Future<CatalogResult<RutinaEstructura>> getRoutineStructure(
    String idAlumno,
    int idRutina,
  ) async {
    return CatalogResult(
      data: RutinaEstructura(
        idRutina: idRutina,
        nombreRutina: 'Ygritte',
        dias: dias,
      ),
      origin: DataOrigin.remote,
    );
  }

  @override
  Future<CatalogResult<Map<int, UltimaCarga>>> getLastLoads({
    required String idAlumno,
    required int idRutina,
    required List<int> exerciseIds,
  }) async => const CatalogResult(data: {}, origin: DataOrigin.remote);

  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async => newName;

  @override
  Future<void> prefetchAll({
    required String idAlumno,
    required List<Rutina> routines,
  }) async {}

  @override
  Future<void> clearCache() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final session = AlumnoSession(
    idAlumno: 'cb6a15ac-b2f5-431f-9ca3-b43770300f8a',
    nombre: 'Carolina',
    apellido: 'Flores',
    mail: 'carofloresmara@gmail.com',
    authenticatedAt: DateTime.utc(2026, 12, 3, 21, 0),
  );

  const rutina = Rutina(idRutina: 262, nombreRutina: 'Ygritte', totalDias: 2);

  group('DiasRutinaScreen Widget Suite', () {
    testWidgets(
      'muestra flecha debajo del logo, orden + 1, stub Iniciar y navegación a VistaDiaScreen',
      (tester) async {
        DiaRutina? startedDia;

        const dias = [
          DiaRutina(
            idDia: 822,
            idRutina: 262,
            nombreDia: 'Día 1: E+Z.M+P.A',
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
                    nombre: 'Press de Banca',
                    grupoMuscular: 'Pecho',
                    series: 3,
                    repeticiones: '10',
                    orden: 0,
                  ),
                ],
              ),
            ],
          ),
          DiaRutina(
            idDia: 823,
            idRutina: 262,
            nombreDia: 'Día 2: Piernas',
            orden: 1,
            bloques: [],
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(_StubAuthRepo(session)),
              routinesRepositoryProvider.overrideWithValue(
                const _StubStructureRepo(dias),
              ),
              startWorkoutEntryProvider.overrideWithValue((ctx, dia, _) {
                startedDia = dia;
              }),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DiasRutinaScreen(rutina: rutina),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('top_bar_back_button')), findsOneWidget);
        expect(find.text('Rutinas'), findsNothing);
        expect(find.text('Mis rutinas'), findsOneWidget);
        expect(find.text('RUTINA ACTIVA'), findsOneWidget);
        expect(find.text('2 Días / Semana'), findsOneWidget);

        // Números orden + 1 y títulos reales
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Día 1: E+Z.M+P.A'), findsOneWidget);
        expect(find.text('Día 2: Piernas'), findsOneWidget);

        // Acción Iniciar dispara punto de entrada hacia Incremento 3
        await tester.tap(find.byKey(const Key('start_day_822')));
        await tester.pump();
        expect(startedDia?.idDia, 822);

        // Acción Ver navega a VistaDiaScreen
        await tester.tap(find.byKey(const Key('view_day_822')));
        await tester.pumpAndSettle();
        expect(find.byType(VistaDiaScreen), findsOneWidget);
        expect(find.text('Press de Banca'), findsOneWidget);
      },
    );

    testWidgets('muestra estado vacío cuando no hay días publicados', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_StubAuthRepo(session)),
            routinesRepositoryProvider.overrideWithValue(
              const _StubStructureRepo([]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DiasRutinaScreen(rutina: rutina),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sin días publicados'), findsOneWidget);
    });
  });
}
