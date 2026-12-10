import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../providers/theme_provider.dart';

/// Barra superior institucional plana y reutilizable para todas las pantallas de Stitch.
///
/// Fila única (`64px`) con flecha de retroceso opcional **al lado del logo** (sin subtítulo),
/// logo circular `32px` (con placa clara en modo oscuro, D2), título, toggle de tema,
/// botón opcional `Salir` y avatar.
class BrandTopBar extends StatelessWidget implements PreferredSizeWidget {
  /// Título mostrado a la derecha del logo (por defecto `'LE GROUPE GYM'`).
  final String title;

  /// Si es `true`, renderiza el título en mayúsculas con peso extra-bold de marca.
  final bool uppercaseBrandTitle;

  /// Iniciales del socio autenticado para el avatar derecho; si es `null`, muestra ícono `person`.
  final String? memberInitials;

  /// Callback opcional para mostrar el botón `Salir` junto al avatar.
  final VoidCallback? onLogout;

  /// Texto accesible (tooltip) del botón de retroceso; no se renderiza como subtítulo.
  final String? backLabel;

  /// Acción ejecutada al pulsar la flecha de retroceso ubicada al lado del logo.
  final VoidCallback? onBack;

  const BrandTopBar({
    super.key,
    this.title = 'LE GROUPE GYM',
    this.uppercaseBrandTitle = true,
    this.memberInitials,
    this.onLogout,
    this.backLabel,
    this.onBack,
  });

  @override
  Size get preferredSize =>
      const Size.fromHeight(64 + AppSpacing.strokeThin);

  /// Construye la cabecera plana de `64px` con divisor inferior `1px solid`.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardSurface,
        border: Border(
          bottom: BorderSide(
            color: colors.border,
            width: AppSpacing.strokeThin,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onBack != null) ...[
                        IconButton(
                          key: const Key('top_bar_back_button'),
                          tooltip: backLabel ?? 'Volver',
                          onPressed: onBack,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            size: 22,
                            color: colors.brandAccent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Expanded(
                        child: _LogoAndTitle(
                          title: title,
                          uppercaseBrandTitle: uppercaseBrandTitle,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _TrailingUserActions(
                  memberInitials: memberInitials,
                  onLogout: onLogout,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sub-widget atómico con el logo circular oficial (sobre placa clara en modo oscuro, D2) y título.
class _LogoAndTitle extends StatelessWidget {
  final String title;
  final bool uppercaseBrandTitle;

  const _LogoAndTitle({
    required this.title,
    required this.uppercaseBrandTitle,
  });

  /// Renderiza el logo de `32px` seguido por el título institucional o contextual.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = context.isDarkMode;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          padding: isDark ? const EdgeInsets.all(2) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFFF8FAFC) : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Image.asset(
              AppAssets.logo,
              width: 32,
              height: 32,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            uppercaseBrandTitle ? title.toUpperCase() : title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: uppercaseBrandTitle
                ? AppTypography.headlineSm.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: colors.brandAccent,
                  )
                : AppTypography.headlineSm.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.brandAccent,
                  ),
          ),
        ),
      ],
    );
  }
}

/// Sub-widget atómico derecho con botón de modo claro/oscuro, `Salir` opcional y avatar.
class _TrailingUserActions extends ConsumerWidget {
  final String? memberInitials;
  final VoidCallback? onLogout;

  const _TrailingUserActions({
    required this.memberInitials,
    required this.onLogout,
  });

  /// Renderiza el toggle de tema y los controles de cuenta del socio.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('theme_toggle_button'),
          tooltip: isDark ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro',
          onPressed: () =>
              ref.read(themeModeProvider.notifier).toggleTheme(brightness),
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 20,
            color: colors.brandAccent,
          ),
          visualDensity: VisualDensity.compact,
        ),
        if (onLogout != null) ...[
          TextButton.icon(
            key: const Key('logout_button'),
            onPressed: onLogout,
            icon: Icon(
              Icons.logout_rounded,
              size: 18,
              color: colors.brandAccent,
            ),
            label: Text(
              'Salir',
              style: TextStyle(color: colors.brandAccent),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.brandAccent,
            shape: BoxShape.circle,
          ),
          child: memberInitials != null
              ? Text(
                  memberInitials!,
                  style: AppTypography.labelSm.copyWith(
                    color: isDark ? colors.canvas : colors.cardSurface,
                    letterSpacing: 0.3,
                  ),
                )
              : Icon(
                  Icons.person_outline_rounded,
                  color: isDark ? colors.canvas : colors.cardSurface,
                  size: 18,
                ),
        ),
      ],
    );
  }
}
