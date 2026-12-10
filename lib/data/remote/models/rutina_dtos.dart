import '../../../domain/entities/rutina_entities.dart';

int _requireInt(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) {
    final parsed = int.tryParse(raw.trim());
    if (parsed != null) return parsed;
  }
  throw FormatException('Campo entero obligatorio ausente o inválido: $key');
}

double _requireDouble(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  if (raw is String) {
    final parsed = double.tryParse(raw.trim());
    if (parsed != null) return parsed;
  }
  throw FormatException('Campo numérico obligatorio ausente o inválido: $key');
}

String _requireString(Map<String, dynamic> json, String key) {
  final raw = json[key]?.toString().trim();
  if (raw == null || raw.isEmpty) {
    throw FormatException('Campo texto obligatorio ausente o vacío: $key');
  }
  return raw;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final raw = json[key]?.toString().trim();
  if (raw == null || raw.isEmpty) return null;
  return raw;
}

/// DTO de resumen de rutina mapeado contra `public.obtener_rutinas_alumno` y caché JSON.
final class RutinaDto {
  final int idRutina;
  final String nombreRutina;
  final String? fechaCreacionIso;
  final int totalDias;

  const RutinaDto({
    required this.idRutina,
    required this.nombreRutina,
    required this.totalDias,
    this.fechaCreacionIso,
  });

  /// Parsea un objeto JSON proveniente de PostgREST o de la caché local `Hive`.
  factory RutinaDto.fromJson(Map<String, dynamic> json) {
    return RutinaDto(
      idRutina: _requireInt(json, 'id_rutina'),
      nombreRutina: _requireString(json, 'nombre_rutina'),
      fechaCreacionIso: _optionalString(json, 'fecha_creacion'),
      totalDias: json['total_dias'] == null
          ? 0
          : _requireInt(json, 'total_dias'),
    );
  }

  /// Construye un [RutinaDto] desde la entidad de dominio [entity].
  factory RutinaDto.fromEntity(Rutina entity) {
    return RutinaDto(
      idRutina: entity.idRutina,
      nombreRutina: entity.nombreRutina,
      fechaCreacionIso: entity.fechaCreacion?.toUtc().toIso8601String(),
      totalDias: entity.totalDias,
    );
  }

  /// Serializa el DTO a un mapa JSON estándar para persistencia en caché.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_rutina': idRutina,
      'nombre_rutina': nombreRutina,
      'fecha_creacion': fechaCreacionIso,
      'total_dias': totalDias,
    };
  }

  /// Convierte el DTO en entidad de dominio [Rutina].
  Rutina toEntity() {
    DateTime? parsedDate;
    if (fechaCreacionIso != null) {
      final raw = DateTime.tryParse(fechaCreacionIso!);
      if (raw != null) {
        parsedDate = DateTime.utc(raw.year, raw.month, raw.day);
      }
    }
    return Rutina(
      idRutina: idRutina,
      nombreRutina: nombreRutina,
      fechaCreacion: parsedDate,
      totalDias: totalDias,
    );
  }
}

/// DTO de estructura anidada mapeado contra `public.obtener_estructura_rutina`.
final class EstructuraRutinaDto {
  final int idRutina;
  final String nombreRutina;
  final List<DiaRutinaDto> dias;

  const EstructuraRutinaDto({
    required this.idRutina,
    required this.nombreRutina,
    required this.dias,
  });

  /// Parsea el JSON anidado validando identificadores requeridos.
  factory EstructuraRutinaDto.fromJson(Map<String, dynamic> json) {
    final rawDias = json['dias'];
    final diasList = rawDias is List
        ? rawDias
              .whereType<Map>()
              .map((m) => DiaRutinaDto.fromJson(Map<String, dynamic>.from(m)))
              .toList(growable: false)
        : const <DiaRutinaDto>[];

    return EstructuraRutinaDto(
      idRutina: _requireInt(json, 'id_rutina'),
      nombreRutina: _requireString(json, 'nombre_rutina'),
      dias: diasList,
    );
  }

