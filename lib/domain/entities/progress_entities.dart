/// Métrica exclusiva graficada en el eje Y de la pantalla Progreso (`RF-16`).
enum ProgressMetric {
  /// Peso máximo levantado en el día (`kg`).
  weight,

  /// Repeticiones totales acumuladas en el ejercicio durante la sesión (`reps`).
  repsVolume,

  /// 1RM estimado mediante fórmula de Epley (`kg`).
  estimated1Rm,
}

/// Rango temporal de filtrado para el eje X del gráfico de progreso.
enum ProgressTimeframe {
  /// Último mes (30 días).
  oneMonth,

  /// Últimos 3 meses (90 días, valor por defecto de Stitch).
  threeMonths,

  /// Últimos 6 meses (180 días).
  sixMonths,

  /// Todo el historial registrado.
  all,
}

/// Serie histórica individual proveniente de `"Series_Registro"` + `"Ejercicios"` + `"Sesiones_Entrenamiento"`.
final class RecordedSetEntry {
  final int idSerie;
  final int idSesion;
  final int idEjercicio;
  final String nombreEjercicio;
  final int numeroSerie;
  final double pesoKg;
  final int repeticiones;
  final DateTime fecha;

  const RecordedSetEntry({
    required this.idSerie,
    required this.idSesion,
    required this.idEjercicio,
    required this.nombreEjercicio,
    required this.numeroSerie,
    required this.pesoKg,
    required this.repeticiones,
    required this.fecha,
  });

  /// Calcula el 1RM estimado mediante la fórmula de Epley: `peso * (1 + reps / 30)` (`RF-16`).
  double get estimated1Rm {
    if (repeticiones <= 0 || pesoKg <= 0) return 0.0;
    if (repeticiones == 1) return pesoKg;
    return pesoKg * (1 + repeticiones / 30.0);
  }

  /// Reconstruye una instancia desde un mapa persistido en `Hive` o devuelto por PostgREST.
  factory RecordedSetEntry.fromMap(Map<String, dynamic> map) {
    final ejRaw = map['Ejercicios'];
    final sesRaw = map['Sesiones_Entrenamiento'];
    final nombre = map['nombre_ejercicio']?.toString() ??
        (ejRaw is Map ? ejRaw['nombre']?.toString() : null) ??
        '';
    final fechaRaw = map['fecha']?.toString() ??
        (sesRaw is Map ? sesRaw['fecha_inicio']?.toString() : null) ??
        map['created_at']?.toString() ??
        '';

    return RecordedSetEntry(
      idSerie: (map['id_serie'] as num).toInt(),
      idSesion: (map['id_sesion'] as num).toInt(),
      idEjercicio: (map['id_ejercicio'] as num).toInt(),
      nombreEjercicio: nombre,
      numeroSerie: (map['numero_serie'] as num).toInt(),
      pesoKg: _parseDouble(map['peso_kg']),
      repeticiones: (map['repeticiones'] as num?)?.toInt() ?? 0,
      fecha:
          DateTime.tryParse(fechaRaw)?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  /// Serializa la entrada a un mapa primitivo apto para `Hive`.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'id_serie': idSerie,
    'id_sesion': idSesion,
    'id_ejercicio': idEjercicio,
    'nombre_ejercicio': nombreEjercicio,
    'numero_serie': numeroSerie,
    'peso_kg': pesoKg,
    'repeticiones': repeticiones,
    'fecha': fecha.toUtc().toIso8601String(),
  };

  /// Convierte valores `num` o `String` (`numeric` de PostgreSQL) a `double`.
  static double _parseDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}

/// Récord personal histórico (PR) único de un ejercicio.
final class PersonalRecord {
  final double pesoKg;
  final int repeticiones;
  final DateTime fecha;
  final int idSesion;

  const PersonalRecord({
    required this.pesoKg,
    required this.repeticiones,
    required this.fecha,
    required this.idSesion,
  });
}

/// Punto individual proyectado para el gráfico lineal de variable única en el eje Y.
final class ProgressChartPoint {
  final DateTime fecha;
  final double value;

  const ProgressChartPoint({required this.fecha, required this.value});
}

/// Agrupación de series de un ejercicio pertenecientes a una misma sesión/fecha.
final class ExerciseSessionLog {
  final int idSesion;
  final DateTime fecha;
  final List<RecordedSetEntry> series;
  final bool isPrSession;

  const ExerciseSessionLog({
    required this.idSesion,
    required this.fecha,
    required this.series,
    required this.isPrSession,
  });

  /// Peso máximo registrado entre las series de esta sesión (`kg`).
  double get maxWeightKg {
    var best = 0.0;
    for (final s in series) {
      if (s.pesoKg > best) best = s.pesoKg;
    }
    return best;
  }

  /// Suma de repeticiones de todas las series del ejercicio en esta sesión.
  int get totalReps {
    var sum = 0;
    for (final s in series) {
      sum += s.repeticiones;
    }
    return sum;
  }

  /// Mayor 1RM estimado (Epley) registrado entre las series de esta sesión (`kg`).
  double get maxEstimated1Rm {
    var best = 0.0;
    for (final s in series) {
      final rm = s.estimated1Rm;
      if (rm > best) best = rm;
    }
    return best;
  }

  /// Retorna el valor único correspondiente a [metric] para graficar en el eje Y.
  double valueFor(ProgressMetric metric) {
    return switch (metric) {
      ProgressMetric.weight => maxWeightKg,
      ProgressMetric.repsVolume => totalReps.toDouble(),
      ProgressMetric.estimated1Rm => maxEstimated1Rm,
    };
  }
}

/// Resumen completo de progreso de un ejercicio con al menos una serie registrada.
final class ExerciseProgressSummary {
  final int idEjercicio;
  final String nombreEjercicio;
  final DateTime lastActivityAt;
  final PersonalRecord personalRecord;

