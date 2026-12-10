import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_bootstrap.dart';
import 'core/router/auth_gate.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/theme_provider.dart';

/// Punto de entrada principal de la PWA / App móvil de alumnos de Le Groupe Gym.
///
/// Inicializa la infraestructura local (`Hive` / `IndexedDB`) y remota (`Supabase`)
/// antes de montar el árbol reactivo bajo [ProviderScope].
Future<void> main() async {
  await AppBootstrap.initialize();
  runApp(const ProviderScope(child: LeGroupeGymApp()));
}

/// Widget raíz que aplica [AppTheme.lightTheme] y [AppTheme.darkTheme] siguiendo
/// la preferencia persistida en [themeModeProvider] (`ThemeMode.system` por defecto).
class LeGroupeGymApp extends ConsumerWidget {
  const LeGroupeGymApp({super.key});

  /// Construye el [MaterialApp] con soporte dual Claro / Oscuro plano.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Le Groupe Gym',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      home: const AuthGate(),
    );
  }
}
