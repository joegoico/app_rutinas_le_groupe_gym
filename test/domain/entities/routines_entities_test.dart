import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';

void main() {
  group('Entidades del Catálogo de Rutinas', () {
    test('Rutina soporta igualdad por valor y copyWith para renombrado', () {
      final a = Rutina(
        idRutina: 262,
        nombreRutina: 'Ygritte',
        fechaCreacion: DateTime.utc(2026, 11, 17),
        totalDias: 3,
      );
      final b = Rutina(
        idRutina: 262,
        nombreRutina: 'Ygritte',
        fechaCreacion: DateTime.utc(2026, 11, 17),
        totalDias: 3,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));

      final renamed = a.copyWith(nombreRutina: 'Hipertrofia Noviembre');
      expect(renamed.nombreRutina, 'Hipertrofia Noviembre');
      expect(renamed.idRutina, 262);
      expect(renamed.totalDias, 3);
    });

    test('EjercicioRutina construye subtituloTecnico omitiendo nulos', () {
      const ambos = EjercicioRutina(
        idDetalle: 1,
        idEjercicio: 20,
        nombre: 'Press Banca',
        grupoMuscular: 'Pecho',
        equipamiento: 'Barra olímpica',
        series: 3,
        repeticiones: '12-10-8',
        observaciones: 'Controlar bajada',
        orden: 0,
      );
      const soloGrupo = EjercicioRutina(
        idDetalle: 2,
        idEjercicio: 21,
        nombre: 'Press Inclinado',
        grupoMuscular: 'Pecho',
        equipamiento: null,
        series: 3,
        repeticiones: '10',
        observaciones: null,
        orden: 1,
      );
      const ninguno = EjercicioRutina(
        idDetalle: 3,
        idEjercicio: 22,
        nombre: 'Abdominal barquito',
        grupoMuscular: null,
        equipamiento: null,
        series: 3,
        repeticiones: '15',
        observaciones: null,
        orden: 2,
      );

      expect(ambos.subtituloTecnico, 'Pecho · Barra olímpica');
      expect(soloGrupo.subtituloTecnico, 'Pecho');
      expect(ninguno.subtituloTecnico, isNull);
    });

    test('DiaRutina y RutinaEstructura calculan conteos e IDs únicos de ejercicios', () {
      const ej1 = EjercicioRutina(
        idDetalle: 10,
        idEjercicio: 305,
        nombre: 'Máquina de pecho',
        grupoMuscular: 'Pecho',
        series: 3,
        repeticiones: '12-10-8',
        orden: 0,
      );
      const ej2 = EjercicioRutina(
        idDetalle: 11,
        idEjercicio: 161,
        nombre: 'Sentadilla',
        grupoMuscular: 'Piernas',
        series: 3,
        repeticiones: '10',
        orden: 1,
      );
      const bloque = BloqueRutina(
        idBloque: 2531,
        idDia: 822,
        nombre: 'Bloque 1',
        orden: 0,
        ejercicios: [ej1, ej2],
      );
      const dia = DiaRutina(
        idDia: 822,
        idRutina: 262,
        nombreDia: 'Día 1',
        orden: 0,
        bloques: [bloque],
      );
      const estructura = RutinaEstructura(
        idRutina: 262,
        nombreRutina: 'Ygritte',
        dias: [dia],
      );

      expect(dia.numeroDia, 1);
      expect(dia.totalEjercicios, 2);
      expect(estructura.allExerciseIds, [305, 161]);
    });

    test('UltimaCarga formatea enteros sin decimales y conserva decimales reales', () {
      final entera = UltimaCarga(
        idEjercicio: 305,
        ultimoPesoKg: 60.0,
        ultimasRepeticiones: 10,
        fechaRegistro: DateTime.utc(2026, 11, 28),
      );
      final decimal = UltimaCarga(
        idEjercicio: 161,
        ultimoPesoKg: 62.5,
        ultimasRepeticiones: 8,
        fechaRegistro: DateTime.utc(2026, 11, 28),
      );

      expect(entera.pesoFormateado, '60 kg');
      expect(decimal.pesoFormateado, '62.5 kg');
    });

    test('CatalogResult identifica origen remoto vs caché', () {
      const remoteRes = CatalogResult<int>(data: 1, origin: DataOrigin.remote);
      final cacheRes = CatalogResult<int>(
        data: 1,
        origin: DataOrigin.cache,
        cachedAt: DateTime.utc(2026, 12, 3, 22, 0),
      );

      expect(remoteRes.isFromCache, isFalse);
      expect(cacheRes.isFromCache, isTrue);
    });
  });
}
