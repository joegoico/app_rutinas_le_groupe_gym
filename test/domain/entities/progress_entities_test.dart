import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/domain/entities/progress_entities.dart';

void main() {
  group('RecordedSetEntry & Epley 1RM', () {
    test('calcula 1RM con fórmula de Epley para reps = 0, 1 y > 1', () {
      final zeroReps = RecordedSetEntry(
        idSerie: 1,
        idSesion: 10,
        idEjercicio: 305,
        nombreEjercicio: 'Press Banca',
        numeroSerie: 1,
        pesoKg: 80,
        repeticiones: 0,
        fecha: DateTime.utc(2026, 12, 1),
      );
      expect(zeroReps.estimated1Rm, 0.0);

      final oneRep = RecordedSetEntry(
        idSerie: 2,
        idSesion: 10,
        idEjercicio: 305,
        nombreEjercicio: 'Press Banca',
        numeroSerie: 1,
        pesoKg: 100,
        repeticiones: 1,
        fecha: DateTime.utc(2026, 12, 1),
      );
      expect(oneRep.estimated1Rm, 100.0);

      final sixReps = RecordedSetEntry(
        idSerie: 3,
        idSesion: 10,
        idEjercicio: 305,
        nombreEjercicio: 'Press Banca',
        numeroSerie: 1,
        pesoKg: 85,
        repeticiones: 6,
        fecha: DateTime.utc(2026, 12, 1),
      );
      // 85 * (1 + 6/30) = 85 * 1.2 = 102.0
      expect(sixReps.estimated1Rm, closeTo(102.0, 0.01));
    });
  });

  group('ExerciseProgressSummary', () {
    test('ordena ejercicios por actividad reciente, calcula PR y filtra rangos temporales', () {
      final entries = [
        RecordedSetEntry(
          idSerie: 1,
          idSesion: 1,
          idEjercicio: 305,
          nombreEjercicio: 'Press Banca',
          numeroSerie: 1,
          pesoKg: 70,
          repeticiones: 10,
          fecha: DateTime.utc(2026, 8, 1),
        ),
        RecordedSetEntry(
          idSerie: 2,
          idSesion: 2,
          idEjercicio: 305,
          nombreEjercicio: 'Press Banca',
          numeroSerie: 1,
          pesoKg: 85,
          repeticiones: 6,
          fecha: DateTime.utc(2026, 11, 20),
        ),
        RecordedSetEntry(
          idSerie: 3,
          idSesion: 2,
          idEjercicio: 305,
          nombreEjercicio: 'Press Banca',
          numeroSerie: 2,
          pesoKg: 80,
          repeticiones: 8,
          fecha: DateTime.utc(2026, 11, 20),
        ),
        RecordedSetEntry(
          idSerie: 4,
          idSesion: 3,
          idEjercicio: 161,
          nombreEjercicio: 'Remo con Barra',
          numeroSerie: 1,
          pesoKg: 90,
          repeticiones: 8,
          fecha: DateTime.utc(2026, 12, 4),
        ),
      ];

      final summaries = ExerciseProgressSummary.buildFromEntries(entries);
      expect(summaries, hasLength(2));
      // Más reciente primero: Remo con Barra (4 Dic) antes que Press Banca (20 Nov)
      expect(summaries.first.nombreEjercicio, 'Remo con Barra');
      expect(summaries.last.nombreEjercicio, 'Press Banca');

      final bench = summaries.last;
      expect(bench.personalRecord.pesoKg, 85.0);
      expect(bench.personalRecord.repeticiones, 6);
      expect(bench.sessions.first.isPrSession, isTrue);

      final now = DateTime.utc(2026, 12, 6);
      final pts1M = bench.pointsFor(
        ProgressMetric.weight,
        ProgressTimeframe.oneMonth,
        now: now,
      );
      expect(pts1M, hasLength(1));
      expect(pts1M.single.value, 85.0);

      final ptsAllReps = bench.pointsFor(
        ProgressMetric.repsVolume,
        ProgressTimeframe.all,
        now: now,
      );
      expect(ptsAllReps.map((p) => p.value), [10.0, 14.0]);
    });
  });
}