  /// Sesiones ordenadas de la más reciente a la más antigua (`DESC`).
  final List<ExerciseSessionLog> sessions;

  const ExerciseProgressSummary({
    required this.idEjercicio,
    required this.nombreEjercicio,
    required this.lastActivityAt,
    required this.personalRecord,
    required this.sessions,
  });

  /// Agrupa una lista plana de [RecordedSetEntry] en resúmenes por ejercicio
  /// ordenados por actividad más reciente (`DESC`).
  static List<ExerciseProgressSummary> buildFromEntries(
    List<RecordedSetEntry> entries,
  ) {
    if (entries.isEmpty) return const <ExerciseProgressSummary>[];

    final byExercise = <int, List<RecordedSetEntry>>{};
    for (final entry in entries) {
      byExercise.putIfAbsent(entry.idEjercicio, () => []).add(entry);
    }

    final summaries = <ExerciseProgressSummary>[];
    for (final MapEntry(key: idEjercicio, value: exEntries)
        in byExercise.entries) {
      // 1. Calcular PR histórico (mayor peso; desempate por reps y fecha más reciente)
      RecordedSetEntry prEntry = exEntries.first;
      for (final e in exEntries.skip(1)) {
        if (_isBetterPr(e, prEntry)) {
          prEntry = e;
        }
      }

      // 2. Agrupar por idSesion
      final bySession = <int, List<RecordedSetEntry>>{};
      for (final e in exEntries) {
        bySession.putIfAbsent(e.idSesion, () => []).add(e);
      }

      final sessionLogs = <ExerciseSessionLog>[];
      for (final MapEntry(key: idSesion, value: sesEntries)
          in bySession.entries) {
        sesEntries.sort((a, b) => a.numeroSerie.compareTo(b.numeroSerie));
        final sessionDate = sesEntries.first.fecha;
        sessionLogs.add(
          ExerciseSessionLog(
            idSesion: idSesion,
            fecha: sessionDate,
            series: List<RecordedSetEntry>.unmodifiable(sesEntries),
            isPrSession: idSesion == prEntry.idSesion,
          ),
        );
      }

      sessionLogs.sort((a, b) => b.fecha.compareTo(a.fecha));
      final latestDate = sessionLogs.first.fecha;

      summaries.add(
        ExerciseProgressSummary(
          idEjercicio: idEjercicio,
          nombreEjercicio: exEntries.first.nombreEjercicio,
          lastActivityAt: latestDate,
          personalRecord: PersonalRecord(
            pesoKg: prEntry.pesoKg,
            repeticiones: prEntry.repeticiones,
            fecha: prEntry.fecha,
            idSesion: prEntry.idSesion,
          ),
          sessions: List<ExerciseSessionLog>.unmodifiable(sessionLogs),
        ),
      );
    }

    summaries.sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    return List<ExerciseProgressSummary>.unmodifiable(summaries);
  }

  /// Retorna `true` si [candidate] supera a [current] como Récord Personal (PR).
  static bool _isBetterPr(
    RecordedSetEntry candidate,
    RecordedSetEntry current,
  ) {
    if (candidate.pesoKg != current.pesoKg) {
      return candidate.pesoKg > current.pesoKg;
    }
    if (candidate.repeticiones != current.repeticiones) {
      return candidate.repeticiones > current.repeticiones;
    }
    return candidate.fecha.isAfter(current.fecha);
  }

  /// Serie con mayor 1RM estimado histórico (`repeticiones > 0`).
  RecordedSetEntry? get best1RmEntry {
    RecordedSetEntry? best;
    for (final s in sessions) {
      for (final entry in s.series) {
        if (entry.repeticiones <= 0 || entry.pesoKg <= 0) continue;
        if (best == null || entry.estimated1Rm > best.estimated1Rm) {
          best = entry;
        }
      }
    }
    return best;
  }

  /// 1RM estimado de la primera sesión registrada (orden cronológico).
  double get initial1Rm =>
      sessions.isEmpty ? 0.0 : sessions.last.maxEstimated1Rm;

  /// Fecha de la primera sesión registrada.
  DateTime? get initial1RmDate =>
      sessions.isEmpty ? null : sessions.last.fecha;

  /// Filtra las sesiones según [timeframe] y proyecta puntos ordenados cronológicamente (`ASC`)
  /// para una única variable [metric] en el eje Y.
  List<ProgressChartPoint> pointsFor(
    ProgressMetric metric,
    ProgressTimeframe timeframe, {
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toUtc();
    final DateTime? cutoff = switch (timeframe) {
      ProgressTimeframe.oneMonth => reference.subtract(
        const Duration(days: 30),
      ),
      ProgressTimeframe.threeMonths => reference.subtract(
        const Duration(days: 90),
      ),
      ProgressTimeframe.sixMonths => reference.subtract(
        const Duration(days: 180),
      ),
      ProgressTimeframe.all => null,
    };

    final filtered = cutoff == null
        ? sessions.toList()
        : sessions.where((s) => !s.fecha.isBefore(cutoff)).toList();

    filtered.sort((a, b) => a.fecha.compareTo(b.fecha));
    return filtered
        .map(
          (s) =>
              ProgressChartPoint(fecha: s.fecha, value: s.valueFor(metric)),
        )
        .toList(growable: false);
  }
}
