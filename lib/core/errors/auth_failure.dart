/// Jerarquía sellada de fallos de autenticación para la App de Alumnos.
///
/// Garantiza mensajes neutros hacia la interfaz gráfica que cumplen `RF-01`
/// (nunca revela si un correo no existe frente a si el socio está inactivo).
sealed class AuthFailure implements Exception {
  /// Mensaje seguro y legible para mostrar directamente al socio en sala.
  final String message;

  const AuthFailure(this.message);

  /// Representación textual del fallo para trazas de depuración local.
  @override
  String toString() => '$runtimeType: $message';
}

/// Fallo lanzado cuando el correo ingresado no cumple un formato válido.
final class InvalidEmailFormatFailure extends AuthFailure {
  const InvalidEmailFormatFailure([
    super.message = 'Ingresá un correo electrónico válido.',
  ]);
}

/// Fallo lanzado cuando `autenticar_alumno_email` devuelve conjunto vacío (`[]`),
/// ya sea por email inexistente o por estado `activo = false` (`RF-01`).
final class UnauthorizedAlumnoFailure extends AuthFailure {
  const UnauthorizedAlumnoFailure([
    super.message =
        'No pudimos validar tu acceso. Verificá tu email o consultá en recepción.',
  ]);
}

/// Fallo lanzado cuando ocurre un problema de red o servidor durante el primer login.
final class NetworkAuthFailure extends AuthFailure {
  const NetworkAuthFailure([
    super.message =
        'Sin conexión con el servidor. Verificá tu red e intentá nuevamente.',
  ]);
}
