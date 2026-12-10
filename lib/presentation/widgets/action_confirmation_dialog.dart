import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Configuración inmutable que adapta los textos e ícono del diálogo único
/// [ActionConfirmationDialog] según el disparador que solicita confirmación.
final class ActionConfirmationConfig {
  /// Título breve y directo de la acción a confirmar o cancelar.
  final String title;

  /// Descripción clara de la consecuencia de confirmar la acción.
  final String message;

  /// Etiqueta del botón de confirmación primaria (por defecto `'Confirmar'`).
  final String confirmLabel;

  /// Etiqueta del botón de cancelación (por defecto `'Cancelar'`).
  final String cancelLabel;

  /// Lista opcional de detalles o elementos pendientes (p. ej. bloques incompletos en `RF-13`).
  final List<String> details;

  /// Ícono representativo mostrado en el encabezado del modal.
  final IconData icon;

  /// Marca acciones irreversibles o destructivas (p. ej. cerrar sesión o cancelar entreno).
  final bool isDestructive;

  /// Crea una configuración personalizada para cualquier disparador de confirmación.
  const ActionConfirmationConfig({
    required this.title,
    required this.message,
    this.confirmLabel = 'Confirmar',
    this.cancelLabel = 'Cancelar',
    this.details = const [],
    this.icon = Icons.help_outline_rounded,
    this.isDestructive = false,
  });

  /// Disparador estándar para cerrar la sesión local del alumno en el dispositivo.
  const ActionConfirmationConfig.logout()
    : title = 'Cerrar sesión',
      message =
          '¿Querés cerrar tu sesión en este dispositivo? Vas a tener que ingresar tu email nuevamente para acceder.',
      confirmLabel = 'Cerrar sesión',
      cancelLabel = 'Cancelar',
      details = const [],
      icon = Icons.logout_rounded,
      isDestructive = true;

  /// Disparador para confirmar el cambio de nombre de una rutina (`RF-04`).
  factory ActionConfirmationConfig.renameRoutine({required String newName}) {
    final trimmed = newName.trim();
    return ActionConfirmationConfig(
      title: 'Renombrar rutina',
      message:
          '¿Confirmás cambiar el nombre de tu rutina a "$trimmed"?',
      confirmLabel: 'Guardar nombre',
      cancelLabel: 'Cancelar',
      icon: Icons.edit_outlined,
    );
  }

  /// Disparador para sustitución temporal de un ejercicio en sesión (`RF-11`).
  factory ActionConfirmationConfig.swapExercise({
    required String currentExercise,
    String? newExercise,
  }) {
    final target = newExercise != null && newExercise.trim().isNotEmpty
        ? ' por ${newExercise.trim()}'
        : '';
    return ActionConfirmationConfig(
      title: 'Cambiar ejercicio',
      message:
          '¿Querés reemplazar $currentExercise$target únicamente durante esta sesión?',
      confirmLabel: 'Cambiar',
      cancelLabel: 'Cancelar',
      details: const ['No modifica la rutina original asignada por tu profesor.'],
      icon: Icons.swap_horiz_rounded,
    );
  }

  /// Disparador para omisión temporal de un ejercicio en la sesión activa (`RF-11`).
  factory ActionConfirmationConfig.omitExercise({
    required String exerciseName,
  }) {
    return ActionConfirmationConfig(
      title: 'Omitir ejercicio',
      message:
          '¿Querés quitar $exerciseName solo de este entrenamiento?',
      confirmLabel: 'Omitir',
      cancelLabel: 'Cancelar',
      details: const ['Volverá a aparecer en tu próxima sesión de este día.'],
      icon: Icons.remove_circle_outline_rounded,
      isDestructive: true,
    );
  }

  /// Disparador para enviar una solicitud de cambio permanente al profesor (`RF-12`).
  factory ActionConfirmationConfig.permanentChangeRequest({
    required String exerciseName,
  }) {
    return ActionConfirmationConfig(
      title: 'Enviar solicitud',
      message:
          '¿Confirmás solicitar el cambio permanente de $exerciseName? Tu profesor revisará el pedido.',
      confirmLabel: 'Enviar solicitud',
      cancelLabel: 'Cancelar',
      icon: Icons.send_outlined,
    );
  }

  /// Disparador para eliminar una serie de un ejercicio en la sesión activa.
  factory ActionConfirmationConfig.removeSet({
    required int setNumber,
    required String exerciseName,
  }) {
    return ActionConfirmationConfig(
      title: 'Eliminar serie',
      message: '¿Querés eliminar la serie #$setNumber de $exerciseName?',
      confirmLabel: 'Eliminar',
      cancelLabel: 'Cancelar',
      icon: Icons.delete_outline_rounded,
      isDestructive: true,
    );
  }

  /// Disparador para cancelar y descartar el entrenamiento activo en almacenamiento local.
  const ActionConfirmationConfig.cancelWorkout()
    : title = 'Cancelar entrenamiento',
      message =
          'Si cancelás, se descartarán todas las series registradas en esta sesión y no se guardarán en tu historial.',
      confirmLabel = 'Descartar sesión',
      cancelLabel = 'Seguir entrenando',
      details = const [],
      icon = Icons.delete_outline_rounded,
      isDestructive = true;

  /// Disparador para finalizar entrenamiento, listando pendientes si existen (`RF-08` / `RF-13`).
  factory ActionConfirmationConfig.finishWorkout({
    List<String> incompleteItems = const [],
  }) {
    final hasIncomplete = incompleteItems.isNotEmpty;
    return ActionConfirmationConfig(
      title: hasIncomplete ? 'Bloques sin completar' : 'Finalizar entrenamiento',
      message: hasIncomplete
          ? 'Tenés ejercicios o series pendientes sin registrar. ¿Querés finalizar igualmente?'
          : '¿Confirmás finalizar la sesión y guardar todas tus series registradas?',
      confirmLabel: 'Finalizar',
      cancelLabel: 'Continuar',
      details: incompleteItems,
      icon: hasIncomplete
          ? Icons.warning_amber_rounded
          : Icons.check_circle_outline_rounded,
      isDestructive: false,
    );
  }
}

