import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/errors/routines_failure.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/domain/repositories/routines_repository.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';
import 'package:le_groupe_gym/presentation/providers/routines_provider.dart';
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

class _StubDayPreviewRepo implements RoutinesRepository {
  final DiaRutina dia;
  final Map<int, UltimaCarga> loads;
  final bool failLoads;

  const _StubDayPreviewRepo({
    required this.dia,
    required this.loads,
    this.failLoads = false,
  });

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
        dias: [dia],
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
    if (failLoads) throw const RoutinesNetworkFailure();
    return CatalogResult(data: loads, origin: DataOrigin.remote);
  }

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

  const sampleDia = DiaRutina(
    idDia: 822,
    idRutina: 262,
    nombreDia: 'Día 1 · Pecho y Piernas',
    orden: 0,
    bloques: [
      BloqueRutina(
        idBloque: 2531,
        idDia: 822,
        nombre: 'Bloque 1 · Fuerza',
        orden: 0,
        ejercicios: [
          EjercicioRutina(
            idDetalle: 6657,
            idEjercicio: 305,
            nombre: 'Press de Banca Plano',
            grupoMuscular: 'Pecho',
            equipamiento: null,
            series: 3,
            repeticiones: '12-10-8',
            observaciones: 'Controlar escápulas',
            orden: 0,
          ),
        ],
      ),
      BloqueRutina(
        idBloque: 2532,
        idDia: 822,
        nombre: 'Bloque 2 · Accesorios',
        orden: 1,
        ejercicios: [
          EjercicioRutina(
            idDetalle: 6659,
            idEjercicio: 161,
            nombre: 'Sentadilla Profunda',
            grupoMuscular: 'Piernas',
            equipamiento: 'Barra olímpica',
            series: 4,
            repeticiones: '10',
            observaciones: null,
            orden: 0,
          ),
        ],
      ),
    ],
  );

  group('VistaDiaScreen (Modo Estrictamente Solo Lectura - RF-07)', () {
    testWidgets(
      'muestra bloques, series x reps, observaciones condicionales, cargas reales y cero inputs',
      (tester) async {
        final loads = <int, UltimaCarga>{
          305: UltimaCarga(
            idEjercicio: 305,
            ultimoPesoKg: 60.0,
            ultimasRepeticiones: 10,
            fechaRegistro: DateTime.utc(2026, 11, 28, 15, 0),
          ),
        };

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(_StubAuthRepo(session)),
              routinesRepositoryProvider.overrideWithValue(
                _StubDayPreviewRepo(dia: sampleDia, loads: loads),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const VistaDiaScreen(
                idRutina: 262,
                routineName: 'Ygritte',
                dia: sampleDia,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('VISTA PREVIA'), findsOneWidget);
        expect(find.text('2 Ejercicios'), findsOneWidget);
        expect(find.text('Bloque 1 · Fuerza'), findsOneWidget);

        // Ejercicio 1: sin equipamiento (oculto), con observaciones y carga registrada
        expect(find.text('Press de Banca Plano'), findsOneWidget);
        expect(find.text('Pecho'), findsOneWidget);
        expect(find.text('3 × 12-10-8'), findsOneWidget);
        expect(find.text('Controlar escápulas'), findsOneWidget);
        expect(
          find.textContaining('60 kg × 10 reps', findRichText: true),
          findsOneWidget,
        );

        // El ListView es perezoso: se desplaza para construir el Bloque 2
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(find.text('Bloque 2 · Accesorios'), findsOneWidget);

        // Ejercicio 2: con equipamiento, sin observaciones y sin registro previo
        expect(find.text('Sentadilla Profunda'), findsOneWidget);
        expect(find.text('Piernas · Barra olímpica'), findsOneWidget);
        expect(find.text('4 × 10'), findsOneWidget);
        expect(find.text('Sin registro previo'), findsOneWidget);
        expect(find.text('Modo de Inspección'), findsOneWidget);

        // Garantía estricta de modo lectura: cero controles editables o timers
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
        expect(find.byType(Checkbox), findsNothing);
      },
    );

    testWidgets(
      'sigue mostrando toda la estructura del día aunque falle obtener_ultimas_cargas',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(_StubAuthRepo(session)),
              routinesRepositoryProvider.overrideWithValue(
                const _StubDayPreviewRepo(
                  dia: sampleDia,
                  loads: {},
                  failLoads: true,
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: VistaDiaScreen(
                idRutina: 262,
                routineName: 'Ygritte',
                dia: sampleDia,
                isStructureFromCache: true,
                structureCachedAt: DateTime.utc(2026, 12, 3, 20, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('offline_cache_banner')), findsOneWidget);
        expect(find.text('Press de Banca Plano'), findsOneWidget);
        expect(find.text('Últimas cargas no disponibles'), findsAtLeastNWidgets(1));
      },
    );
  });
}
