import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Bloque superior de identidad y bienvenida en `LoginScreen`.
///
/// Reproduce el emblema circular de `96x96px`, la insignia `"TERMINAL DE ACCESO"`,
/// el título `"Control de Ingreso"` y la instrucción breve exportados de Stitch.
class LoginHeroHeader extends StatelessWidget {
  const LoginHeroHeader({super.key});

  /// Construye la columna centrada de presentación de marca sin efectos de brillo.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _GymLogoBadge(),
        const SizedBox(height: AppSpacing.lg),
        const _AccessTerminalChip(),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Control de Ingreso',
          style: AppTypography.headlineMd.copyWith(color: colors.brandAccent),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Text(
            'Ingresá para poder iniciar tu entrenamiento',
            style: AppTypography.bodyMd.copyWith(
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// Emblema circular plano de `96x96px` con marco `1px solid`.
class _GymLogoBadge extends StatelessWidget {
  const _GymLogoBadge();

  /// Renderiza el logo oficial de Le Groupe Gym dentro de un círculo claro para preservar contraste.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        shape: BoxShape.circle,
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: ClipOval(
        child: Image.asset(AppAssets.logo, fit: BoxFit.contain),
      ),
    );
  }
}

/// Píldora indicadora `"TERMINAL DE ACCESO"` con punto sólido institucional.
class _AccessTerminalChip extends StatelessWidget {
  const _AccessTerminalChip();

  /// Construye la etiqueta superior de contexto adaptada al tema actual.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.ghostHover,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.brandAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'TERMINAL DE ACCESO',
            style: AppTypography.labelSm.copyWith(
              color: colors.brandAccent,
            ),
          ),
        ],
      ),
    );
  }
}
