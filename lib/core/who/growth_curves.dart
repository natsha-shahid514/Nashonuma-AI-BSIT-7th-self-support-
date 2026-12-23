import 'dart:math' as math;

import '../../models/child.dart';
import 'lms.dart';
import 'who_calculator.dart';
import 'who_tables.dart';

/// One point on a growth chart: age in years and a value (cm, kg or kg/m²).
class CurvePoint {
  const CurvePoint(this.ageYears, this.value);

  final double ageYears;
  final double value;
}

/// A WHO reference curve: the values that sit at a fixed z-score at each age.
class ReferenceCurve {
  const ReferenceCurve(this.z, this.points);

  /// Standard deviations from the median (-3, -2, 0, +2, +3 ...).
  final double z;
  final List<CurvePoint> points;
}

/// Indicators that can be drawn against age.
const chartIndicators = [GrowthIndicator.hfa, GrowthIndicator.wfa, GrowthIndicator.bfa];

/// Youngest and oldest age (in months) the WHO tables cover for [indicator].
/// Weight-for-age stops at 10 years: WHO gives no reference beyond it.
({double min, double max}) chartAgeRangeMonths(GrowthIndicator indicator) => switch (indicator) {
      GrowthIndicator.wfa => (min: 0.0, max: 120.0),
      _ => (min: 0.0, max: 228.0),
    };

/// The value at z-score [z] for a given LMS row: the inverse of the z-score formula.
double valueAtZ(Lms lms, double z) {
  if (lms.l == 0) return lms.m * math.exp(lms.s * z);
  return lms.m * math.pow(1 + lms.l * lms.s * z, 1 / lms.l);
}

extension GrowthCurves on WhoCalculator {
  /// The LMS row for [indicator] at [ageMonths], using the 2006 Standards below
  /// 60 months and the 2007 Reference from 60 months, as the z-score code does.
  /// Null where WHO has no table for that age.
  Lms? lmsForAge(GrowthIndicator indicator, Sex sex, double ageMonths) {
    final s = sex == Sex.male ? 1 : 2;
    if (ageMonths < 60) {
      final table = switch (indicator) {
        GrowthIndicator.hfa => WhoTable.lenanthro,
        GrowthIndicator.wfa => WhoTable.weianthro,
        GrowthIndicator.bfa => WhoTable.bmianthro,
        _ => null,
      };
      if (table == null) return null;
      final day = roundUp(ageMonths * WhoCalculator.daysPerMonth).clamp(0, 1826);
      return tables.at(table, s, day);
    }
    final table = switch (indicator) {
      GrowthIndicator.hfa => WhoTable.hfawho2007,
      GrowthIndicator.wfa => WhoTable.wfawho2007,
      GrowthIndicator.bfa => WhoTable.bfawho2007,
      _ => null,
    };
    if (table == null) return null;
    final whole = ageMonths.truncate();
    final lo = tables.at(table, s, whole);
    if (lo == null) return null;
    final frac = ageMonths - whole;
    if (frac == 0) return lo;
    final hi = tables.at(table, s, whole + 1);
    return hi == null ? lo : lo.lerp(hi, frac);
  }

  /// Reference curves for [indicator] between [fromMonths] and [toMonths],
  /// one point a month (plus the end), skipping ages the tables do not cover.
  List<ReferenceCurve> referenceCurves(
    GrowthIndicator indicator,
    Sex sex, {
    required double fromMonths,
    required double toMonths,
    List<double> zs = const [-3, -2, 0, 2, 3],
  }) {
    final ages = <double>[
      for (var m = fromMonths.ceilToDouble(); m < toMonths; m += 1) m,
      toMonths,
    ];
    return [
      for (final z in zs)
        ReferenceCurve(z, [
          for (final age in ages)
            if (lmsForAge(indicator, sex, age) case final lms?) CurvePoint(age / 12, valueAtZ(lms, z)),
        ]),
    ];
  }
}
