import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/entities/workout_entities.dart';

void main() {
  DiaRutina buildSampleDay() {
    return const DiaRutina(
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
              series: 3,
              repeticiones: '8-10',
              orden: 0,
            ),
            EjercicioRutina(
              idDetalle: 101,
              idEjercicio: 161,
              nombre: 'Remo con Barra',
              series: 2,
              repeticiones: '12',
              orden: 1,
            ),
          ],
        ),
      ],
    );
  }

  group('WorkoutSession', () {
    test('fromDay precarga últimas cargas y genera series iniciales', () {
      final start = DateTime.utc(2026, 12, 5, 20, 0);
      final session = WorkoutSession.fromDay(
        localId: 'local-1',
        idAlumno: 'alumno-1',
        idRutina: 262,
        nombreRutina: 'Ygritte',
        dia: buildSampleDay(),
        lastLoads: {
          305: UltimaCarga(
            idEjercicio: 305,
            ultimoPesoKg: 60.0,
            ultimasRepeticiones: 10,
            fechaRegistro: DateTime.utc(2026, 12, 1),
          ),
        },
        now: start,
      );

      final press = session.bloques.first.ejercicios.first;
      expect(press.series, hasLength(3));
      expect(press.series.first.pesoKg, 60.0);
      expect(press.series.first.repeticiones, 10);
      expect(press.series.first.completada, isFalse);

      final remo = session.bloques.first.ejercicios.last;
      expect(remo.series, hasLength(2));
      expect(remo.series.first.pesoKg, 0.0);
      expect(remo.series.first.repeticiones, 12);
    });

    test('elapsedSecondsAt respeta pausa y deltas absolutos', () {
      final start = DateTime.utc(2026, 12, 5, 20, 0, 0);
      final active = WorkoutSession.fromDay(
        localId: 'local-1',
        idAlumno: 'alumno-1',
        idRutina: 262,
        nombreRutina: 'Ygritte',
        dia: buildSampleDay(),
        lastLoads: const {},
        now: start,
      );

      expect(active.elapsedSecondsAt(start.add(const Duration(seconds: 95))), 95);

      final paused = active.copyWith(
        status: WorkoutSessionStatus.paused,
        accumulatedSeconds: 95,
        clearLastResumedAt: true,
      );
      expect(
        paused.elapsedSecondsAt(start.add(const Duration(minutes: 10))),
        95,
      );
    });

    test('incompleteBlockSummaries exige todas las series completadas e ignora omitidos (RF-13)', () {
      final session = WorkoutSession.fromDay(
        localId: 'local-1',
        idAlumno: 'alumno-1',
        idRutina: 262,
        nombreRutina: 'Ygritte',
        dia: buildSampleDay(),
        lastLoads: const {},
        now: DateTime.utc(2026, 12, 5, 20, 0),
      );

      expect(session.incompleteBlockSummaries, [
        'Bloque A: Press Banca (0/3 series)',
        'Bloque A: Remo con Barra (0/2 series)',
      ]);

      // 1 de 2 series marcada sigue siendo incompleto
      final partial = session.copyWith(
        bloques: [
          session.bloques.first.copyWith(
            ejercicios: [
              session.bloques.first.ejercicios.first.copyWith(
                series: const [
                  WorkoutSet(
                    numeroSerie: 1,
                    pesoKg: 60,
                    repeticiones: 10,
                    completada: true,
                  ),
                  WorkoutSet(
                    numeroSerie: 2,
                    pesoKg: 60,
                    repeticiones: 10,
                    completada: false,
                  ),
                ],
              ),
              session.bloques.first.ejercicios.last.copyWith(omitido: true),
            ],
          ),
        ],
      );
      expect(partial.bloques.first.ejercicios.first.isFullyCompleted, isFalse);
      expect(partial.incompleteBlockSummaries, [
        'Bloque A: Press Banca (1/2 series)',
      ]);

      // Al completar todas las series restantes, queda terminado
      final completed = partial.copyWith(
        bloques: [
          partial.bloques.first.copyWith(
            ejercicios: [
              partial.bloques.first.ejercicios.first.copyWith(
                series: const [
                  WorkoutSet(
                    numeroSerie: 1,
                    pesoKg: 60,
                    repeticiones: 10,
                    completada: true,
                  ),
                ],
              ),
              partial.bloques.first.ejercicios.last,
            ],
          ),
        ],
      );
      expect(completed.bloques.first.ejercicios.first.isFullyCompleted, isTrue);
      expect(completed.incompleteBlockSummaries, isEmpty);
    });

    test('toSyncPayload incluye solo series completadas de ejercicios no omitidos y hace round-trip', () {
      final start = DateTime.utc(2026, 12, 5, 20, 0, 0);
      final base = WorkoutSession.fromDay(
        localId: 'local-1',
        idAlumno: 'alumno-1',
        idRutina: 262,
        nombreRutina: 'Ygritte',
        dia: buildSampleDay(),
        lastLoads: const {},
        now: start,
      );

      final withDone = base.copyWith(
        bloques: [
          base.bloques.first.copyWith(
            ejercicios: [
              base.bloques.first.ejercicios.first.copyWith(
                esSustitucionTemporal: true,
                series: const [
                  WorkoutSet(
                    numeroSerie: 1,
                    pesoKg: 62.5,
                    repeticiones: 8,
                    completada: true,
                  ),
                  WorkoutSet(
                    numeroSerie: 2,
                    pesoKg: 62.5,
                    repeticiones: 8,
                    completada: false,
                  ),
                ],
              ),
              base.bloques.first.ejercicios.last.copyWith(omitido: true),
            ],
          ),
        ],
      );

      final payload = withDone.toSyncPayload(
        finishedAt: start.add(const Duration(minutes: 40)),
      );
      expect(payload['id_dia'], 822);
      expect(payload['estado'], 'completada');
      expect(payload['duracion_segundos'], 2400);
      final series = payload['series'] as List<dynamic>;
      expect(series, hasLength(1));
      expect(series.first['id_ejercicio'], 305);
      expect(series.first['peso_kg'], 62.5);
      expect(series.first['es_sustitucion_temporal'], isTrue);

      final roundTrip = WorkoutSession.fromMap(withDone.toMap());
      expect(roundTrip.localId, withDone.localId);
      expect(roundTrip.bloques.first.ejercicios.first.esSustitucionTemporal, isTrue);
      expect(roundTrip.bloques.first.ejercicios.last.omitido, isTrue);
    });
  });
}
