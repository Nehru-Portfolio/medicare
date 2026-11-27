import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../domain/health_reading.dart';

/// Gráfico de linha da evolução de um indicador num período.
/// Na tensão arterial mostra duas linhas (sistólica e diastólica).
class IndicatorChart extends StatelessWidget {
  const IndicatorChart({
    super.key,
    required this.type,
    required this.readings,
    required this.start,
    required this.end,
    required this.heightCm,
  });

  final ReadingType type;

  /// Leituras no período (qualquer ordem).
  final List<HealthReading> readings;
  final DateTime start;
  final DateTime end;
  final double heightCm;

  double _x(DateTime t) => t.difference(start).inMinutes / (60 * 24);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sorted = [...readings]..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));
    if (sorted.length < 2) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text('Registe pelo menos 2 medições para ver o gráfico.',
              style: TextStyle(color: scheme.onSurfaceVariant)),
        ),
      );
    }

    final primary = scheme.primary;
    const secondaryColor = Color(0xFFE05297);
    final range = normalRange(type, heightCm: heightCm);

    final mainSpots = [for (final r in sorted) FlSpot(_x(r.measuredAt), r.value)];
    final secondarySpots = type == ReadingType.bloodPressure
        ? [for (final r in sorted) if (r.secondary != null) FlSpot(_x(r.measuredAt), r.secondary!)]
        : <FlSpot>[];

    final values = [
      ...mainSpots.map((s) => s.y),
      ...secondarySpots.map((s) => s.y),
      range.min,
      range.max,
    ];
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final pad = math.max((hi - lo) * 0.15, type == ReadingType.weight ? 1.0 : 5.0);
    final minY = (lo - pad).floorToDouble();
    final maxY = (hi + pad).ceilToDouble();
    final totalDays = _x(end);

    LineChartBarData line(List<FlSpot> spots, Color color) => LineChartBarData(
          spots: spots,
          isCurved: true,
          preventCurveOverShooting: true,
          color: color,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(show: spots.length <= 16),
          belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
        );

    HorizontalLine limit(double y) => HorizontalLine(
          y: y,
          color: const Color(0xFF27AE60).withValues(alpha: 0.7),
          strokeWidth: 1.2,
          dashArray: const [6, 4],
        );

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: totalDays,
              minY: minY,
              maxY: maxY,
              lineBarsData: [
                line(mainSpots, primary),
                if (secondarySpots.isNotEmpty) line(secondarySpots, secondaryColor),
              ],
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  if (type != ReadingType.bloodPressure) limit(range.min),
                  limit(range.max),
                  if (type == ReadingType.bloodPressure) limit(range.min),
                ],
              ),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: scheme.outlineVariant.withValues(alpha: 0.4), strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      // Os extremos (fora do intervalo regular) sobrepunham-se aos vizinhos.
                      if (value == meta.min || value == meta.max) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(formatNumber(value, decimals: 0),
                            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: math.max(1, (totalDays / 4).roundToDouble()),
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max && value != meta.min) return const SizedBox.shrink();
                      final date = start.add(Duration(minutes: (value * 24 * 60).round()));
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(formatDayMonth(date),
                            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => scheme.inverseSurface,
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${formatNumber(s.y)}${s.barIndex == 0 ? '\n${formatDayMonth(start.add(Duration(minutes: (s.x * 1440).round())))}' : ''}',
                        TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            if (type == ReadingType.bloodPressure) ...[
              _Legend(color: primary, label: 'Sistólica'),
              const _Legend(color: secondaryColor, label: 'Diastólica'),
            ],
            const _Legend(color: Color(0xFF27AE60), label: 'Limites de referência', dashed: true),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.dashed = false});

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: dashed ? 2 : 4,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
