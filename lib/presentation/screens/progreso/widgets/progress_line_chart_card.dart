import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/progress_entities.dart';

/// Tarjeta con gráfico lineal plano de variable única en eje Y y filtro temporal (`RF-16`).
class ProgressLineChartCard extends StatelessWidget {
  /// Métrica actualmente graficada.
  final ProgressMetric metric;

  /// Rango temporal seleccionado (`1M`, `3M`, `6M`, `Todo`).
  final ProgressTimeframe timeframe;

  /// Puntos ordenados cronológicamente (`ASC`) ya filtrados por [timeframe].
  final List<ProgressChartPoint> points;

  /// Callback al cambiar el rango temporal.
  final ValueChanged<ProgressTimeframe> onTimeframeChanged;

  const ProgressLineChartCard({
    super.key,
    required this.metric,
    required this.timeframe,
    required this.points,
    required this.onTimeframeChanged,
  });

  /// Etiqueta superior descriptiva de la métrica única graficada.
  String get _metricTitle => switch (metric) {
    ProgressMetric.weight => 'PESO MÁXIMO (KG)',
    ProgressMetric.repsVolume => 'REPETICIONES TOTALES',
    ProgressMetric.estimated1Rm => '1RM ESTIMADO (KG)',
  };

  /// Sufijo de unidad de la métrica actual.
  String get _unit => switch (metric) {
    ProgressMetric.weight => 'kg',
    ProgressMetric.repsVolume => 'reps',
    ProgressMetric.estimated1Rm => 'kg',
  };

  /// Formatea el último valor destacado en `#B8293D`.
  String _formatValue(double val) {
    if (metric == ProgressMetric.repsVolume || val == val.roundToDouble()) {
      return '${val.round()} $_unit';
    }
    return '${val.toStringAsFixed(1)} $_unit';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final latestText = points.isNotEmpty
        ? _formatValue(points.last.value)
        : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppSpacing.borderRadiusCard,
        border: Border.all(
          color: colors.border,
          width: AppSpacing.strokeThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _metricTitle,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Text(
                latestText,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.actionCrimson,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: AppSpacing.chartHeight,
            width: double.infinity,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      'Sin registros en este período.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  )
                : CustomPaint(
                    key: const Key('progreso_line_chart'),
                    painter: _ProgressLineChartPainter(
                      points: points,
                      colors: colors,
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(height: 1, color: colors.border),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final entry in const [
                (ProgressTimeframe.oneMonth, '1M'),
                (ProgressTimeframe.threeMonths, '3M'),
                (ProgressTimeframe.sixMonths, '6M'),
                (ProgressTimeframe.all, 'Todo'),
              ]) ...[
                if (entry.$1 != ProgressTimeframe.oneMonth)
                  const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _TimeframePill(
                    label: entry.$2,
                    selected: timeframe == entry.$1,
                    onTap: () => onTimeframeChanged(entry.$1),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Pill compacta para seleccionar rango temporal (`1M`, `3M`, `6M`, `Todo`).
class _TimeframePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TimeframePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;
    final isDark = context.isDarkMode;

    return Material(
      color: selected ? colors.brandAccent : colors.cardSurface,
      borderRadius: AppSpacing.borderRadiusControl,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusControl,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.borderRadiusControl,
            border: Border.all(
              color: selected ? colors.brandAccent : colors.border,
              width: AppSpacing.strokeThin,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: selected
                  ? (isDark ? colors.canvas : colors.cardSurface)
                  : colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Painter plano fiel al SVG de Stitch adaptado al tema claro/oscuro.
class _ProgressLineChartPainter extends CustomPainter {
  final List<ProgressChartPoint> points;
  final AppSemanticColors colors;

  const _ProgressLineChartPainter({
    required this.points,
    required this.colors,
  });

  static const _months = <String>[
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  static String _shortDate(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    return '$d ${_months[local.month - 1]}';
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const padLeft = 36.0;
    const padRight = 14.0;
    const padTop = 14.0;
    const padBottom = 26.0;
    final plotW = math.max(size.width - padLeft - padRight, 1.0);
    final plotH = math.max(size.height - padTop - padBottom, 1.0);

    var rawMin = points.first.value;
    var rawMax = points.first.value;
    for (final p in points) {
      if (p.value < rawMin) rawMin = p.value;
      if (p.value > rawMax) rawMax = p.value;
    }

    final span = math.max(rawMax - rawMin, 4.0);
    final yMin = math.max(0.0, (rawMin - span * 0.2).floorToDouble());
    final yMax = (rawMax + span * 0.2).ceilToDouble();
    final yRange = math.max(yMax - yMin, 1.0);

    double xFor(int i) => points.length == 1
        ? padLeft + plotW / 2
        : padLeft + (i / (points.length - 1)) * plotW;

    double yFor(double val) => padTop + plotH - ((val - yMin) / yRange) * plotH;

    final gridPaint = Paint()
      ..color = colors.border
      ..strokeWidth = 1.0;

    final yTicks = <double>[yMin, (yMin + yRange * 0.5).roundToDouble(), yMax];
    for (final tick in yTicks) {
      final y = yFor(tick);
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: tick.round().toString(),
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padLeft - tp.width - 6, y - tp.height / 2));
    }

    final coords = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(xFor(i), yFor(points[i].value)),
    ];

    if (coords.length > 1) {
      final linePaint = Paint()
        ..color = colors.actionCrimson
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (final c in coords.skip(1)) {
        path.lineTo(c.dx, c.dy);
      }
      canvas.drawPath(path, linePaint);
    }

    final dotStroke = Paint()
      ..color = colors.cardSurface
      ..style = PaintingStyle.fill;
    final dotFill = Paint()
      ..color = colors.actionCrimson
      ..style = PaintingStyle.fill;

    for (var i = 0; i < coords.length; i++) {
      final c = coords[i];
      canvas.drawCircle(c, 5.5, dotStroke);
      canvas.drawCircle(c, 4.0, dotFill);

      final showLabel =
          coords.length <= 4 ||
          i == 0 ||
          i == coords.length - 1 ||
          i % 2 == 0;
      if (showLabel) {
        final tp = TextPainter(
          text: TextSpan(
            text: _shortDate(points[i].fecha),
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        double dx = c.dx - tp.width / 2;
        if (i == 0) dx = c.dx;
        if (i == coords.length - 1 && coords.length > 1) dx = c.dx - tp.width;
        dx = dx.clamp(0.0, math.max(0.0, size.width - tp.width));
        tp.paint(canvas, Offset(dx, size.height - tp.height - 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressLineChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.colors != colors;
  }
}
