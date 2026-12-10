import 'package:hive_ce/hive.dart';

import '../../../domain/entities/alumno_session.dart';
import '../models/alumno_session_local_model.dart';

/// Contrato de persistencia local inmediata de la sesión del alumno (`RNF-01` / `RNF-02`).
abstract interface class AuthLocalDataSource {
  /// Lee la sesión guardada en el dispositivo sin requerir conectividad.
  Future<AlumnoSession?> readSession();

  /// Persiste la sesión autenticada en almacenamiento local (`IndexedDB` en Web / móvil).
  Future<void> saveSession(AlumnoSession session);

  /// Elimina cualquier sesión almacenada en el dispositivo.
  Future<void> clearSession();
}

/// Implementación respaldada por `Hive` (`IndexedDB` nativo en Flutter Web).
final class HiveAuthLocalDataSource implements AuthLocalDataSource {
  static const String _sessionKey = 'current_alumno_session';

  final Box<dynamic> _box;

  const HiveAuthLocalDataSource(this._box);

  /// Recupera y deserializa la sesión actual desde la caja en memoria/disco.
  @override
  Future<AlumnoSession?> readSession() async {
    final dynamic raw = _box.get(_sessionKey);
    if (raw is! Map) return null;

    final model = AlumnoSessionLocalModel.tryFromMap(raw);
    return model?.toEntity();
  }

  /// Escribe sincrónicamente en caché y confirma en `IndexedDB`/disco en $\leq 10\text{ms}$.
  @override
  Future<void> saveSession(AlumnoSession session) async {
    final model = AlumnoSessionLocalModel.fromEntity(session);
    await _box.put(_sessionKey, model.toMap());
  }

  /// Borra la entrada de sesión activa de la caja local.
  @override
  Future<void> clearSession() async {
    await _box.delete(_sessionKey);
  }
}
