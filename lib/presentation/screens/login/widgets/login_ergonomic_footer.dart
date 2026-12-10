import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Pie ergonómico inferior de `LoginScreen` fiel al diseño de Google Stitch.
class LoginErgonomicFooter extends StatelessWidget {
  const LoginErgonomicFooter({super.key});

  /// Construye la leyenda de check-in instantáneo y el separador horizontal plano.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 16,
              color: colors.brandAccent,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                'Ingresá con tu email para visualizar tus rutinas y entrenamientos.',
                style: AppTypography.labelSm.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 48,
          height: 4,
          decoration: BoxDecoration(
            color: colors.border,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          ),
        ),
      ],
    );
  }
}
