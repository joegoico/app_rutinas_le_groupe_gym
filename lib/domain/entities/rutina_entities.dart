import 'package:flutter/foundation.dart';

/// Resumen de una rutina asignada al alumno (`"public"."Rutinas"` con `es_borrador = false`).
final class Rutina {
  /// Identificador primario (`"Rutinas"."id_rutina"`).
  final int idRutina;

  /// Nombre visible y editable por el alumno (`"Rutinas"."nombre_rutina"`).
  final String nombreRutina;

  /// Fecha de creación registrada en el sistema (`"Rutinas"."fecha_creacion"`).
  final DateTime? fechaCreacion;

  /// Cantidad de días publicados disponibles para entrenar (`"Dias_Rutina"."publicado" = true`).
  final int totalDias;

  const Rutina({
    required this.idRutina,
    required this.nombreRutina,
    required this.totalDias,
    this.fechaCreacion,
  });

  /// Crea una copia inmutable actualizando campos puntuales (p. ej. tras renombrar).
  Rutina copyWith({
    int? idRutina,
    String? nombreRutina,
    DateTime? fechaCreacion,
    int? totalDias,
  }) {
    return Rutina(
      idRutina: idRutina ?? this.idRutina,
      nombreRutina: nombreRutina ?? this.nombreRutina,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      totalDias: totalDias ?? this.totalDias,
    );
  }

  /// Compara igualdad por valor entre dos instancias de [Rutina].
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Rutina &&
        other.idRutina == idRutina &&
        other.nombreRutina == nombreRutina &&
        other.fechaCreacion == fechaCreacion &&
        other.totalDias == totalDias;
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode =>
      Object.hash(idRutina, nombreRutina, fechaCreacion, totalDias);
}

/// Árbol completo de días, bloques y ejercicios publicados de una rutina (`RF-06`).
final class RutinaEstructura {
  final int idRutina;
  final String nombreRutina;
  final List<DiaRutina> dias;

  const RutinaEstructura({
    required this.idRutina,
    required this.nombreRutina,
    required this.dias,
  });

  /// Extrae todos los `id_ejercicio` únicos presentes en los días publicados de la rutina.
  List<int> get allExerciseIds {
    final ids = <int>{};
    for (final dia in dias) {
      for (final bloque in dia.bloques) {
        for (final ej in bloque.ejercicios) {
          ids.add(ej.idEjercicio);
        }
      }
    }
    return ids.toList(growable: false);
  }

  /// Crea una copia inmutable actualizando p. ej. `nombreRutina`.
  RutinaEstructura copyWith({
    int? idRutina,
    String? nombreRutina,
    List<DiaRutina>? dias,
  }) {
    return RutinaEstructura(
      idRutina: idRutina ?? this.idRutina,
      nombreRutina: nombreRutina ?? this.nombreRutina,
      dias: dias ?? this.dias,
    );
  }

  /// Compara igualdad estructural profunda.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RutinaEstructura &&
        other.idRutina == idRutina &&
        other.nombreRutina == nombreRutina &&
        listEquals(other.dias, dias);
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode => Object.hash(idRutina, nombreRutina, Object.hashAll(dias));
}

/// Día de entrenamiento publicado dentro de una rutina (`"public"."Dias_Rutina"`).
final class DiaRutina {
  final int idDia;
  final int idRutina;
  final String nombreDia;
  final int orden;
  final List<BloqueRutina> bloques;

  const DiaRutina({
    required this.idDia,
    required this.idRutina,
    required this.nombreDia,
    required this.orden,
    required this.bloques,
  });

  /// Número correlativo base 1 para mostrar en la insignia de fila (`orden + 1`).
  int get numeroDia => orden + 1;

  /// Cantidad total de ejercicios prescritos sumando todos los bloques del día.
  int get totalEjercicios {
    var count = 0;
    for (final b in bloques) {
      count += b.ejercicios.length;
    }
    return count;
  }

  /// Compara igualdad estructural profunda.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DiaRutina &&
        other.idDia == idDia &&
        other.idRutina == idRutina &&
        other.nombreDia == nombreDia &&
        other.orden == orden &&
        listEquals(other.bloques, bloques);
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode =>
      Object.hash(idDia, idRutina, nombreDia, orden, Object.hashAll(bloques));
}

