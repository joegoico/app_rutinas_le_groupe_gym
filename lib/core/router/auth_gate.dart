import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/providers/auth_provider.dart';
import '../../presentation/screens/login/login_screen.dart';
import '../../presentation/screens/rutinas/authenticated_shell_screen.dart';
import '../theme/app_colors.dart';

/// Compuerta reactiva de navegación según el estado de sesión local del alumno.
///
/// - Mientras hidrata almacenamiento local (`isInitializing`): muestra lienzo limpio.
/// - Con sesión persistida (`session != null`): dirige directo al shell del socio (`RNF-01`).
/// - Sin sesión activa: presenta [LoginScreen].
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  /// Evalúa [authNotifierProvider] sin desmontar [LoginScreen] durante envíos o errores.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    if (authState.isInitializing) {
      return const _StartupHydrationScreen();
    }

    final session = authState.session;
    if (session != null) {
      return AuthenticatedShellScreen(session: session);
    }

    return const LoginScreen();
  }
}

/// Vista plana minimalista mostrada durante los milisegundos de lectura local inicial.
class _StartupHydrationScreen extends StatelessWidget {
  const _StartupHydrationScreen();

  /// Renderiza un indicador sobrio sobre el fondo `#F8F9FA` de la aplicación.
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primaryNavy,
          ),
        ),
      ),
    );
  }
}
