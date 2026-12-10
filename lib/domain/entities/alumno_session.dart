/// Entidad de dominio inmutable que representa la sesión autenticada de un alumno.
///
/// Corresponde a la respuesta firmada por la Edge Function `auth-alumno`:
/// `access_token` (JWT HS256) y perfil (`id_alumno`, `nombre`, `apellido`, `mail`).
final class AlumnoSession {
  /// Identificador único UUID del socio (`"Alumno"."id_alumno"`).
  final String idAlumno;

  /// Nombre de pila del socio (`"Alumno"."Nombre"`).
  final String nombre;

  /// Apellido del socio (`"Alumno"."Apellido"`).
  final String apellido;

  /// Correo electrónico registrado del socio (`"Alumno"."Mail"`).
  final String mail;

  /// Token JWT HS256 firmado por `auth-alumno` para autenticar consultas RLS.
  final String accessToken;

  /// Marca temporal UTC en la que se validó e hidrató la sesión local.
  final DateTime authenticatedAt;

  const AlumnoSession({
    required this.idAlumno,
    required this.nombre,
    required this.apellido,
    required this.mail,
    this.accessToken = '',
    required this.authenticatedAt,
  });

  /// Retorna el nombre y apellido normalizados sin espacios excedentes.
  String get nombreCompleto {
    final n = nombre.trim();
    final a = apellido.trim();
    return '$n $a'.trim();
  }

  /// Calcula hasta dos iniciales en mayúsculas para el avatar superior de Stitch.
  /// Si ambos campos estuvieran vacíos por datos atípicos, retorna `'LG'`.
  String get iniciales {
    final n = nombre.trim();
    final a = apellido.trim();
    final first = n.isNotEmpty ? n[0].toUpperCase() : '';
    final second = a.isNotEmpty ? a[0].toUpperCase() : '';
    final combined = '$first$second';
    return combined.isEmpty ? 'LG' : combined;
  }

  /// Compara igualdad estructural por valor entre instancias de [AlumnoSession].
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlumnoSession &&
        other.idAlumno == idAlumno &&
        other.nombre == nombre &&
        other.apellido == apellido &&
        other.mail == mail &&
        other.accessToken == accessToken &&
        other.authenticatedAt == authenticatedAt;
  }

  /// Genera código hash consistente con [operator ==].
  @override
  int get hashCode => Object.hash(
    idAlumno,
    nombre,
    apellido,
    mail,
    accessToken,
    authenticatedAt,
  );
}
