/// Constantes de validación de dominio para cargas y repeticiones en sala.
abstract final class WorkoutLimits {
  /// Peso mínimo permitido en kilogramos (nunca negativo).
  static const double minWeightKg = 0.0;

  /// Peso máximo permitido por serie en kilogramos.
  static const double maxWeightKg = 400.0;

  /// Repeticiones mínimas permitidas por serie (nunca negativas).
  static const int minReps = 0;

  /// Repeticiones máximas permitidas por serie.
  static const int maxReps = 100;

  /// Restringe [pesoKg] al rango seguro `[minWeightKg, maxWeightKg]`.
  static double clampWeight(double pesoKg) {
    if (pesoKg.isNaN || pesoKg < minWeightKg) return minWeightKg;
    if (pesoKg > maxWeightKg) return maxWeightKg;
    return pesoKg;
  }

  /// Restringe [reps] al rango seguro `[minReps, maxReps]`.
  static int clampReps(int reps) {
    if (reps < minReps) return minReps;
    if (reps > maxReps) return maxReps;
    return reps;
  }
}
