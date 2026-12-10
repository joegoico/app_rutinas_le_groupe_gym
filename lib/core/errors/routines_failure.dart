/// Jerarquía sellada de fallos para el catálogo de rutinas, estructura y cargas.
sealed class RoutinesFailure implements Exception {
  /// Mensaje claro y apto para mostrarse directamente en la interfaz del alumno.
  final String message;

  const RoutinesFailure(this.message);

  /// Representación textual del fallo para trazas de diagnóstico.
  @override
  String toString() => '$runtimeType: $message';
}

/// Fallo lanzado cuando una operación requiere red (p. ej. renombrar rutina) y no hay conexión.
final class RoutinesNetworkFailure extends RoutinesFailure {
  const RoutinesNetworkFailure([
    super.message =
        'Sin conexión con el servidor. Verificá tu señal e intentá nuevamente.',
  ]);
}

/// Fallo lanzado cuando no hay conexión de red y tampoco existen datos previos en caché local.
final class RoutinesNotCachedFailure extends RoutinesFailure {
  const RoutinesNotCachedFailure([
    super.message =
        'Sin conexión y sin datos guardados en este dispositivo. Conectate una vez para descargar tu rutina.',
  ]);
}

/// Fallo lanzado cuando el nuevo nombre de rutina es vacío o supera 100 caracteres (`RF-04`).
final class InvalidRoutineNameFailure extends RoutinesFailure {
  const InvalidRoutineNameFailure([
    super.message =
        'El nombre de la rutina debe tener entre 1 y 100 caracteres.',
  ]);
}

/// Fallo lanzado cuando la rutina consultada/editada no existe o no pertenece al alumno (`RNF-05`).
final class RoutineNotFoundFailure extends RoutinesFailure {
  const RoutineNotFoundFailure([
    super.message = 'La rutina solicitada ya no se encuentra disponible.',
  ]);
}

/// Fallo lanzado cuando el JWT del alumno expiró o fue rechazado con HTTP `401` (`RNF-05`).
final class RoutinesSessionExpiredFailure extends RoutinesFailure {
  const RoutinesSessionExpiredFailure([
    super.message = 'Tu sesión expiró. Ingresá nuevamente con tu email.',
  ]);
}