/// Widget y coordinador único centralizado para confirmar o cancelar cualquier
/// acción crítica del usuario (cerrar sesión, renombrar rutina, cambiar ejercicio,
/// enviar solicitudes o cancelar/finalizar sesiones).
///
/// Aplica la estética plana de Google Stitch (`#FFFFFF`, borde `1px solid #E2E8F0`,
/// radio `12px`, sin sombras ni modo oscuro) variando únicamente el texto e ícono
/// provistos por [ActionConfirmationConfig].
class ActionConfirmationDialog extends StatelessWidget {
  /// Configuración visual y textual correspondiente al disparador actual.
  final ActionConfirmationConfig config;

  const ActionConfirmationDialog({super.key, required this.config});

  /// Muestra el diálogo único de confirmación sobre [context] y retorna `true`
  /// si el usuario confirma, o `false` si cancela o cierra el modal.
  static Future<bool> show(
    BuildContext context, {
    required ActionConfirmationConfig config,
    bool barrierDismissible = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: const Color(0x660B1C30),
      builder: (_) => ActionConfirmationDialog(config: config),
    );
    return result ?? false;
  }

  /// Solicita confirmación al usuario y orquesta automáticamente la ejecución de
  /// [onConfirm] o [onCancel], retornando `true` si la acción fue confirmada.
  static Future<bool> execute(
    BuildContext context, {
    required ActionConfirmationConfig config,
    required FutureOr<void> Function() onConfirm,
    FutureOr<void> Function()? onCancel,
    bool barrierDismissible = true,
  }) async {
    final confirmed = await show(
      context,
      config: config,
      barrierDismissible: barrierDismissible,
    );

    if (confirmed) {
      await onConfirm();
      return true;
    }

    await onCancel?.call();
    return false;
  }

  /// Construye el contenedor plano del diálogo respetando el sistema de diseño Stitch.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Dialog(
      backgroundColor: colors.cardSurface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusCard,
        side: BorderSide(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 384),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ConfirmationHeader(
                title: config.title,
                icon: config.icon,
                isDestructive: config.isDestructive,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                config.message,
                style: AppTypography.bodyMd.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              if (config.details.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _ConfirmationDetailsBox(
                  details: config.details,
                  isDestructive: config.isDestructive,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _ConfirmationActionsRow(
                cancelLabel: config.cancelLabel,
                confirmLabel: config.confirmLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Encabezado atómico del diálogo con badge de ícono, título y cierre rápido `X`.
class _ConfirmationHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isDestructive;

  const _ConfirmationHeader({
    required this.title,
    required this.icon,
    required this.isDestructive,
  });

  /// Renderiza el ícono temático, el título en `#1B365D` y el botón de cierre.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final badgeBg = isDestructive
        ? colors.actionCrimson.withValues(alpha: 0.14)
        : colors.ghostHover;
    final badgeIconColor = isDestructive
        ? colors.actionCrimson
        : colors.brandAccent;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: AppSpacing.borderRadiusControl,
            border: Border.all(
              color: colors.border,
              width: AppSpacing.strokeThin,
            ),
          ),
          child: Icon(icon, size: 18, color: badgeIconColor),
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Text(
            title,
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.brandAccent,
            ),
          ),
        ),
        IconButton(
          key: const Key('confirmation_close_button'),
          tooltip: 'Cerrar',
          onPressed: () => Navigator.of(context).pop(false),
          style: IconButton.styleFrom(
            foregroundColor: colors.textSecondary,
            minimumSize: const Size(36, 36),
            fixedSize: const Size(36, 36),
            padding: EdgeInsets.zero,
          ),
          icon: const Icon(Icons.close_rounded, size: 20),
        ),
      ],
    );
  }
}

/// Bloque informativo secundario plano para listar ítems afectados o pendientes.
class _ConfirmationDetailsBox extends StatelessWidget {
  final List<String> details;
  final bool isDestructive;

  const _ConfirmationDetailsBox({
    required this.details,
    required this.isDestructive,
  });

  /// Renderiza la lista de detalles sobre fondo sutil con borde `1px solid`.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final dotColor = isDestructive ? colors.actionCrimson : colors.brandAccent;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: colors.ghostHover,
        borderRadius: AppSpacing.borderRadiusControl,
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < details.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.xs + 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    details[i],
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 13,
                      color: colors.brandAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Fila inferior de acciones táctiles (`>= 44px`) para cancelar o confirmar.
class _ConfirmationActionsRow extends StatelessWidget {
  final String cancelLabel;
  final String confirmLabel;

  const _ConfirmationActionsRow({
    required this.cancelLabel,
    required this.confirmLabel,
  });

  /// Renderiza el botón secundario neutro y el botón primario Rojo Carmesí.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: AppSpacing.touchHeightSecondary,
            child: OutlinedButton(
              key: const Key('confirmation_cancel_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.textPrimary,
                side: BorderSide(
                  color: colors.border,
                  width: AppSpacing.strokeThin,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                cancelLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMd.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: SizedBox(
            height: AppSpacing.touchHeightSecondary,
            child: ElevatedButton(
              key: const Key('confirmation_confirm_button'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(64, AppSpacing.touchHeightSecondary),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.of(context).pop(true);
              },
              child: Text(
                confirmLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMd.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