  /// Serializa toda la jerarquía de la rutina a JSON para caché offline.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_rutina': idRutina,
      'nombre_rutina': nombreRutina,
      'dias': dias.map((d) => d.toJson()).toList(growable: false),
    };
  }

  /// Convierte el DTO jerárquico en la entidad [RutinaEstructura].
  RutinaEstructura toEntity() {
    return RutinaEstructura(
      idRutina: idRutina,
      nombreRutina: nombreRutina,
      dias: dias.map((d) => d.toEntity()).toList(growable: false),
    );
  }
}

/// DTO de día de rutina publicado dentro de [EstructuraRutinaDto].
final class DiaRutinaDto {
  final int idDia;
  final int idRutina;
  final String nombreDia;
  final int orden;
  final List<BloqueRutinaDto> bloques;

  const DiaRutinaDto({
    required this.idDia,
    required this.idRutina,
    required this.nombreDia,
    required this.orden,
    required this.bloques,
  });

  /// Parsea un día y sus bloques anidados.
  factory DiaRutinaDto.fromJson(Map<String, dynamic> json) {
    final rawBloques = json['bloques'];
    final bloquesList = rawBloques is List
        ? rawBloques
              .whereType<Map>()
              .map(
                (m) => BloqueRutinaDto.fromJson(Map<String, dynamic>.from(m)),
              )
              .toList(growable: false)
        : const <BloqueRutinaDto>[];

    return DiaRutinaDto(
      idDia: _requireInt(json, 'id_dia'),
      idRutina: _requireInt(json, 'id_rutina'),
      nombreDia: _requireString(json, 'nombre_dia'),
      orden: json['orden'] == null ? 0 : _requireInt(json, 'orden'),
      bloques: bloquesList,
    );
  }

  /// Serializa el día y sus bloques a JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_dia': idDia,
      'id_rutina': idRutina,
      'nombre_dia': nombreDia,
      'orden': orden,
      'bloques': bloques.map((b) => b.toJson()).toList(growable: false),
    };
  }

  /// Convierte el DTO en entidad [DiaRutina].
  DiaRutina toEntity() {
    return DiaRutina(
      idDia: idDia,
      idRutina: idRutina,
      nombreDia: nombreDia,
      orden: orden,
      bloques: bloques.map((b) => b.toEntity()).toList(growable: false),
    );
  }
}

/// DTO de bloque de ejercicios dentro de [DiaRutinaDto].
final class BloqueRutinaDto {
  final int idBloque;
  final int idDia;
  final String nombre;
  final int orden;
  final List<EjercicioRutinaDto> ejercicios;

  const BloqueRutinaDto({
    required this.idBloque,
    required this.idDia,
    required this.nombre,
    required this.orden,
    required this.ejercicios,
  });

  /// Parsea un bloque y sus ejercicios prescritos.
  factory BloqueRutinaDto.fromJson(Map<String, dynamic> json) {
    final rawEjercicios = json['ejercicios'];
    final ejerciciosList = rawEjercicios is List
        ? rawEjercicios
              .whereType<Map>()
              .map(
                (m) =>
                    EjercicioRutinaDto.fromJson(Map<String, dynamic>.from(m)),
              )
              .toList(growable: false)
        : const <EjercicioRutinaDto>[];

    return BloqueRutinaDto(
      idBloque: _requireInt(json, 'id_bloque'),
      idDia: _requireInt(json, 'id_dia'),
      nombre: _requireString(json, 'nombre'),
      orden: json['orden'] == null ? 0 : _requireInt(json, 'orden'),
      ejercicios: ejerciciosList,
    );
  }

  /// Serializa el bloque y su lista de ejercicios a JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_bloque': idBloque,
      'id_dia': idDia,
      'nombre': nombre,
      'orden': orden,
      'ejercicios': ejercicios.map((e) => e.toJson()).toList(growable: false),
    };
  }

  /// Convierte el DTO en entidad [BloqueRutina].
  BloqueRutina toEntity() {
    return BloqueRutina(
      idBloque: idBloque,
      idDia: idDia,
      nombre: nombre,
      orden: orden,
      ejercicios: ejercicios.map((e) => e.toEntity()).toList(growable: false),
    );
  }
}