/// Bloque de ejercicios dentro de un día (`"public"."Bloques_Rutina"`).
final class BloqueRutina {
  final int idBloque;
  final int idDia;
  final String nombre;
  final int orden;
  final List<EjercicioRutina> ejercicios;

  const BloqueRutina({
    required this.idBloque,
    required this.idDia,
    required this.nombre,
    required this.orden,
    required this.ejercicios,
  });

  /// Compara igualdad estructural profunda.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BloqueRutina &&
        other.idBloque == idBloque &&
        other.idDia == idDia &&
        other.nombre == nombre &&
        other.orden == orden &&
        listEquals(other.ejercicios, ejercicios);
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode =>
      Object.hash(idBloque, idDia, nombre, orden, Object.hashAll(ejercicios));
}

/// Ejercicio prescrito dentro de un bloque (`"Rutina_Ejercicios"` + `"Ejercicios"`).
final class EjercicioRutina {
  final int idDetalle;
  final int idEjercicio;
  final String nombre;
  final String? grupoMuscular;
  final String? equipamiento;
  final int series;
  final String repeticiones;
  final String? observaciones;
  final int orden;

  const EjercicioRutina({
    required this.idDetalle,
    required this.idEjercicio,
    required this.nombre,
    required this.series,
    required this.repeticiones,
    required this.orden,
    this.grupoMuscular,
    this.equipamiento,
    this.observaciones,
  });

  /// Construye la línea secundaria `Grupo muscular · Equipamiento` omitiendo valores nulos/vacíos.
  String? get subtituloTecnico {
    final parts = <String>[
      if (grupoMuscular != null && grupoMuscular!.trim().isNotEmpty)
        grupoMuscular!.trim(),
      if (equipamiento != null && equipamiento!.trim().isNotEmpty)
        equipamiento!.trim(),
    ];
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  /// Prescripción compacta para lectura rápida en sala (`"3 × 12-10-8"`).
  String get objetivoPrescrito => '$series × $repeticiones';

  /// Compara igualdad por valor entre dos instancias de [EjercicioRutina].
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EjercicioRutina &&
        other.idDetalle == idDetalle &&
        other.idEjercicio == idEjercicio &&
        other.nombre == nombre &&
        other.grupoMuscular == grupoMuscular &&
        other.equipamiento == equipamiento &&
        other.series == series &&
        other.repeticiones == repeticiones &&
        other.observaciones == observaciones &&
        other.orden == orden;
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode => Object.hash(
    idDetalle,
    idEjercicio,
    nombre,
    grupoMuscular,
    equipamiento,
    series,
    repeticiones,
    observaciones,
    orden,
  );
}

/// Último registro histórico de carga levantada por el alumno en un ejercicio (`"Series_Registro"`).
final class UltimaCarga {
  final int idEjercicio;
  final double ultimoPesoKg;
  final int ultimasRepeticiones;
  final DateTime fechaRegistro;

  const UltimaCarga({
    required this.idEjercicio,
    required this.ultimoPesoKg,
    required this.ultimasRepeticiones,
    required this.fechaRegistro,
  });

  /// Formatea el peso sin decimales superfluos (`60 kg` vs `62.5 kg`).
  String get pesoFormateado {
    final isWhole = ultimoPesoKg == ultimoPesoKg.truncateToDouble();
    final numberText = isWhole
        ? ultimoPesoKg.toInt().toString()
        : ultimoPesoKg.toStringAsFixed(
            ultimoPesoKg * 10 == (ultimoPesoKg * 10).truncateToDouble() ? 1 : 2,
          );
    return '$numberText kg';
  }

  /// Compara igualdad por valor entre instancias de [UltimaCarga].
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UltimaCarga &&
        other.idEjercicio == idEjercicio &&
        other.ultimoPesoKg == ultimoPesoKg &&
        other.ultimasRepeticiones == ultimasRepeticiones &&
        other.fechaRegistro == fechaRegistro;
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode => Object.hash(
    idEjercicio,
    ultimoPesoKg,
    ultimasRepeticiones,
    fechaRegistro,
  );
}
