import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/email_validator.dart';

/// Tarjeta principal de ingreso rápido por Email (`Rapid Entry Card` de Stitch).
///
/// Cumple con la estética plana (`#FFFFFF`, borde `1px solid #E2E8F0`, radio `12px`)
/// y objetivos táctiles de `54px` (`RNF-07`) para operación con una mano en sala.
class EmailEntryCard extends StatefulWidget {
  /// Indica si se está validando el correo electrónico contra Supabase.
  final bool isSubmitting;

  /// Mensaje plano de error a mostrar debajo del botón principal, si aplica.
  final String? errorMessage;

  /// Callback invocado al enviar el formulario con un email de formato válido.
  final ValueChanged<String> onSubmit;

  /// Callback invocado cuando el socio modifica o limpia el texto del input.
  final VoidCallback onInputChanged;

  const EmailEntryCard({
    super.key,
    required this.isSubmitting,
    required this.errorMessage,
    required this.onSubmit,
    required this.onInputChanged,
  });

  @override
  State<EmailEntryCard> createState() => _EmailEntryCardState();
}

class _EmailEntryCardState extends State<EmailEntryCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final FocusNode _emailFocusNode;
  bool _hasText = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  /// Inicializa el controlador y escucha cambios para alternar el botón de borrado.
  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _emailFocusNode = FocusNode();
    _emailController.addListener(_onTextUpdated);
  }

  /// Libera los recursos locales del campo de email al desmontar la tarjeta.
  @override
  void dispose() {
    _emailController
      ..removeListener(_onTextUpdated)
      ..dispose();
    _emailFocusNode.dispose();
    super.dispose();
  }

  /// Actualiza la visibilidad del botón `X` y limpia errores previos al tipear.
  void _onTextUpdated() {
    final hasChars = _emailController.text.isNotEmpty;
    if (hasChars != _hasText) {
      setState(() {
        _hasText = hasChars;
      });
    }
    widget.onInputChanged();
  }

  /// Vacía el campo de email, resetea la validación visual y devuelve el foco.
  void _clearField() {
    setState(() {
      _autovalidateMode = AutovalidateMode.disabled;
      _emailController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _formKey.currentState?.reset();
      }
    });
    _emailFocusNode.requestFocus();
  }

  /// Valida el formulario, dispara vibración háptica y delega el envío del email.
  void _triggerSubmit() {
    if (widget.isSubmitting) return;

    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      _emailFocusNode.requestFocus();
      return;
    }

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    widget.onSubmit(EmailValidator.normalize(_emailController.text));
  }

  /// Construye la tarjeta blanca de formulario con input de email, CTA y estado.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ingresar Email',
                style: AppTypography.labelLg.copyWith(
                  color: colors.brandAccent,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              _EmailInputField(
                controller: _emailController,
                focusNode: _emailFocusNode,
                enabled: !widget.isSubmitting,
                showClearButton: _hasText && !widget.isSubmitting,
                onClear: _clearField,
                onSubmitted: (_) => _triggerSubmit(),
              ),
              const SizedBox(height: AppSpacing.md),
              _PrimaryCheckInButton(
                isSubmitting: widget.isSubmitting,
                onPressed: _triggerSubmit,
              ),
              if (widget.isSubmitting || widget.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                _LoginStatusFeedback(
                  isSubmitting: widget.isSubmitting,
                  errorMessage: widget.errorMessage,
                  onRetry: _triggerSubmit,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo de correo electrónico con altura táctil mínima de `54px`, teclado
/// `TextInputType.emailAddress`, validación de formato y botón de borrado rápido.
class _EmailInputField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool showClearButton;
  final VoidCallback onClear;
  final ValueChanged<String> onSubmitted;

  const _EmailInputField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.showClearButton,
    required this.onClear,
    required this.onSubmitted,
  });

  /// Evalúa el formato de correo electrónico ingresado retornando error o `null`.
  String? _validateEmail(String? value) {
    if (value == null || !EmailValidator.isValid(value)) {
      return 'Ingresá un correo electrónico válido.';
    }
    return null;
  }

  /// Construye el [TextFormField] configurado para ingreso ágil de correo.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return ConstrainedBox(
      key: const Key('email_input_field'),
      constraints: const BoxConstraints(minHeight: AppSpacing.touchHeightPrimary),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autocorrect: false,
        enableSuggestions: false,
        textAlign: TextAlign.center,
        validator: _validateEmail,
        onFieldSubmitted: onSubmitted,
        inputFormatters: [
          LengthLimitingTextInputFormatter(EmailValidator.maxLength),
        ],
        style: AppTypography.titleMd.copyWith(color: colors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Ej: alumno@email.com',
          hintStyle: AppTypography.bodyLg.copyWith(
            color: colors.textSecondary,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 15,
          ),
          prefixIcon: showClearButton
              ? const SizedBox(width: 44, height: 44)
              : null,
          suffixIcon: showClearButton
              ? Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: IconButton(
                    key: const Key('email_clear_button'),
                    tooltip: 'Limpiar campo',
                    onPressed: onClear,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.ghostHover,
                      foregroundColor: colors.textSecondary,
                      minimumSize: const Size(32, 32),
                      fixedSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Botón primario `"ACCEDER"` de `54px` en Rojo Carmesí (`#B8293D`).
class _PrimaryCheckInButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onPressed;

  const _PrimaryCheckInButton({
    required this.isSubmitting,
    required this.onPressed,
  });

  /// Renderiza el botón de acción principal deshabilitándolo mientras valida en red.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return SizedBox(
      height: AppSpacing.touchHeightPrimary,
      child: ElevatedButton.icon(
        key: const Key('email_submit_button'),
        onPressed: isSubmitting ? null : onPressed,
        icon: isSubmitting
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: colors.brandAccent,
                ),
              )
            : const Icon(Icons.bolt_rounded, size: 20),
        label: Text(
          'ACCEDER',
          style: AppTypography.labelLg.copyWith(
            color: isSubmitting ? colors.textSecondary : Colors.white,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }
}

/// Indicador dinámico inferior de validación en curso o rechazo neutro (`RF-01`).
class _LoginStatusFeedback extends StatelessWidget {
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback onRetry;

  const _LoginStatusFeedback({
    required this.isSubmitting,
    required this.errorMessage,
    required this.onRetry,
  });

  /// Construye el estado de carga o el contenedor plano de error según corresponda.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (isSubmitting) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: 16,
            color: colors.brandAccent,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Validando membresía deportiva...',
              style: AppTypography.labelMd.copyWith(
                color: colors.brandAccent,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 4,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: AppSpacing.borderRadiusControl,
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.25),
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 18,
                color: AppColors.onErrorContainer,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  errorMessage ?? '',
                  style: AppTypography.bodyMd.copyWith(
                    fontSize: 13,
                    color: AppColors.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 36,
            child: OutlinedButton.icon(
              key: const Key('login_retry_button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Intentar nuevamente'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onErrorContainer,
                side: BorderSide(
                  color: AppColors.onErrorContainer.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
