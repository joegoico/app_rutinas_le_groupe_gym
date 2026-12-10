import '../../core/constants/workout_limits.dart';
import 'rutina_entities.dart';

/// Estado de ejecución de una sesión de entrenamiento activa en el dispositivo (`RF-08`).
enum WorkoutSessionStatus {
  /// Entrenamiento corriendo (cronómetro de duración efectivo sumando).
  active,

  /// Entrenamiento en pausa (duración efectiva congelada).
  paused,
}

/// Ejercicio del catálogo general disponible para sustitución temporal (`RF-11`).
final class CatalogExercise {
  /// Identificador único (`"Ejercicios"."id_ejercicio"`).
  final int idEjercicio;

  /// Nombre visible del ejercicio (`"Ejercicios"."nombre"`).
  final String nombre;

  /// Equipamiento opcional (`"Ejercicios"."equipamiento"`).
  final String? equipamiento;

  /// Grupo muscular principal opcional (`"Categorias_Ejercicio"."nombre"`).
  final String? grupoMuscular;

  const CatalogExercise({
    required this.idEjercicio,
    required this.nombre,
    this.equipamiento,
    this.grupoMuscular,
  });

  /// Reconstruye un [CatalogExercise] desde un mapa JSON persistido o remoto.
  factory CatalogExercise.fromMap(Map<String, dynamic> map) {
    return CatalogExercise(
      idEjercicio: (map['id_ejercicio'] as num).toInt(),
      nombre: map['nombre']?.toString() ?? '',
      equipamiento: map['equipamiento']?.toString(),
      grupoMuscular: map['grupo_muscular']?.toString(),
    );
  }

  /// Serializa el ejercicio a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'id_ejercicio': idEjercicio,
    'nombre': nombre,
    'equipamiento': equipamiento,
    'grupo_muscular': grupoMuscular,
  };
}

/// Serie individual editable dentro de una sesión activa (`RF-09`).
final class WorkoutSet {
  /// Número de serie 1-based (`"Series_Registro"."numero_serie"`).
  final int numeroSerie;

  /// Peso cargado en kilogramos (`"Series_Registro"."peso_kg"`).
  final double pesoKg;

  /// Repeticiones ejecutadas (`"Series_Registro"."repeticiones"`).
  final int repeticiones;

  /// Indica si el alumno marcó esta serie como completada.
  final bool completada;

  const WorkoutSet({
    required this.numeroSerie,
    required this.pesoKg,
    required this.repeticiones,
    this.completada = false,
  });

  /// Crea una copia inmutable actualizando selectivamente los campos provistos.
  WorkoutSet copyWith({
    int? numeroSerie,
    double? pesoKg,
    int? repeticiones,
    bool? completada,
  }) {
    return WorkoutSet(
      numeroSerie: numeroSerie ?? this.numeroSerie,
      pesoKg: pesoKg ?? this.pesoKg,
      repeticiones: repeticiones ?? this.repeticiones,
      completada: completada ?? this.completada,
    );
  }

  /// Reconstruye un [WorkoutSet] desde un mapa JSON persistido en `Hive`.
  factory WorkoutSet.fromMap(Map<String, dynamic> map) {
    return WorkoutSet(
      numeroSerie: (map['numero_serie'] as num).toInt(),
      pesoKg: (map['peso_kg'] as num?)?.toDouble() ?? 0.0,
      repeticiones: (map['repeticiones'] as num?)?.toInt() ?? 0,
      completada: map['completada'] == true,
    );
  }

  /// Serializa la serie a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'numero_serie': numeroSerie,
    'peso_kg': pesoKg,
    'repeticiones': repeticiones,
    'completada': completada,
  };
}

/// Ejercicio dentro de un bloque de la sesión activa, con soporte de sustitución/omisión temporal (`RF-11`).
final class WorkoutExercise {
  /// Identificador de detalle en `"Rutina_Ejercicios"` (`id_detalle`).
  final int idDetalle;

  /// Identificador del ejercicio efectivo a registrar (`"Ejercicios"."id_ejercicio"`).
  final int idEjercicio;

  /// Nombre visible del ejercicio efectivo.
  final String nombre;

  /// Equipamiento opcional.
  final String? equipamiento;

