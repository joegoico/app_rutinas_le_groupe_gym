import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env_config.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/errors/auth_failure.dart';
import '../../data/local/datasources/auth_local_datasource.dart';
import '../../data/remote/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/alumno_session.dart';
import '../../domain/repositories/auth_repository.dart';

/// Estado inmutable de autenticación que preserva montado el formulario de
/// `LoginScreen` durante validaciones de red o errores de ingreso.
final class AuthUiState {
  /// Indica si se está leyendo la sesión local inicial desde `Hive`/`IndexedDB`.
  final bool isInitializing;

  /// Indica si se encuentra en vuelo una petición a `autenticar_alumno_email`.
  final bool isSubmitting;

  /// Sesión activa del socio autenticado, o `null` si no inició sesión.
  final AlumnoSession? session;

  /// Mensaje plano de validación o error listo para mostrarse en interfaz.
  final String? errorMessage;

  const AuthUiState({
    this.isInitializing = false,
    this.isSubmitting = false,
    this.session,
    this.errorMessage,
  });

  /// Estado inicial durante el arranque en frío de la aplicación.
  const AuthUiState.initializing()
    : isInitializing = true,
      isSubmitting = false,
      session = null,
      errorMessage = null;

  /// Retorna `true` cuando existe una sesión válida de alumno cargada.
  bool get isAuthenticated => session != null;

  /// Crea una copia inmutable actualizando selectivamente los campos provistos.
  AuthUiState copyWith({
    bool? isInitializing,
    bool? isSubmitting,
    AlumnoSession? session,
    String? errorMessage,
    bool clearSession = false,
    bool clearError = false,
  }) {
    return AuthUiState(
      isInitializing: isInitializing ?? this.isInitializing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      session: clearSession ? null : (session ?? this.session),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Proveedor del cliente global `SupabaseClient` inicializado en [AppBootstrap].
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Proveedor de la fuente local `Hive` (`IndexedDB` en Web) para sesión del socio.
final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  final box = Hive.box<dynamic>(SupabaseConstants.boxAuthSession);
  return HiveAuthLocalDataSource(box);
});

/// Proveedor de la fuente remota conectada a la Edge Function `auth-alumno`.
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAuthRemoteDataSource(client);
});

/// Proveedor inyectable del repositorio de autenticación [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthRepositoryImpl(
    localDataSource: ref.watch(authLocalDataSourceProvider),
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    onLogoutCleanup: () async {
      if (Hive.isBoxOpen(SupabaseConstants.boxRoutinesCache)) {
        await Hive.box<dynamic>(SupabaseConstants.boxRoutinesCache).clear();
      }
      if (Hive.isBoxOpen(SupabaseConstants.boxProgressCache)) {
        await Hive.box<dynamic>(SupabaseConstants.boxProgressCache).clear();
      }
    },
    onTokenChanged: (token) {
      final effective = (token != null && token.trim().isNotEmpty)
          ? token.trim()
          : EnvConfig.supabasePublishableKey;
      client.rest.setAuth(effective);
      client.functions.setAuth(effective);
    },
  );
});

/// Controlador reactivo de sesión del alumno gestionado con Riverpod.
class AuthNotifier extends Notifier<AuthUiState> {
  /// Inicializa el estado y dispara la restauración asíncrona desde almacenamiento local.
  @override
  AuthUiState build() {
    Future<void>.microtask(_restoreSession);
    return const AuthUiState.initializing();
  }

  /// Lee la sesión local sin depender de red para ingreso instantáneo (`RNF-01`).
  Future<void> _restoreSession() async {
    try {
      final saved = await ref.read(authRepositoryProvider).getSavedSession();
      if (!ref.mounted) return;
      state = AuthUiState(isInitializing: false, session: saved);
    } catch (_) {
      if (!ref.mounted) return;
      state = const AuthUiState(isInitializing: false);
    }
  }

  /// Ejecuta el flujo de acceso por Email y retorna `true` si la membresía fue validada.
  Future<bool> loginWithEmail(String rawEmail) async {
    if (state.isSubmitting) return false;

    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final session = await ref
          .read(authRepositoryProvider)
          .loginWithEmail(rawEmail);
      if (!ref.mounted) return false;
      state = AuthUiState(isInitializing: false, session: session);
      return true;
    } on AuthFailure catch (failure) {
      if (!ref.mounted) return false;
      state = AuthUiState(isInitializing: false, errorMessage: failure.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = const AuthUiState(
        isInitializing: false,
        errorMessage:
            'Sin conexión con el servidor. Verificá tu red e intentá nuevamente.',
      );
      return false;
    }
  }

  /// Descarta cualquier mensaje de error visible cuando el alumno edita su email.
  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  /// Cierra la sesión local actual y regresa al estado no autenticado.
  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    if (!ref.mounted) return;
    state = const AuthUiState(isInitializing: false);
  }

  /// Limpia la sesión expirada (`401`) y redirige a `LoginScreen` con aviso claro.
  Future<void> handleSessionExpired() async {
    await ref.read(authRepositoryProvider).logout();
    if (!ref.mounted) return;
    state = const AuthUiState(
      isInitializing: false,
      errorMessage: 'Tu sesión expiró. Ingresá nuevamente con tu email.',
    );
  }
}

/// Proveedor global del estado y acciones de autenticación del alumno.
final authNotifierProvider = NotifierProvider<AuthNotifier, AuthUiState>(
  AuthNotifier.new,
);
