import 'package:flutter/material.dart';

import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Destinos disponibles en la barra de navegación inferior fija.
enum AppNavTab {
  /// Catálogo de rutinas asignadas (`Mis rutinas`).
  misRutinas,

  /// Evolución histórica de cargas y PR (`Progreso`).
  progreso,
}

/// Barra de navegación inferior fija con los destinos `"Mis rutinas"` y `"Progreso"`.
///
/// Conserva exactamente el ícono, diseño y color carmesí activo de `"Mis rutinas"`.
class AppBottomNavBar extends StatelessWidget {
  /// Destino actualmente activo.
  final AppNavTab activeTab;

  /// Callback opcional al seleccionar cualquiera de los destinos.
  final ValueChanged<AppNavTab>? onSelectTab;

  /// Callback de retrocompatibilidad al tocar `"Mis rutinas"` desde pantallas hijas.
  final VoidCallback? onTapMisRutinas;

  const AppBottomNavBar({
    super.key,
    this.activeTab = AppNavTab.misRutinas,
    this.onSelectTab,
    this.onTapMisRutinas,
  });

  /// Resuelve el tap sobre [tab] respetando tanto `onSelectTab` como `onTapMisRutinas`.
  void _handleTap(AppNavTab tab) {
    if (onSelectTab != null) {
      onSelectTab!(tab);
      return;
    }
    if (tab == AppNavTab.misRutinas) {
      onTapMisRutinas?.call();
    }
  }

  /// Renderiza la barra inferior plana de `64px` con borde superior `1px solid #E2E8F0`.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardSurface,
        border: Border(
          top: BorderSide(
            color: colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              Expanded(
                child: _BottomNavItem(
                  key: const Key('bottom_nav_mis_rutinas'),
                  icon: Icons.fitness_center_rounded,
                  label: 'Mis rutinas',
                  selected: activeTab == AppNavTab.misRutinas,
                  onTap: () => _handleTap(AppNavTab.misRutinas),
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  key: const Key('bottom_nav_progreso'),
                  icon: Icons.show_chart_rounded,
                  label: 'Progreso',
                  selected: activeTab == AppNavTab.progreso,
                  onTap: () => _handleTap(AppNavTab.progreso),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ítem individual de [AppBottomNavBar] conservando la estética plana de Stitch.
class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BottomNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final color = selected ? colors.actionCrimson : colors.textSecondary;

    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusControl,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTypography.labelSm.copyWith(
                  color: color,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
