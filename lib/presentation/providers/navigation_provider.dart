import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/app_bottom_nav_bar.dart';
import 'workout_provider.dart';

/// Controlador global de la pestaña activa en [AppBottomNavBar].
class ActiveNavTabNotifier extends Notifier<AppNavTab> {
  @override
  AppNavTab build() => AppNavTab.misRutinas;

  /// Cambia la pestaña activa a [tab].
  void select(AppNavTab tab) {
    state = tab;
  }
}

/// Proveedor global de la pestaña activa (`Mis rutinas` / `Progreso`).
final activeNavTabProvider =
    NotifierProvider<ActiveNavTabNotifier, AppNavTab>(ActiveNavTabNotifier.new);

/// Helper centralizado para navegar desde [AppBottomNavBar] en cualquier pantalla.
///
/// Bloquea el acceso a `Progreso` mientras exista un entrenamiento en curso
/// (`activeWorkoutProvider != null`) y, en pantallas hijas, hace `popUntil(isFirst)`.
void handleBottomNavTap(
  BuildContext context,
  WidgetRef ref,
  AppNavTab tab, {
  bool popToRoot = false,
}) {
  if (tab == AppNavTab.progreso && ref.read(activeWorkoutProvider) != null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Finalizá o cancelá tu entrenamiento en curso para acceder a Progreso.',
          ),
        ),
      );
    return;
  }

  ref.read(activeNavTabProvider.notifier).select(tab);
  if (popToRoot) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
