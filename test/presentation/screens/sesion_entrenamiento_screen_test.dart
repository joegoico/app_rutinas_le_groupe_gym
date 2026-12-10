import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/entities/workout_entities.dart';
import 'package:le_groupe_gym/domain/repositories/workout_repository.dart';
import 'package:le_groupe_gym/presentation/providers/workout_provider.dart';
import 'package:le_groupe_gym/presentation/screens/sesion/sesion_entrenamiento_screen.dart';

final class _FakeWorkoutRepository implements WorkoutRepository {
  WorkoutSession? active;
  int finishedCount = 0;

  @override
  Future<void> clearActiveSession() async {
    active = null;
  }

  @override
  Future<void> finishAndEnqueue(WorkoutSession session, {DateTime? now}) async {
    finishedCount++;
    active = null;
  }

  @override
  Future<int> flushOutbox() async => 0;

  @override
  Future<WorkoutSession?> getActiveSession() async => active;

  @override
  Future<List<CatalogExercise>> getExerciseCatalog() async => const [
    CatalogExercise(
      idEjercicio: 999,
      nombre: 'Press Inclinado con Mancuernas',
      equipamiento: 'Mancuernas',
      grupoMuscular: 'Pecho',
    ),
  ];

  @override
  Future<int> getPendingOutboxCount() async => 0;

  @override
  Future<void> saveActiveSession(WorkoutSession session) async {
    active = session;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  WorkoutSession buildInitialSession() {
    return WorkoutSession.fromDay(
      localId: 'local-widget-1',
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
                equipamiento: 'Barra',
                grupoMuscular: 'Pecho',
                series: 2,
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

  testWidgets(
    'renderiza sesión activa, inicia descanso al tildar serie y valida RF-13 al finalizar',
    (tester) async {
      final fakeRepo = _FakeWorkoutRepository()..active = buildInitialSession();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workoutRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SesionEntrenamientoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Día 1'), findsOneWidget);
      expect(find.text('Press Banca'), findsOneWidget);
      expect(find.text('90s'), findsOneWidget);

      // Pulsar Finalizar sin series completas dispara diálogo RF-13 con el bloque pendiente
      await tester.tap(find.text('Finalizar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bloque A: Press Banca'), findsOneWidget);

      // Cerrar diálogo de finalizar
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Tildar primera serie arranca el temporizador de descanso (aún no está Completado porque son 2 series)
      await tester.tap(find.byTooltip('Marcar serie completada').first);
      await tester.pump();
      expect(find.text('Detener'), findsOneWidget);
      expect(find.text('Completado'), findsNothing);

      // Eliminar la segunda serie solicita confirmación vía ActionConfirmationDialog
      await tester.tap(find.byTooltip('Eliminar serie').last);
      await tester.pumpAndSettle();
      expect(find.text('Eliminar serie'), findsOneWidget);
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      expect(find.text('Completado'), findsOneWidget);

      // Botón Omitir directo en la tarjeta visible
      expect(find.text('Omitir'), findsOneWidget);

      // PopScope bloquea retroceso directo salvo Finalizar o Cancelar
      final popScope = tester.widget<PopScope>(
        find.byWidgetPredicate((w) => w is PopScope),
      );
      expect(popScope.canPop, isFalse);

      // Detener descanso para limpiar timers antes de cerrar el test
      await tester.tap(find.text('Detener'));
      await tester.pump();
    },
  );
}
