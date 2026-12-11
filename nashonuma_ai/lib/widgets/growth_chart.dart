import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/who/growth_chart_data.dart';
import '../core/who/who_calculator.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../l10n/format.dart';
import '../l10n/translate.dart';
import '../utils/age.dart';
import 'severity_style.dart';

/// A child's measurements drawn over the WHO reference curves (median, ±2 and ±3 SD).
class GrowthChart extends StatelessWidget {
  const GrowthChart({super.key, required this.data, required this.dateOfBirth, this.height = 300});

  final GrowthChartData data;
  final DateTime dateOfBirth;
  final double height;

  /// Colour of the child's own line; reference curves never use it.
  static const childColor = AppColors.primary;

  static Color curveColor(double z) {
    final a = z.abs();
    if (a >= 3) return AppColors.danger.withValues(alpha: 0.75);
    if (a >= 2) return AppColors.warning;
    return AppColors.success;
  }

  static String unit(GrowthIndicator i) => switch (i) {
        GrowthIndicator.hfa => 'cm',
        GrowthIndicator.wfa => 'kg',
        _ => 'kg/m²',
      };

  /// Tick spacing in years, so labels stay readable on a narrow screen.
  static double xInterval(double span) => span <= 3 ? 0.5 : (span <= 8 ? 1 : (span <= 12 ? 2 : 3));

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted);
    final bars = <LineChartBarData>[
      for (final c in data.curves)
        LineChartBarData(
          spots: [for (final p in c.points) FlSpot(p.ageYears, p.value)],
          color: curveColor(c.z),
          barWidth: c.z == 0 ? 2 : 1.5,
          dashArray: c.z.abs() >= 3 ? [5, 4] : null,
          dotData: const FlDotData(show: false),
        ),
      if (data.hasPoints)
        LineChartBarData(
          spots: [for (final p in data.points) FlSpot(p.ageYears, p.value)],
          color: childColor,
          barWidth: 2.5,
          dotData: FlDotData(
            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
              radius: 4.5,
              color: AppColors.surface,
              strokeWidth: 2.5,
              strokeColor: childColor,
            ),
          ),
        ),
    ];
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: data.minX,
          maxX: data.maxX,
          minY: data.minY,
          maxY: data.maxY,
          clipData: const FlClipData.all(),
          lineBarsData: bars,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(
            drawVerticalLine: false,
            horizontalInterval: null,
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(meta.formattedValue, style: label),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              axisNameSize: 20,
              axisNameWidget: Text(context.tr('Age (years)'), style: label),
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: xInterval(data.maxX - data.minX),
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(meta.formattedValue, style: label),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchSpotThreshold: 28,
            getTouchedSpotIndicator: (bar, indexes) => [
              for (final _ in indexes)
                if (bar.color == childColor)
                  const TouchedSpotIndicatorData(
                    FlLine(color: AppColors.border, strokeWidth: 1),
                    FlDotData(show: true),
                  )
                else
                  const TouchedSpotIndicatorData(FlLine(strokeWidth: 0), FlDotData(show: false)),
            ],
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              maxContentWidth: 200,
              getTooltipColor: (_) => AppColors.textPrimary,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  if (s.bar.color != childColor)
                    null
                  else
                    _tooltip(context, data.points[s.spotIndex]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  LineTooltipItem _tooltip(BuildContext context, ChartPoint p) {
    final age = Age.between(dateOfBirth, p.measuredOn);
    return LineTooltipItem(
      '${formatDate(context, p.measuredOn)}\n'
      '${context.tr('Age {age}', {'age': ageLabel(context, age)})}\n'
      '${p.value.toStringAsFixed(p.value >= 30 ? 1 : 2)} ${unit(data.indicator)} · z ${formatZ(p.z)}',
      const TextStyle(color: AppColors.textOnDark, fontSize: 12, height: 1.35),
    );
  }
}

/// Explains the lines on a [GrowthChart].
class GrowthChartLegend extends StatelessWidget {
  const GrowthChartLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodySmall;
    Widget item(Color color, String name, {bool dashed = false}) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              child: dashed
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [for (var i = 0; i < 3; i++) Container(width: 5, height: 2, color: color)],
                    )
                  : Container(height: 2.5, color: color),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            Text(name, style: text),
          ],
        );
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        item(GrowthChart.curveColor(0), context.tr('Median')),
        item(GrowthChart.curveColor(2), '±2 SD'),
        item(GrowthChart.curveColor(3), '±3 SD', dashed: true),
        item(GrowthChart.childColor, context.tr('This child')),
      ],
    );
  }
}
