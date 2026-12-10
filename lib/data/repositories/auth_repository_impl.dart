import '../../core/errors/auth_failure.dart';
import '../../core/utils/email_validator.dart';
import '../../domain/entities/alumno_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../local/datasources/auth_local_datasource.dart';
import '../remote/datasources/auth_remote_datasource.dart';

/// Implementación *Offline-First* de [AuthRepository] para ingreso por Email (`RF-01`)
/// respaldado por Custom JWT firmado por la Edge Function `auth-alumno` (`RNF-05`).
final class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource _localDataSource;
  final AuthRemoteDataSource _remoteDataSource;
  final Future<void> Function()? _onLogoutCleanup;
  final void Function(String? accessToken)? _onTokenChanged;

  const AuthRepositoryImpl({
    required AuthLocalDataSource localDataSource,
    required AuthRemoteDataSource remoteDataSource,
    Future<void> Function()? onLogoutCleanup,
    void Function(String? accessToken)? onTokenChanged,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _onLogoutCleanup = onLogoutCleanup,
       _onTokenChanged = onTokenChanged;

  /// Retorna la sesión local previamente validada y reaplica el JWT al cliente Supabase.
  @override
  Future<AlumnoSession?> getSavedSession() async {
    final session = await _localDataSource.readSession();
    if (session != null && session.accessToken.isNotEmpty) {
      _onTokenChanged?.call(session.accessToken);
    }
    return session;
  }

  /// Valida el formato de [rawEmail], normaliza mediante `trim().toLowerCase()`,
  /// invoca `auth-alumno`, persiste el JWT + perfil en Hive y configura el cliente Supabase.
  ///
  /// Lanza [InvalidEmailFormatFailure], [UnauthorizedAlumnoFailure] o [NetworkAuthFailure].
  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) async {
    if (!EmailValidator.isValid(rawEmail)) {
      throw const InvalidEmailFormatFailure();
    }

    final normalizedEmail = EmailValidator.normalize(rawEmail);
    final remoteDto = await _remoteDataSource.authenticateByEmail(
      normalizedEmail,
    );

    if (remoteDto == null) {
      throw const UnauthorizedAlumnoFailure();
    }

    final session = remoteDto.toEntity();
    await _localDataSource.saveSession(session);
    _onTokenChanged?.call(session.accessToken);
    return session;
  }

  /// Cierra la sesión local eliminando el JWT, las cachés asociadas y limpiando headers.
  @override
  Future<void> logout() async {
    await _localDataSource.clearSession();
    _onTokenChanged?.call(null);
    if (_onLogoutCleanup != null) {
      await _onLogoutCleanup();
    }
  }
}
