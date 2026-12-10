import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../../core/errors/auth_failure.dart';
import '../models/alumno_auth_dto.dart';

/// Firma de invocación desacoplada para pruebas unitarias deterministas de Edge Functions.
typedef EdgeFunctionInvoker =
    Future<FunctionResponse> Function(
      String functionName,
      Map<String, dynamic> body,
    );

/// Contrato de fuente de datos remota para autenticación sin contraseña por Email.
abstract interface class AuthRemoteDataSource {
  /// Invoca la Edge Function `auth-alumno` con [normalizedEmail] (`trim().toLowerCase()`).
  ///
  /// Retorna [AlumnoAuthDto] (con `access_token` JWT HS256 y perfil) si el socio
  /// existe y `activo = true`, o `null` si el servidor responde `401`.
  /// Lanza [NetworkAuthFailure] ante fallos de transporte o motor remoto.
  Future<AlumnoAuthDto?> authenticateByEmail(String normalizedEmail);
}

/// Implementación sobre `SupabaseClient.functions` respetando `CON-01` y `RNF-05`.
final class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  /// Tiempo máximo de espera para verificar conexión con la Edge Function `auth-alumno`.
  static const Duration defaultTimeout = Duration(seconds: 7);

  final EdgeFunctionInvoker _functionInvoker;
  final Duration _timeout;

  /// Constructor estándar conectado a una instancia viva de [SupabaseClient].
  SupabaseAuthRemoteDataSource(
    SupabaseClient client, {
    Duration timeout = defaultTimeout,
  }) : _functionInvoker =
           ((fn, body) => client.functions.invoke(fn, body: body)),
       _timeout = timeout;

  /// Constructor inyectable para pruebas unitarias sin tráfico de red real.
  const SupabaseAuthRemoteDataSource.custom({
    required EdgeFunctionInvoker functionInvoker,
    Duration timeout = defaultTimeout,
  }) : _functionInvoker = functionInvoker,
       _timeout = timeout;

  /// Invoca la Edge Function `auth-alumno` enviando `{ "email": normalizedEmail }`.
  @override
  Future<AlumnoAuthDto?> authenticateByEmail(String normalizedEmail) async {
    final body = <String, dynamic>{'email': normalizedEmail};

    try {
      final response = await _functionInvoker(
        SupabaseConstants.edgeFunctionAuthAlumno,
        body,
      ).timeout(_timeout);

      if (response.status == 401) {
        return null;
      }
      if (response.status == 400) {
        throw const InvalidEmailFormatFailure();
      }
      if (response.status < 200 || response.status >= 300) {
        throw const NetworkAuthFailure();
      }

      final dynamic rawData = response.data;
      Map<String, dynamic>? jsonMap;
      if (rawData is Map) {
        jsonMap = Map<String, dynamic>.from(rawData);
      } else if (rawData is String && rawData.trim().isNotEmpty) {
        final decoded = jsonDecode(rawData);
        if (decoded is Map) {
          jsonMap = Map<String, dynamic>.from(decoded);
        }
      }

      if (jsonMap == null) {
        throw const NetworkAuthFailure();
      }

      return AlumnoAuthDto.fromJson(jsonMap);
    } on TimeoutException {
      throw const NetworkAuthFailure(
        'La conexión tardó demasiado. Verificá tu señal e intentá nuevamente.',
      );
    } on FunctionException catch (e) {
      if (e.status == 401) {
        return null;
      }
      if (e.status == 400) {
        throw const InvalidEmailFormatFailure();
      }
      throw const NetworkAuthFailure();
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const NetworkAuthFailure();
    }
  }
}
