import '../../../domain/entities/alumno_session.dart';

/// Modelo serializable para persistir [AlumnoSession] y su JWT en `Hive` (`IndexedDB` en Web).
final class AlumnoSessionLocalModel {
  final String idAlumno;
  final String nombre;
  final String apellido;
  final String mail;
  final String accessToken;
  final String authenticatedAtIso;

  const AlumnoSessionLocalModel({
    required this.idAlumno,
    required this.nombre,
    required this.apellido,
    required this.mail,
    required this.accessToken,
    required this.authenticatedAtIso,
  });

  /// Crea un modelo local a partir de la entidad de dominio [session].
  factory AlumnoSessionLocalModel.fromEntity(AlumnoSession session) {
    return AlumnoSessionLocalModel(
      idAlumno: session.idAlumno,
      nombre: session.nombre,
      apellido: session.apellido,
      mail: session.mail,
      accessToken: session.accessToken,
      authenticatedAtIso: session.authenticatedAt.toUtc().toIso8601String(),
    );
  }

  /// Reconstruye el modelo desde un mapa persistido en `Hive` / `IndexedDB`.
  ///
  /// Retorna `null` si el registro local estuviera corrupto o carece de
  /// `access_token` (p. ej. sesiones heredadas previas a Custom JWT).
  static AlumnoSessionLocalModel? tryFromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return null;
    final id = map['id_alumno']?.toString().trim() ?? '';
    final email = map['mail']?.toString().trim().toLowerCase() ?? '';
    final token = map['access_token']?.toString().trim() ?? '';
    final iso = map['authenticated_at']?.toString().trim() ?? '';
    if (id.isEmpty || email.isEmpty || token.isEmpty || iso.isEmpty) {
      return null;
    }

    return AlumnoSessionLocalModel(
      idAlumno: id,
      nombre: map['nombre']?.toString() ?? '',
      apellido: map['apellido']?.toString() ?? '',
      mail: email,
      accessToken: token,
      authenticatedAtIso: iso,
    );
  }

  /// Convierte el modelo a un mapa primitivo apto para almacenamiento directo en `Hive`.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id_alumno': idAlumno,
      'nombre': nombre,
      'apellido': apellido,
      'mail': mail,
      'access_token': accessToken,
      'authenticated_at': authenticatedAtIso,
    };
  }

  /// Reconstruye la entidad de dominio [AlumnoSession].
  AlumnoSession toEntity() {
    final parsedDate =
        DateTime.tryParse(authenticatedAtIso)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return AlumnoSession(
      idAlumno: idAlumno,
      nombre: nombre,
      apellido: apellido,
      mail: mail,
      accessToken: accessToken,
      authenticatedAt: parsedDate,
    );
  }
}