/// DTO de ejercicio prescrito dentro de [BloqueRutinaDto].
final class EjercicioRutinaDto {
  final int idDetalle;
  final int idEjercicio;
  final String nombre;
  final String? grupoMuscular;
  final String? equipamiento;
  final int series;
  final String repeticiones;
  final String? observaciones;
  final int orden;

  const EjercicioRutinaDto({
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

  /// Parsea un ejercicio tolerando `grupo_muscular`, `equipamiento` y `observaciones` nulos.
  factory EjercicioRutinaDto.fromJson(Map<String, dynamic> json) {
    return EjercicioRutinaDto(
      idDetalle: _requireInt(json, 'id_detalle'),
      idEjercicio: _requireInt(json, 'id_ejercicio'),
      nombre: _requireString(json, 'nombre'),
      grupoMuscular: _optionalString(json, 'grupo_muscular'),
      equipamiento: _optionalString(json, 'equipamiento'),
      series: _requireInt(json, 'series'),
      repeticiones: _requireString(json, 'repeticiones'),
      observaciones: _optionalString(json, 'observaciones'),
      orden: json['orden'] == null ? 0 : _requireInt(json, 'orden'),
    );
  }

  /// Serializa el ejercicio a JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_detalle': idDetalle,
      'id_ejercicio': idEjercicio,
      'nombre': nombre,
      'grupo_muscular': grupoMuscular,
      'equipamiento': equipamiento,
      'series': series,
      'repeticiones': repeticiones,
      'observaciones': observaciones,
      'orden': orden,
    };
  }

  /// Convierte el DTO en entidad [EjercicioRutina].
  EjercicioRutina toEntity() {
    return EjercicioRutina(
      idDetalle: idDetalle,
      idEjercicio: idEjercicio,
      nombre: nombre,
      grupoMuscular: grupoMuscular,
      equipamiento: equipamiento,
      series: series,
      repeticiones: repeticiones,
      observaciones: observaciones,
      orden: orden,
    );
  }
}

/// DTO de última carga mapeado contra `public.obtener_ultimas_cargas`.
final class UltimaCargaDto {
  final int idEjercicio;
  final double ultimoPesoKg;
  final int ultimasRepeticiones;
  final String fechaRegistroIso;

  const UltimaCargaDto({
    required this.idEjercicio,
    required this.ultimoPesoKg,
    required this.ultimasRepeticiones,
    required this.fechaRegistroIso,
  });

  /// Parsea una fila de `obtener_ultimas_cargas` soportando `numeric(5,2)` como `num` o `String`.
  factory UltimaCargaDto.fromJson(Map<String, dynamic> json) {
    return UltimaCargaDto(
      idEjercicio: _requireInt(json, 'id_ejercicio'),
      ultimoPesoKg: _requireDouble(json, 'ultimo_peso_kg'),
      ultimasRepeticiones: _requireInt(json, 'ultimas_repeticiones'),
      fechaRegistroIso: _requireString(json, 'fecha_registro'),
    );
  }

  /// Serializa el DTO a JSON para persistencia local.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id_ejercicio': idEjercicio,
      'ultimo_peso_kg': ultimoPesoKg,
      'ultimas_repeticiones': ultimasRepeticiones,
      'fecha_registro': fechaRegistroIso,
    };
  }

  /// Convierte el DTO en entidad [UltimaCarga].
  UltimaCarga toEntity() {
    final parsed =
        DateTime.tryParse(fechaRegistroIso)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return UltimaCarga(
      idEjercicio: idEjercicio,
      ultimoPesoKg: ultimoPesoKg,
      ultimasRepeticiones: ultimasRepeticiones,
      fechaRegistro: parsed,
    );
  }
}
