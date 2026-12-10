import '../entities/alumno_session.dart';

/// Contrato de dominio para autenticación sin contraseña por Email y gestión
/// de sesión local *Offline-First* (`CON-05`, `RF-01`, `RNF-01`).
abstract interface class AuthRepository {
  /// Recupera la sesión del alumno previamente persistida en almacenamiento local
  /// sin realizar peticiones de red (`RNF-01` / `RNF-02`).
  ///
  /// Retorna `null` si el dispositivo no posee sesión activa.
  Future<AlumnoSession?> getSavedSession();

  /// Valida el formato de [rawEmail], normaliza con `trim().toLowerCase()`,
  /// invoca la RPC `autenticar_alumno_email` y persiste localmente la sesión.
  ///
  /// Lanza:
  /// - `InvalidEmailFormatFailure` si el formato de correo es inválido.
  /// - `UnauthorizedAlumnoFailure` si el alumno no existe o está inactivo (`RF-01`).
  /// - `NetworkAuthFailure` ante errores de conectividad o transporte.
  Future<AlumnoSession> loginWithEmail(String rawEmail);

  /// Elimina la sesión persistida localmente del alumno actual.
  Future<void> logout();
}