  /// Grupo muscular opcional.
  final String? grupoMuscular;

  /// Texto de repeticiones objetivo prescripto por el profesor (p. ej. `"10-12"`).
  final String repeticionesObjetivo;

  /// Observaciones opcionales del profesor.
  final String? observaciones;

  /// Último peso registrado históricamente (referencia visual).
  final double? ultimoPesoKg;

  /// Últimas repeticiones registradas históricamente (referencia visual).
  final int? ultimasRepeticiones;

  /// Indica si este ejercicio reemplazó temporalmente al original en esta sesión (`RF-11`).
  final bool esSustitucionTemporal;

  /// Indica si el alumno omitió temporalmente este ejercicio en esta sesión (`RF-11`).
  final bool omitido;

  /// Series editables del ejercicio.
  final List<WorkoutSet> series;

  const WorkoutExercise({
    required this.idDetalle,
    required this.idEjercicio,
    required this.nombre,
    this.equipamiento,
    this.grupoMuscular,
    required this.repeticionesObjetivo,
    this.observaciones,
    this.ultimoPesoKg,
    this.ultimasRepeticiones,
    this.esSustitucionTemporal = false,
    this.omitido = false,
    required this.series,
  });

  /// Retorna `true` si al menos una serie fue tildada como completada.
  bool get hasCompletedSets => series.any((s) => s.completada);

  /// Retorna `true` cuando todas las series del ejercicio están marcadas como completadas.
  bool get isFullyCompleted =>
      series.isNotEmpty && series.every((s) => s.completada);

  /// Cantidad de series marcadas como completadas.
  int get completedSetsCount => series.where((s) => s.completada).length;

  /// Crea una copia inmutable actualizando selectivamente los campos provistos.
  WorkoutExercise copyWith({
    int? idEjercicio,
    String? nombre,
    String? equipamiento,
    String? grupoMuscular,
    bool? esSustitucionTemporal,
    bool? omitido,
    List<WorkoutSet>? series,
  }) {
    return WorkoutExercise(
      idDetalle: idDetalle,
      idEjercicio: idEjercicio ?? this.idEjercicio,
      nombre: nombre ?? this.nombre,
      equipamiento: equipamiento ?? this.equipamiento,
      grupoMuscular: grupoMuscular ?? this.grupoMuscular,
      repeticionesObjetivo: repeticionesObjetivo,
      observaciones: observaciones,
      ultimoPesoKg: ultimoPesoKg,
      ultimasRepeticiones: ultimasRepeticiones,
      esSustitucionTemporal:
          esSustitucionTemporal ?? this.esSustitucionTemporal,
      omitido: omitido ?? this.omitido,
      series: series ?? this.series,
    );
  }

  /// Reconstruye un [WorkoutExercise] desde un mapa JSON persistido en `Hive`.
  factory WorkoutExercise.fromMap(Map<String, dynamic> map) {
    final rawSeries = map['series'] as List<dynamic>? ?? const [];
    return WorkoutExercise(
      idDetalle: (map['id_detalle'] as num).toInt(),
      idEjercicio: (map['id_ejercicio'] as num).toInt(),
      nombre: map['nombre']?.toString() ?? '',
      equipamiento: map['equipamiento']?.toString(),
      grupoMuscular: map['grupo_muscular']?.toString(),
      repeticionesObjetivo: map['repeticiones_objetivo']?.toString() ?? '',
      observaciones: map['observaciones']?.toString(),
      ultimoPesoKg: (map['ultimo_peso_kg'] as num?)?.toDouble(),
      ultimasRepeticiones: (map['ultimas_repeticiones'] as num?)?.toInt(),
      esSustitucionTemporal: map['es_sustitucion_temporal'] == true,
      omitido: map['omitido'] == true,
      series: rawSeries
          .whereType<Map>()
          .map((s) => WorkoutSet.fromMap(Map<String, dynamic>.from(s)))
          .toList(growable: false),
    );
  }

  /// Serializa el ejercicio a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'id_detalle': idDetalle,
    'id_ejercicio': idEjercicio,
    'nombre': nombre,
    'equipamiento': equipamiento,
    'grupo_muscular': grupoMuscular,
    'repeticiones_objetivo': repeticionesObjetivo,
    'observaciones': observaciones,
    'ultimo_peso_kg': ultimoPesoKg,
    'ultimas_repeticiones': ultimasRepeticiones,
    'es_sustitucion_temporal': esSustitucionTemporal,
    'omitido': omitido,
    'series': series.map((s) => s.toMap()).toList(growable: false),
  };
}

