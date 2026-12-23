import 'dart:math' as math;

/// One row of a WHO reference table: skewness (L), median (M) and
/// coefficient of variation (S) for a given sex and age or length/height.
class Lms {
  const Lms(this.l, this.m, this.s);

  final double l;
  final double m;
  final double s;

  /// Linear interpolation: `this` at t = 0, [other] at t = 1.
  Lms lerp(Lms other, double t) => Lms(l + t * (other.l - l), m + t * (other.m - m), s + t * (other.s - s));
}

/// Plain LMS z-score (WHO Child Growth Standards report, chapter 7).
/// Used for length/height-for-age.
double zScoreLms(double y, Lms lms) => (math.pow(y / lms.m, lms.l) - 1) / (lms.s * lms.l);

/// LMS z-score with WHO's restricted extension beyond ±3 SD.
///
/// Used for the weight-based indicators (weight-for-age, weight-for-length/
/// height, BMI-for-age) and MUAC-for-age, where extreme values would
/// otherwise be exaggerated by the skewed distribution.
double zScoreLmsAdjusted(double y, Lms lms) {
  final z = zScoreLms(y, lms);

  double sd(double k) => lms.m * math.pow(1 + lms.l * lms.s * k, 1 / lms.l);

  if (z > 3) {
    final sd3 = sd(3);
    return 3 + (y - sd3) / (sd3 - sd(2));
  }
  if (z < -3) {
    final sd3n = sd(-3);
    return -3 + (y - sd3n) / (sd(-2) - sd3n);
  }
  return z;
}

/// WHO's `round_up()`: halves always round up.
int roundUp(double x) {
  final f = x.floor();
  return x - f >= 0.5 ? f + 1 : f;
}

/// Rounds a z-score to 2 decimals as WHO does (half away from zero).
/// Returns null for NaN or infinite values.
double? roundZ(double z) {
  if (z.isNaN || z.isInfinite) return null;
  final rounded = (z.abs() * 100 + 0.5).floorToDouble() / 100;
  if (rounded == 0) return 0; // never "-0.00"
  return z < 0 ? -rounded : rounded;
}
