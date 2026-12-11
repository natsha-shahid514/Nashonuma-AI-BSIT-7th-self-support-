import '../../models/child.dart';
import '../../models/measurement.dart';
import '../../utils/age.dart';
import 'lms.dart';
import 'nutrition_status.dart';
import 'who_tables.dart';

/// Which WHO growth reference applies to a child.
enum WhoReference {
  /// WHO Child Growth Standards 2006: birth to under 5 years.
  standards2006('WHO Child Growth Standards (2006)'),

  /// WHO Growth Reference 2007: 5 to under 19 years.
  reference2007('WHO Growth Reference (2007)'),

  /// Older than the references cover.
  outOfRange('Outside WHO reference range');

  const WhoReference(this.label);
  final String label;
}

/// The growth indicators the app reports.
enum GrowthIndicator {
  /// Length/height-for-age: stunting.
  hfa('Height-for-age', 'Stunting'),

  /// Weight-for-age: underweight.
  wfa('Weight-for-age', 'Underweight'),

  /// Weight-for-length/height (under 5 years): wasting.
  wfh('Weight-for-height', 'Wasting'),

  /// BMI-for-age: thinness and overweight.
  bfa('BMI-for-age', 'Thinness / overweight'),

  /// Mid-upper arm circumference.
  muac('MUAC', 'Acute malnutrition');

  const GrowthIndicator(this.label, this.detects);
  final String label;
  final String detects;
}

/// Z-scores for one set of measurements. A value is null when it cannot be
/// calculated (missing input, or outside the WHO table range).
class WhoZScores {
  const WhoZScores({
    required this.reference,
    required this.ageMonths,
    this.lengthHeightCm,
    this.bmi,
    this.hfa,
    this.wfa,
    this.wfh,
    this.bfa,
    this.muac,
    this.implausible = const {},
  });

  final WhoReference reference;
  final double ageMonths;

  /// Length/height after WHO's lying/standing adjustment (under 5 years only).
  final double? lengthHeightCm;
  final double? bmi;
  final double? hfa;
  final double? wfa;
  final double? wfh;
  final double? bfa;

  /// MUAC-for-age z-score (3-59 months only).
  final double? muac;

  /// Indicators whose z-score is biologically implausible: re-measure.
  final Set<GrowthIndicator> implausible;

  double? zFor(GrowthIndicator i) => switch (i) {
    GrowthIndicator.hfa => hfa,
    GrowthIndicator.wfa => wfa,
    GrowthIndicator.wfh => wfh,
    GrowthIndicator.bfa => bfa,
    GrowthIndicator.muac => muac,
  };
}

/// WHO growth z-scores, a port of the WHO's R packages `anthro` (0-5 years)
/// and `anthroplus` (5-19 years). `ml/nashonuma_ml/who.py` is the Python
/// version of the same code; tests check both give identical results.
class WhoCalculator {
  const WhoCalculator(this.tables);

  final WhoTables tables;

  /// ANTHRO_DAYS_OF_MONTH in the WHO anthro package.
  static const daysPerMonth = 30.4375;

  static WhoSex _sexCode(Sex sex) => sex == Sex.male ? 1 : 2;

  /// Picks the reference by age: standards below 60 months, reference from 60.
  WhoZScores assess({
    required Sex sex,
    required double ageDays,
    double? weightKg,
    double? lengthHeightCm,
    HeightMethod? method,
    double? muacCm,
    bool oedema = false,
  }) {
    final ageMonths = ageDays / daysPerMonth;
    if (ageMonths < 60) {
      return under5(sex, ageDays, weightKg, lengthHeightCm, method, muacCm, oedema);
    }
    return from5(sex, ageMonths, weightKg, lengthHeightCm, oedema);
  }

  /// Z-scores and WHO classification for one recorded visit of [child].
  NutritionAssessment assessVisit(Child child, Measurement m) {
    final days = daysBetween(child.dateOfBirth, m.measuredOn);
    final z = assess(
      sex: child.sex,
      ageDays: days.toDouble(),
      weightKg: m.weightKg,
      lengthHeightCm: m.heightCm,
      method: m.heightMethod,
      muacCm: m.muacCm,
      oedema: m.oedema,
    );
    return classify(z, muacCm: m.muacCm, oedema: m.oedema);
  }

  // ---- 0 to under 5 years: WHO Child Growth Standards -------------------

