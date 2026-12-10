import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/repositories/routines_repository_impl.dart';

/// Modal plano en modo claro para editar el nombre de una rutina (`RF-04` / D3),
/// fiel a la estructura del diálogo de renombrado en Google Stitch.
class RenameRoutineSheet extends StatefulWidget {
  final String initialName;

  const RenameRoutineSheet({super.key, required this.initialName});

  /// Despliega el modal y retorna el nuevo nombre validado (`trim`), o `null` si se canceló.
  static Future<String?> show(
    BuildContext context, {
    required String initialName,
  }) {
    return showDialog<String>(
      context: context,
      barrierColor: const Color(0x660B1C30),
      builder: (_) => RenameRoutineSheet(initialName: initialName),
    );
  }

  @override
  State<RenameRoutineSheet> createState() => _RenameRoutineSheetState();
}

class _RenameRoutineSheetState extends State<RenameRoutineSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  /// Inicializa el campo con el nombre actual seleccionando el texto para edición rápida.
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  /// Libera el controlador de texto al cerrar el modal.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Valida que el nombre no sea vacío ni supere 100 caracteres.
  String? _validateName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Ingresá un nombre para la rutina.';
    }
    if (trimmed.length > RoutinesRepositoryImpl.maxRoutineNameLength) {
      return 'Máximo 100 caracteres.';
    }
    return null;
  }

  /// Valida y cierra el modal devolviendo el nuevo nombre limpio.
  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  /// Construye el diálogo plano `#FFFFFF` con borde `1px solid #E2E8F0`.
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
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Renombrar rutina',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineSm.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.brandAccent,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        foregroundColor: colors.textSecondary,
                        minimumSize: const Size(36, 36),
                        fixedSize: const Size(36, 36),
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'NOMBRE DE LA RUTINA',
                  style: AppTypography.labelSm.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                TextFormField(
                  key: const Key('rename_routine_input'),
                  controller: _controller,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  validator: _validateName,
                  onFieldSubmitted: (_) => _submit(),
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      RoutinesRepositoryImpl.maxRoutineNameLength,
                    ),
                  ],
                  style: AppTypography.bodyLg.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Escribí el nuevo nombre...',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: AppSpacing.touchHeightSecondary,
                        child: OutlinedButton(
                          key: const Key('rename_cancel_button'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.textPrimary,
                            side: BorderSide(
                              color: colors.border,
                              width: AppSpacing.strokeThin,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            'Cancelar',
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
                          key: const Key('rename_save_button'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(
                              64,
                              AppSpacing.touchHeightSecondary,
                            ),
                          ),
                          onPressed: _submit,
                          child: Text(
                            'Guardar',
                            style: AppTypography.labelMd.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
