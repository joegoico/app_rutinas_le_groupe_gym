import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/rutina_entities.dart';

/// Estado visual del indicador de última carga para un ejercicio en modo lectura.
enum LastLoadStatus {
  /// Consultando aún `obtener_ultimas_cargas`.
  loading,

  /// Consulta resuelta (con o sin registro previo en historial).
  ready,

  /// La consulta histórica falló, pero la estructura del día sí está disponible.
  unavailable,
}

/// Insignia inferior de solo lectura que presenta el último peso y repeticiones
/// levantados por el alumno o `'Sin registro previo'` si es la primera vez.
class LastLoadBadge extends StatelessWidget {
  final LastLoadStatus status;
  final UltimaCarga? carga;

  const LastLoadBadge({
    super.key,
    required this.status,
    this.carga,
  });

  static const List<String> _months = <String>[
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_months[local.month - 1]}';
  }

  /// Construye la banda plana de referencia histórica según [status] y [carga].
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: colors.ghostHover,
        borderRadius: AppSpacing.borderRadiusControl,
      ),
      child: Row(
        children: [
          Icon(
            Icons.history_rounded,
            size: 18,
            color: colors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _LastLoadContent(
              status: status,
              carga: carga,
              formattedDate:
                  carga != null ? _formatDate(carga!.fechaRegistro) : '',
            ),
          ),
        ],
      ),
    );
  }
}

/// Contenido textual desacoplado de [LastLoadBadge] para cumplir separación de widgets.
class _LastLoadContent extends StatelessWidget {
  final LastLoadStatus status;
  final UltimaCarga? carga;
  final String formattedDate;

  const _LastLoadContent({
    required this.status,
    required this.carga,
    required this.formattedDate,
  });

  /// Renderiza el texto exacto según disponibilidad de historial previo.
  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    if (status == LastLoadStatus.loading) {
      return Text(
        'Consultando último registro...',
        style: AppTypography.bodyMd.copyWith(color: colors.textSecondary),
      );
    }

    if (status == LastLoadStatus.unavailable) {
      return Text(
        'Últimas cargas no disponibles',
        style: AppTypography.bodyMd.copyWith(color: colors.textSecondary),
      );
    }

    if (carga == null) {
      return Text(
        'Sin registro previo',
        style: AppTypography.bodyMd.copyWith(color: colors.textSecondary),
      );
    }

    return RichText(
      text: TextSpan(
        style: AppTypography.bodyMd.copyWith(color: colors.textSecondary),
        children: [
          const TextSpan(text: 'Último registro: '),
          TextSpan(
            text:
                '${carga!.pesoFormateado} × ${carga!.ultimasRepeticiones} reps',
            style: AppTypography.tabular(
              AppTypography.bodyMd.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextSpan(text: ' · $formattedDate'),
        ],
      ),
    );
  }
}
