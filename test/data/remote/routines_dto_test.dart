import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/data/remote/models/rutina_dtos.dart';

void main() {
  group('DTOs del Catálogo de Rutinas (Mapeo PostgreSQL)', () {
    test('RutinaDto parsea payload real de obtener_rutinas_alumno y hace round-trip', () {
      final json = <String, dynamic>{
        'id_rutina': 253,
        'nombre_rutina': 'picante3',
        'fecha_creacion': '2026-11-17',
        'total_dias': 2,
      };

      final dto = RutinaDto.fromJson(json);
      final entity = dto.toEntity();

      expect(entity.idRutina, 253);
      expect(entity.nombreRutina, 'picante3');
      expect(entity.fechaCreacion, DateTime.utc(2026, 11, 17));
      expect(entity.totalDias, 2);

      final roundTrip = RutinaDto.fromJson(dto.toJson()).toEntity();
      expect(roundTrip, equals(entity));
    });

    test('EstructuraRutinaDto parsea JSON anidado real con campos opcionales nulos', () {
      final json = <String, dynamic>{
        'id_rutina': 262,
        'nombre_rutina': 'Ygritte',
        'dias': [
          {
            'id_dia': 822,
            'id_rutina': 262,
            'nombre_dia': 'Día 1: E+Z.M+P.A',
            'orden': 0,
            'bloques': [
              {
                'id_bloque': 2531,
                'id_dia': 822,
                'nombre': 'Bloque 1',
                'orden': 0,
                'ejercicios': [
                  {
                    'id_detalle': 6657,
                    'id_ejercicio': 305,
                    'nombre': 'maquina de pecho',
                    'grupo_muscular': 'Pecho',
                    'equipamiento': null,
                    'series': 3,
                    'repeticiones': '12-10-8',
                    'observaciones': null,
                    'orden': 0,
                  },
                  {
                    'id_detalle': 6658,
                    'id_ejercicio': 477,
                    'nombre': 'Abd. inferior c/ peso',
                    'grupo_muscular': null,
                    'equipamiento': 'Mancuerna',
                    'series': 3,
                    'repeticiones': '15',
                    'observaciones': 'Pausa 1 seg arriba',
                    'orden': 1,
                  },
                ],
              },
            ],
          },
        ],
      };

      final dto = EstructuraRutinaDto.fromJson(json);
      final entity = dto.toEntity();

      expect(entity.idRutina, 262);
      expect(entity.nombreRutina, 'Ygritte');
      expect(entity.dias, hasLength(1));

      final dia = entity.dias.first;
      expect(dia.nombreDia, 'Día 1: E+Z.M+P.A');
      expect(dia.bloques, hasLength(1));

      final ej1 = dia.bloques.first.ejercicios[0];
      expect(ej1.nombre, 'maquina de pecho');
      expect(ej1.grupoMuscular, 'Pecho');
      expect(ej1.equipamiento, isNull);
      expect(ej1.repeticiones, '12-10-8');
      expect(ej1.observaciones, isNull);

      final ej2 = dia.bloques.first.ejercicios[1];
      expect(ej2.grupoMuscular, isNull);
      expect(ej2.equipamiento, 'Mancuerna');
      expect(ej2.observaciones, 'Pausa 1 seg arriba');

      final roundTrip = EstructuraRutinaDto.fromJson(dto.toJson()).toEntity();
      expect(roundTrip.idRutina, entity.idRutina);
      expect(
        roundTrip.dias.first.bloques.first.ejercicios.length,
        2,
      );
    });

    test('UltimaCargaDto soporta numeric devuelto como num o String desde PostgreSQL', () {
      final fromNum = UltimaCargaDto.fromJson(const {
        'id_ejercicio': 305,
        'ultimo_peso_kg': 62.5,
        'ultimas_repeticiones': 10,
        'fecha_registro': '2026-11-28T19:30:00Z',
      }).toEntity();

      final fromStringNumeric = UltimaCargaDto.fromJson(const {
        'id_ejercicio': 161,
        'ultimo_peso_kg': '80.00',
        'ultimas_repeticiones': 8,
        'fecha_registro': '2026-11-28T19:35:00Z',
      }).toEntity();

      expect(fromNum.ultimoPesoKg, 62.5);
      expect(fromNum.ultimasRepeticiones, 10);
      expect(fromStringNumeric.ultimoPesoKg, 80.0);
      expect(fromStringNumeric.ultimasRepeticiones, 8);
    });

    test('fromJson lanza FormatException cuando falta campo obligatorio', () {
      expect(
        () => RutinaDto.fromJson(const {'nombre_rutina': 'Sin ID'}),
        throwsFormatException,
      );
      expect(
        () => EstructuraRutinaDto.fromJson(const {'nombre_rutina': 'Sin ID'}),
        throwsFormatException,
      );
      expect(
        () => UltimaCargaDto.fromJson(const {'ultimo_peso_kg': 50}),
        throwsFormatException,
      );
    });
  });
}
