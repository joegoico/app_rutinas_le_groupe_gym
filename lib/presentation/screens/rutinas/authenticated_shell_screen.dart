import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/alumno_session.dart';
import '../../providers/navigation_provider.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../progreso/progreso_screen.dart';
import 'mis_rutinas_screen.dart';

/// Contenedor raíz del socio autenticado montado por [AuthGate].
///
/// Gestiona la navegación inferior fija entre [MisRutinasScreen] y [ProgresoScreen]
/// preservando el estado de ambas pestañas mediante [IndexedStack].
class AuthenticatedShellScreen extends ConsumerWidget {
  final AlumnoSession session;

  const AuthenticatedShellScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(activeNavTabProvider);

    return Scaffold(
      body: IndexedStack(
        index: activeTab == AppNavTab.misRutinas ? 0 : 1,
        children: [
          MisRutinasScreen(session: session, showBottomNavBar: false),
          ProgresoScreen(session: session, showBottomNavBar: false),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        activeTab: activeTab,
        onSelectTab: (tab) => handleBottomNavTap(context, ref, tab),
      ),
    );
  }
}
