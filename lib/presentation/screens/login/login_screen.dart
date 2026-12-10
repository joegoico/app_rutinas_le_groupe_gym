import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../providers/auth_provider.dart';
import 'widgets/email_entry_card.dart';
import 'widgets/login_ergonomic_footer.dart';
import 'widgets/login_hero_header.dart';
import 'widgets/login_top_bar.dart';

/// Pantalla de acceso sin contraseña mediante Email (`RF-01` / `CON-05`).
///
/// Ensambla los sub-widgets modulares en modo claro plano (`#F8F9FA`)
/// manteniendo responsividad móvil/web centrada hasta `384px` (`max-w-sm` en Stitch).
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  /// Conecta el estado reactivo de [authNotifierProvider] con la vista de ingreso.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final authNotifier = ref.read(authNotifierProvider.notifier);

    return Scaffold(
      backgroundColor: context.appColors.canvas,
      appBar: const LoginTopBar(),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - (AppSpacing.lg * 2))
                      .clamp(0.0, double.infinity),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 384),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const LoginHeroHeader(),
                        const SizedBox(height: AppSpacing.xl),
                        EmailEntryCard(
                          isSubmitting: authState.isSubmitting,
                          errorMessage: authState.errorMessage,
                          onSubmit: authNotifier.loginWithEmail,
                          onInputChanged: authNotifier.clearError,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        const LoginErgonomicFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