/// Bloque de ejercicios dentro de una sesión de entrenamiento activa.
final class WorkoutBlock {
  /// Identificador de bloque (`"Bloques_Rutina"."id_bloque"`).
  final int idBloque;

  /// Nombre visible del bloque (p. ej. `"Bloque A"`).
  final String nombre;

  /// Orden ascendente dentro del día.
  final int orden;

  /// Ejercicios que componen este bloque.
  final List<WorkoutExercise> ejercicios;

  const WorkoutBlock({
    required this.idBloque,
    required this.nombre,
    required this.orden,
    required this.ejercicios,
  });

  /// Crea una copia inmutable reemplazando [ejercicios].
  WorkoutBlock copyWith({List<WorkoutExercise>? ejercicios}) {
    return WorkoutBlock(
      idBloque: idBloque,
      nombre: nombre,
      orden: orden,
      ejercicios: ejercicios ?? this.ejercicios,
    );
  }

  /// Reconstruye un [WorkoutBlock] desde un mapa JSON persistido en `Hive`.
  factory WorkoutBlock.fromMap(Map<String, dynamic> map) {
    final rawEx = map['ejercicios'] as List<dynamic>? ?? const [];
    return WorkoutBlock(
      idBloque: (map['id_bloque'] as num).toInt(),
      nombre: map['nombre']?.toString() ?? '',
      orden: (map['orden'] as num?)?.toInt() ?? 0,
      ejercicios: rawEx
          .whereType<Map>()
          .map((e) => WorkoutExercise.fromMap(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }

  /// Serializa el bloque a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'id_bloque': idBloque,
    'nombre': nombre,
    'orden': orden,
    'ejercicios': ejercicios.map((e) => e.toMap()).toList(growable: false),
  };
}

/// Sesión de entrenamiento activa persistida en tiempo real en `Hive` (`RNF-01` / `RNF-02`).
final class WorkoutSession {
  /// UUID local generado al iniciar la sesión (clave de idempotencia del Outbox).
  final String localId;

  /// UUID del alumno propietario (`"Alumno"."id_alumno"`).
  final String idAlumno;

  /// Identificador de la rutina (`"Rutinas"."id_rutina"`).
  final int idRutina;

  /// Nombre visible de la rutina.
  final String nombreRutina;

  /// Identificador del día (`"Dias_Rutina"."id_dia"`).
  final int idDia;

  /// Nombre visible del día (p. ej. `"Día 1"`).
  final String nombreDia;

  /// Marca temporal UTC de inicio de la sesión (`fecha_inicio`).
  final DateTime startedAt;

  /// Estado actual (`active` o `paused`).
  final WorkoutSessionStatus status;

  /// Segundos acumulados en tramos previos antes de la última reanudación.
  final int accumulatedSeconds;

  /// Marca temporal UTC desde la cual corre el tramo activo actual (`null` si está pausada).
  final DateTime? lastResumedAt;

  /// Bloques y ejercicios con sus series editables.
  final List<WorkoutBlock> bloques;

  const WorkoutSession({
    required this.localId,
    required this.idAlumno,
    required this.idRutina,
    required this.nombreRutina,
    required this.idDia,
    required this.nombreDia,
    required this.startedAt,
    required this.status,
    required this.accumulatedSeconds,
    this.lastResumedAt,
    required this.bloques,
  });

  /// Crea una sesión inicial a partir de un [DiaRutina] y sus [lastLoads] precargadas (`RF-09`).
  factory WorkoutSession.fromDay({
    required String localId,
    required String idAlumno,
    required int idRutina,
    required String nombreRutina,
    required DiaRutina dia,
    required Map<int, UltimaCarga> lastLoads,
    DateTime? now,
  }) {
    final startUtc = (now ?? DateTime.now()).toUtc();
    final bloques = dia.bloques
        .map((bloque) {
          final ejercicios = bloque.ejercicios
              .map((ex) {
                final last = lastLoads[ex.idEjercicio];
                final defaultPeso = last?.ultimoPesoKg ?? 0.0;
                final defaultReps =
                    last?.ultimasRepeticiones ??
                    _parseInitialReps(ex.repeticiones);
                final count = ex.series > 0 ? ex.series : 1;

                final sets = List<WorkoutSet>.generate(
                  count,
                  (i) => WorkoutSet(
                    numeroSerie: i + 1,
                    pesoKg: defaultPeso,
                    repeticiones: defaultReps,
                    completada: false,
                  ),
                  growable: false,
                );

                return WorkoutExercise(
                  idDetalle: ex.idDetalle,
                  idEjercicio: ex.idEjercicio,
                  nombre: ex.nombre,
                  equipamiento: ex.equipamiento,
                  grupoMuscular: ex.grupoMuscular,
                  repeticionesObjetivo: ex.repeticiones,
                  observaciones: ex.observaciones,
                  ultimoPesoKg: last?.ultimoPesoKg,
                  ultimasRepeticiones: last?.ultimasRepeticiones,
                  series: sets,
                );
              })
              .toList(growable: false);

          return WorkoutBlock(
            idBloque: bloque.idBloque,
            nombre: bloque.nombre,
            orden: bloque.orden,
            ejercicios: ejercicios,
          );
        })
        .toList(growable: false);

    return WorkoutSession(
      localId: localId,
      idAlumno: idAlumno,
      idRutina: idRutina,
      nombreRutina: nombreRutina,
      idDia: dia.idDia,
      nombreDia: dia.nombreDia,
      startedAt: startUtc,
      status: WorkoutSessionStatus.active,
      accumulatedSeconds: 0,
      lastResumedAt: startUtc,
      bloques: bloques,
    );
  }

  /// Calcula la duración efectiva en segundos usando deltas absolutos (`RNF-07`).
  int elapsedSecondsAt(DateTime now) {
    if (status == WorkoutSessionStatus.paused || lastResumedAt == null) {
      return accumulatedSeconds;
    }
    final delta = now.toUtc().difference(lastResumedAt!.toUtc()).inSeconds;
    return accumulatedSeconds + (delta > 0 ? delta : 0);
  }

  /// Retorna descripciones legibles de bloques/ejercicios no omitidos sin todas sus series completadas (`RF-13`).
  List<String> get incompleteBlockSummaries {
    final pending = <String>[];
    for (final block in bloques) {
      for (final ex in block.ejercicios) {
        if (ex.omitido) continue;
        if (!ex.isFullyCompleted) {
          final done = ex.completedSetsCount;
          final total = ex.series.length;
          pending.add('${block.nombre}: ${ex.nombre} ($done/$total series)');
        }
      }
    }
    return pending;
  }

  /// Cantidad total de series tildadas como completadas (excluyendo ejercicios omitidos).
  int get totalCompletedSets {
    var count = 0;
    for (final block in bloques) {
      for (final ex in block.ejercicios) {
        if (ex.omitido) continue;
        count += ex.completedSetsCount;
      }
    }
    return count;
  }

  /// Construye el payload JSONB exacto esperado por `public.sincronizar_entrenamiento` (`RF-14`).
  Map<String, dynamic> toSyncPayload({required DateTime finishedAt}) {
    final endUtc = finishedAt.toUtc();
    final duration = elapsedSecondsAt(endUtc);
    final seriesPayload = <Map<String, dynamic>>[];

    for (final block in bloques) {
      for (final ex in block.ejercicios) {
        if (ex.omitido) continue;
        for (final setItem in ex.series) {
          if (!setItem.completada) continue;
          seriesPayload.add(<String, dynamic>{
            'id_ejercicio': ex.idEjercicio,
            'numero_serie': setItem.numeroSerie,
            'peso_kg': WorkoutLimits.clampWeight(setItem.pesoKg),
            'repeticiones': WorkoutLimits.clampReps(setItem.repeticiones),
            'es_sustitucion_temporal': ex.esSustitucionTemporal,
          });
        }
      }
    }

    return <String, dynamic>{
      'id_dia': idDia,
      'estado': 'completada',
      'fecha_inicio': startedAt.toUtc().toIso8601String(),
      'fecha_fin': endUtc.toIso8601String(),
      'duracion_segundos': duration,
      'series': seriesPayload,
    };
  }

  /// Crea una copia inmutable actualizando selectivamente los campos provistos.
  WorkoutSession copyWith({
    WorkoutSessionStatus? status,
    int? accumulatedSeconds,
    DateTime? lastResumedAt,
    bool clearLastResumedAt = false,
    List<WorkoutBlock>? bloques,
  }) {
    return WorkoutSession(
      localId: localId,
      idAlumno: idAlumno,
      idRutina: idRutina,
      nombreRutina: nombreRutina,
      idDia: idDia,
      nombreDia: nombreDia,
      startedAt: startedAt,
      status: status ?? this.status,
      accumulatedSeconds: accumulatedSeconds ?? this.accumulatedSeconds,
      lastResumedAt: clearLastResumedAt
          ? null
          : (lastResumedAt ?? this.lastResumedAt),
      bloques: bloques ?? this.bloques,
    );
  }

  /// Reconstruye una [WorkoutSession] desde un mapa JSON persistido en `Hive`.
  factory WorkoutSession.fromMap(Map<String, dynamic> map) {
    final rawBlocks = map['bloques'] as List<dynamic>? ?? const [];
    final statusStr = map['status']?.toString() ?? 'active';
    final status = statusStr == 'paused'
        ? WorkoutSessionStatus.paused
        : WorkoutSessionStatus.active;
    final lastResumedRaw = map['last_resumed_at']?.toString();

    return WorkoutSession(
      localId: map['local_id']?.toString() ?? '',
      idAlumno: map['id_alumno']?.toString() ?? '',
      idRutina: (map['id_rutina'] as num).toInt(),
      nombreRutina: map['nombre_rutina']?.toString() ?? '',
      idDia: (map['id_dia'] as num).toInt(),
      nombreDia: map['nombre_dia']?.toString() ?? '',
      startedAt: DateTime.parse(map['started_at'].toString()).toUtc(),
      status: status,
      accumulatedSeconds: (map['accumulated_seconds'] as num?)?.toInt() ?? 0,
      lastResumedAt: lastResumedRaw != null && lastResumedRaw.isNotEmpty
          ? DateTime.tryParse(lastResumedRaw)?.toUtc()
          : null,
      bloques: rawBlocks
          .whereType<Map>()
          .map((b) => WorkoutBlock.fromMap(Map<String, dynamic>.from(b)))
          .toList(growable: false),
    );
  }

  /// Serializa la sesión completa a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'local_id': localId,
    'id_alumno': idAlumno,
    'id_rutina': idRutina,
    'nombre_rutina': nombreRutina,
    'id_dia': idDia,
    'nombre_dia': nombreDia,
    'started_at': startedAt.toUtc().toIso8601String(),
    'status': status == WorkoutSessionStatus.paused ? 'paused' : 'active',
    'accumulated_seconds': accumulatedSeconds,
    'last_resumed_at': lastResumedAt?.toUtc().toIso8601String(),
    'bloques': bloques.map((b) => b.toMap()).toList(growable: false),
  };

  /// Extrae un entero inicial orientativo desde cadenas como `"10-12"` o `"8"`.
  static int _parseInitialReps(String raw) {
    final match = RegExp(r'\d+').firstMatch(raw);
    if (match == null) return 0;
    return int.tryParse(match.group(0) ?? '') ?? 0;
  }
}

/// Elemento encolado en la Outbox local pendiente de sincronización con Supabase (`RF-14`).
final class OutboxEntry {
  /// Clave única del ítem (UUID de la sesión local).
  final String id;

  /// Payload JSONB listo para enviar a `public.sincronizar_entrenamiento(p_payload)`.
  final Map<String, dynamic> payload;

  /// Marca temporal UTC en que fue encolado.
  final DateTime createdAt;

  const OutboxEntry({
    required this.id,
    required this.payload,
    required this.createdAt,
  });

  /// Reconstruye un [OutboxEntry] desde un mapa persistido en `Hive`.
  factory OutboxEntry.fromMap(Map<String, dynamic> map) {
    final rawPayload = map['payload'];
    return OutboxEntry(
      id: map['id']?.toString() ?? '',
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const <String, dynamic>{},
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  /// Serializa la entrada Outbox a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'payload': payload,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}