  WhoZScores under5(
    Sex sex,
    double ageDays,
    double? weightKg,
    double? lengthHeightCm,
    HeightMethod? method,
    double? muacCm,
    bool oedema,
  ) {
    final s = _sexCode(sex);
    final ageMonths = ageDays / daysPerMonth;
    final ageD = roundUp(ageDays);
    if (ageMonths >= 60) {
      return WhoZScores(reference: WhoReference.outOfRange, ageMonths: ageMonths);
    }

    // WHO treats standing height under 9 months as implausible: no adjustment.
    var measured = method;
    if (measured == HeightMethod.height && ageMonths < 9) measured = null;
    var lh = lengthHeightCm;
    if (lh != null && measured != null) {
      if (ageD < 731 && measured == HeightMethod.height) {
        lh += 0.7; // standing is ~0.7 cm shorter than lying down
      } else if (ageD >= 731 && measured == HeightMethod.length) {
        lh -= 0.7;
      }
    }

    double? hfa, wfa, wfh, bfa, muacZ, bmi;
    final hasLh = lh != null && lh > 0;
    final hasWeight = weightKg != null && weightKg > 0;

    if (hasLh) {
      final lms = tables.at(WhoTable.lenanthro, s, ageD);
      if (lms != null) hfa = roundZ(zScoreLms(lh, lms));
    }
    if (hasWeight && !oedema) {
      final lms = tables.at(WhoTable.weianthro, s, ageD);
      if (lms != null) wfa = roundZ(zScoreLmsAdjusted(weightKg, lms));
    }
    if (hasLh && hasWeight) {
      bmi = weightKg / ((lh / 100) * (lh / 100));
      if (!oedema) {
        final lms = tables.at(WhoTable.bmianthro, s, ageD);
        if (lms != null) bfa = roundZ(zScoreLmsAdjusted(bmi, lms));
        final useLength = ageD < 731;
        final inRange = useLength ? (lh >= 45 && lh <= 110) : (lh >= 65 && lh <= 120);
        if (inRange) {
          final wfhLms = _weightForLengthHeight(s, lh, useLength);
          if (wfhLms != null) wfh = roundZ(zScoreLmsAdjusted(weightKg, wfhLms));
        }
      }
    }
    if (muacCm != null && muacCm > 0 && ageD >= 91 && ageD <= 1856) {
      final lms = tables.at(WhoTable.acanthro, s, ageD);
      if (lms != null) muacZ = roundZ(zScoreLmsAdjusted(muacCm, lms));
    }

    return WhoZScores(
      reference: WhoReference.standards2006,
      ageMonths: ageMonths,
      lengthHeightCm: lh,
      bmi: bmi,
      hfa: hfa,
      wfa: wfa,
      wfh: wfh,
      bfa: bfa,
      muac: muacZ,
      implausible: {
        if (hfa != null && hfa.abs() > 6) GrowthIndicator.hfa,
        if (wfa != null && (wfa < -6 || wfa > 5)) GrowthIndicator.wfa,
        if (wfh != null && wfh.abs() > 5) GrowthIndicator.wfh,
        if (bfa != null && bfa.abs() > 5) GrowthIndicator.bfa,
        if (muacZ != null && muacZ.abs() > 5) GrowthIndicator.muac,
      },
    );
  }

  /// Weight-for-length/height LMS, linearly interpolated at 0.1 cm as WHO does.
  Lms? _weightForLengthHeight(WhoSex sex, double lengthHeight, bool useLengthTable) {
    final table = useLengthTable ? WhoTable.wflanthro : WhoTable.wfhanthro;
    final low = (lengthHeight * 10).truncate() / 10;
    final upp = ((lengthHeight * 10) + 1).truncate() / 10;
    final diff = (lengthHeight - low) / 0.1;
    final lo = tables.at(table, sex, (low * 10).round());
    if (lo == null) return null;
    if (diff > 0) {
      final hi = tables.at(table, sex, (upp * 10).round());
      if (hi == null) return null;
      return lo.lerp(hi, diff);
    }
    return lo;
  }

  // ---- 5 to under 19 years: WHO Growth Reference 2007 -------------------

  WhoZScores from5(Sex sex, double ageMonths, double? weightKg, double? heightCm, bool oedema) {
    final s = _sexCode(sex);
    if (!(ageMonths >= 60 && ageMonths < 229)) {
      return WhoZScores(reference: WhoReference.outOfRange, ageMonths: ageMonths, lengthHeightCm: heightCm);
    }
    double? hfa, wfa, bfa, bmi;
    final hasHeight = heightCm != null && heightCm > 0;
    final hasWeight = weightKg != null && weightKg > 0;

    if (hasHeight) {
      final lms = _lmsByMonth(WhoTable.hfawho2007, s, ageMonths);
      if (lms != null) hfa = roundZ(zScoreLms(heightCm, lms));
    }
    // WHO defines weight-for-age only up to 10 years.
    if (hasWeight && !oedema && ageMonths < 121) {
      final lms = _lmsByMonth(WhoTable.wfawho2007, s, ageMonths);
      if (lms != null) wfa = roundZ(zScoreLmsAdjusted(weightKg, lms));
    }
    if (hasHeight && hasWeight) {
      bmi = weightKg / ((heightCm / 100) * (heightCm / 100));
      if (!oedema) {
        final lms = _lmsByMonth(WhoTable.bfawho2007, s, ageMonths);
        if (lms != null) bfa = roundZ(zScoreLmsAdjusted(bmi, lms));
      }
    }
    return WhoZScores(
      reference: WhoReference.reference2007,
      ageMonths: ageMonths,
      lengthHeightCm: heightCm,
      bmi: bmi,
      hfa: hfa,
      wfa: wfa,
      bfa: bfa,
      implausible: {
        if (hfa != null && hfa.abs() > 6) GrowthIndicator.hfa,
        if (wfa != null && (wfa < -6 || wfa > 5)) GrowthIndicator.wfa,
        if (bfa != null && bfa.abs() > 5) GrowthIndicator.bfa,
      },
    );
  }

  /// LMS at a fractional age in months, linearly interpolated (anthroplus).
  Lms? _lmsByMonth(WhoTable table, WhoSex sex, double ageMonths) {
    final low = ageMonths.truncate();
    final diff = ageMonths - low;
    final lo = tables.at(table, sex, low);
    if (lo == null) return null;
    if (diff > 0) {
      final hi = tables.at(table, sex, (ageMonths + 1).truncate());
      if (hi == null) return null;
      return lo.lerp(hi, diff);
    }
    return lo;
  }
}
