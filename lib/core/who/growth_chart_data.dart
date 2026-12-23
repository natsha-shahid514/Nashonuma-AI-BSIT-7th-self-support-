import 'dart:math' as math;

import '../../models/child.dart';
import '../../models/measurement.dart';
import '../../utils/age.dart';
import 'growth_curves.dart';
import 'who_calculator.dart';

/// One of the child's visits as drawn on a chart.
class ChartPoint {
  const ChartPoint({
    required this.measurementId,
    required this.measuredOn,
    required this.ageYears,
    required this.value,
    required this.z,
  });

  final int? measurementId;
  final DateTime measuredOn;
  final double ageYears;

  /// cm for height-for-age, kg for weight-for-age, kg/m² for BMI-for-age.
  final double value;

  /// The WHO z-score for this point.
  final double z;
}

/// Everything needed to draw one growth chart for one child.
class GrowthChartData {
  const GrowthChartData({
    required this.indicator,
    required this.points,
    required this.curves,
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
    required this.notPlotted,
    this.unavailable,
  });

  final GrowthIndicator indicator;

  /// The child's visits, oldest first.
  final List<ChartPoint> points;
  final List<ReferenceCurve> curves;

  /// Age window in years.
  final double minX, maxX;
  final double minY, maxY;

  /// Visits that cannot be drawn: implausible, no value, or outside the WHO tables.
  final int notPlotted;

  /// Why there is no chart at all (the child is outside this reference's ages).
  final String? unavailable;

  bool get hasPoints => points.isNotEmpty;

  /// The newest visit's z-score minus the one before it, or null with fewer than two visits.
  double? get zChange => points.length < 2 ? null : points.last.z - points[points.length - 2].z;

  /// Smallest age window, in years, so one or two visits still show a readable curve.
  static const minWindowYears = 2.0;

  /// [today] is only for tests.
  static GrowthChartData build(
    WhoCalculator who,
    Child child,
    List<Measurement> visits,
    GrowthIndicator indicator, {
    DateTime? today,
  }) {
    final range = chartAgeRangeMonths(indicator);
    final points = <ChartPoint>[];
    var notPlotted = 0;

    final sorted = [...visits]..sort((a, b) => a.measuredOn.compareTo(b.measuredOn));
    for (final m in sorted) {
      final days = daysBetween(child.dateOfBirth, m.measuredOn);
      final z = who.assess(
        sex: child.sex,
        ageDays: days.toDouble(),
        weightKg: m.weightKg,
        lengthHeightCm: m.heightCm,
        method: m.heightMethod,
        muacCm: m.muacCm,
        oedema: m.oedema,
      );
      final score = z.zFor(indicator);
      // The chart plots the value the z-score was calculated from, so a point
      // always sits where its z-score says (height after WHO's lying/standing adjustment).
      final value = switch (indicator) {
        GrowthIndicator.hfa => z.lengthHeightCm,
        GrowthIndicator.wfa => m.weightKg,
        GrowthIndicator.bfa => z.bmi,
        _ => null,
      };
      final inRange = z.ageMonths >= range.min && z.ageMonths <= range.max;
      if (score == null || value == null || z.implausible.contains(indicator) || !inRange) {
        // Only count visits that had something to plot for this indicator.
        final hadInput = switch (indicator) {
          GrowthIndicator.hfa => m.heightCm != null,
          GrowthIndicator.wfa => m.weightKg != null,
          _ => m.heightCm != null && m.weightKg != null,
        };
        if (hadInput && !m.oedema) notPlotted++;
        continue;
      }
      points.add(ChartPoint(
        measurementId: m.id,
        measuredOn: m.measuredOn,
        ageYears: z.ageMonths / 12,
        value: value,
        z: score,
      ));
    }

    final maxYears = range.max / 12;
    final childYears = daysBetween(child.dateOfBirth, today ?? DateTime.now()) / 365.25;
    if (points.isEmpty && childYears > maxYears + 1) {
      return GrowthChartData(
        indicator: indicator, points: points, curves: const [], minX: 0, maxX: maxYears,
        minY: 0, maxY: 1, notPlotted: notPlotted,
        unavailable: indicator == GrowthIndicator.wfa
            ? 'WHO has no weight-for-age reference above 10 years. Use BMI-for-age instead.'
            : 'This child is older than the WHO reference ages.',
      );
    }

    // Window: from the year before the first visit to the year after the last,
    // at least two years wide, never beyond the reference. With no visits, show
    // the child's current age.
    final ages = points.isEmpty ? [math.min(childYears, maxYears)] : [for (final p in points) p.ageYears];
    var minX = math.max(0.0, (ages.reduce(math.min) - 0.5).floorToDouble());
    var maxX = math.min(maxYears, (ages.reduce(math.max) + 0.5).ceilToDouble());
    if (maxX - minX < minWindowYears) {
      maxX = math.min(maxYears, minX + minWindowYears);
      minX = math.max(0, maxX - minWindowYears);
    }

    final curves = who.referenceCurves(indicator, child.sex, fromMonths: minX * 12, toMonths: maxX * 12);
    final values = [
      for (final c in curves) for (final p in c.points) p.value,
      for (final p in points) p.value,
    ];
    final lo = values.isEmpty ? 0.0 : values.reduce(math.min);
    final hi = values.isEmpty ? 1.0 : values.reduce(math.max);
    final pad = (hi - lo) * 0.05;
    return GrowthChartData(
      indicator: indicator, points: points, curves: curves, minX: minX, maxX: maxX,
      minY: math.max(0, (lo - pad).floorToDouble()), maxY: (hi + pad).ceilToDouble(), notPlotted: notPlotted,
    );
  }
}
