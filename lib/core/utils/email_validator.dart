/// Utilidad de normalización y validación de formato para correo electrónico.
///
/// Replica en cliente la normalización ejecutada por la función PostgreSQL
/// `autenticar_alumno_email` (`LOWER(TRIM(p_email))`).
abstract final class EmailValidator {
  static final RegExp _emailRegex = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$',
  );

  /// Longitud máxima estándar RFC 5321 para una dirección de correo electrónico.
  static const int maxLength = 254;

  /// Normaliza [raw] aplicando `trim()` y convirtiendo a minúsculas.
  static String normalize(String raw) {
    return raw.trim().toLowerCase();
  }

  /// Evalúa si [raw] posee estructura válida de correo electrónico (`usuario@dominio.tld`).
  static bool isValid(String raw) {
    final normalized = normalize(raw);
    if (normalized.isEmpty || normalized.length > maxLength) {
      return false;
    }
    return _emailRegex.hasMatch(normalized);
  }
}
