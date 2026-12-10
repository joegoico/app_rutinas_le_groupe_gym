import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Acceso tipado a variables de entorno con soporte dual:
/// 1. Variables inyectadas en compilación (`--dart-define` para despliegues PWA en Vercel, CON-03).
/// 2. Archivo `.env` cargado mediante `flutter_dotenv` para desarrollo local.
abstract final class EnvConfig {
  static const String _compiledSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
  );
  static const String _compiledPublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const String _compiledSupabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// URL de la API de Supabase (local: `http://127.0.0.1:54321`).
  ///
  /// Lanza [StateError] si no está definida en compilación ni en `.env`.
  static String get supabaseUrl {
    if (_compiledSupabaseUrl.isNotEmpty) return _compiledSupabaseUrl;
    final url = dotenv.maybeGet('SUPABASE_URL')?.trim() ?? '';
    if (url.isEmpty) {
      throw StateError('Falta configurar SUPABASE_URL en .env o --dart-define.');
    }
    return url;
  }

  /// Clave pública de Supabase (`publishableKey` en `supabase_flutter` >= 2.18,
  /// con fallback transparente a `SUPABASE_ANON_KEY`).
  ///
  /// Lanza [StateError] si ninguna de las dos claves públicas está configurada.
  static String get supabasePublishableKey {
    if (_compiledPublishableKey.isNotEmpty) return _compiledPublishableKey;
    if (_compiledSupabaseAnonKey.isNotEmpty) return _compiledSupabaseAnonKey;

    final pubKey = dotenv.maybeGet('SUPABASE_PUBLISHABLE_KEY')?.trim() ?? '';
    if (pubKey.isNotEmpty) return pubKey;

    final anonKey = dotenv.maybeGet('SUPABASE_ANON_KEY')?.trim() ?? '';
    if (anonKey.isNotEmpty) return anonKey;

    throw StateError(
      'Falta configurar SUPABASE_PUBLISHABLE_KEY o SUPABASE_ANON_KEY en .env.',
    );
  }
}
