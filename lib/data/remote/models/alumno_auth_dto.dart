import '../../../domain/entities/alumno_session.dart';

/// DTO que mapea la respuesta de la Edge Function `auth-alumno`:
/// - `access_token` (`String` JWT HS256)
/// - `alumno`: `{ id_alumno, nombre, apellido, mail }`
final class AlumnoAuthDto {
  final String idAlumno;
  final String nombre;
  final String apellido;
  final String mail;
  final String accessToken;

  const AlumnoAuthDto({
    required this.idAlumno,
    required this.nombre,
    required this.apellido,
    required this.mail,
    required this.accessToken,
  });

  /// Construye un [AlumnoAuthDto] validando la presencia de `access_token`,
  /// `id_alumno` y `mail` en el payload JSON de `auth-alumno`.
  ///
  /// Lanza [FormatException] si faltan campos obligatorios.
  factory AlumnoAuthDto.fromJson(Map<String, dynamic> json) {
    final token = json['access_token']?.toString().trim() ?? '';
    final alumnoRaw = json['alumno'];
    final Map<String, dynamic> alumnoMap = alumnoRaw is Map
        ? Map<String, dynamic>.from(alumnoRaw)
        : json;

    final id = alumnoMap['id_alumno']?.toString().trim() ?? '';
    final email = alumnoMap['mail']?.toString().trim().toLowerCase() ?? '';
    if (token.isEmpty || id.isEmpty || email.isEmpty) {
      throw const FormatException(
        'Respuesta inválida de auth-alumno: faltan access_token, id_alumno o mail.',
      );
    }
    return AlumnoAuthDto(
      idAlumno: id,
      nombre: alumnoMap['nombre']?.toString() ?? '',
      apellido: alumnoMap['apellido']?.toString() ?? '',
      mail: email,
      accessToken: token,
    );
  }

  /// Convierte el DTO remoto en la entidad de dominio [AlumnoSession].
  AlumnoSession toEntity({DateTime? authenticatedAt}) {
    return AlumnoSession(
      idAlumno: idAlumno,
      nombre: nombre,
      apellido: apellido,
      mail: mail,
      accessToken: accessToken,
      authenticatedAt: (authenticatedAt ?? DateTime.now()).toUtc(),
    );
  }
}
