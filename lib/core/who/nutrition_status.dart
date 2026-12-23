import 'who_calculator.dart';

/// How concerning a finding is. Ordered: later values are more serious.
enum Severity { normal, watch, moderate, severe }

/// WHO cut-offs used to classify z-scores and MUAC.
///
/// Sources: WHO Child Growth Standards (2006) interpretation tables, WHO Growth
/// Reference (2007) for 5-19 years, and the WHO/UNICEF MUAC criteria for acute
/// malnutrition in children aged 6-59 months.
abstract final class WhoCutoffs {
  /// MUAC (cm) below this is severe acute malnutrition at 6-59 months.
  static const muacSevereCm = 11.5;

  /// MUAC (cm) below this is moderate acute malnutrition at 6-59 months.
  static const muacModerateCm = 12.5;

  static const muacMinMonths = 6;
  static const muacMaxMonths = 59;
}

/// The result for one indicator: its z-score and WHO category.
class IndicatorResult {
  const IndicatorResult({
    required this.indicator,
    required this.category,
    required this.severity,
    this.z,
    this.valueCm,
    this.implausible = false,
  });

  final GrowthIndicator indicator;

  /// Z-score (for MUAC, the MUAC-for-age z-score when available).
  final double? z;

  /// The measured value for MUAC, in cm.
  final double? valueCm;

  /// WHO category, e.g. "Stunted" or "Normal".
  final String category;
  final Severity severity;

  /// The z-score is biologically implausible: the measurement should be checked.
  final bool implausible;
}

/// The full WHO assessment of one visit.
class NutritionAssessment {
  const NutritionAssessment({
    required this.zScores,
    required this.indicators,
    required this.severity,
    required this.headline,
    this.otherConcerns = const [],
    this.oedema = false,
    this.hasImplausible = false,
  });

  final WhoZScores zScores;

  /// Indicators that could be calculated, most important first.
  final List<IndicatorResult> indicators;

  /// The most serious finding.
  final Severity severity;

  /// One-line summary, e.g. "Moderate acute malnutrition" or "Within normal range".
  final String headline;

  /// Other findings besides [headline].
  final List<String> otherConcerns;
  final bool oedema;

  /// At least one z-score is biologically implausible.
  final bool hasImplausible;

  bool get hasResults => indicators.isNotEmpty;
}

class _Finding {
  const _Finding(this.severity, this.label, this.priority);
  final Severity severity;
  final String label;

  /// Lower comes first when severities tie: acute > BMI > stunting > underweight.
  final int priority;
}

/// Classifies [z] using the WHO cut-offs.
///
/// [muacCm] is the measured MUAC and [oedema] whether bilateral pitting oedema
/// was found; both can make a finding more serious than the z-scores show.
NutritionAssessment classify(WhoZScores z, {double? muacCm, bool oedema = false}) {
  if (z.reference == WhoReference.outOfRange) {
    return NutritionAssessment(
      zScores: z,
      indicators: const [],
      severity: Severity.normal,
      headline: 'Outside the WHO reference range (0–19 years)',
      oedema: oedema,
    );
  }

  final under5 = z.reference == WhoReference.standards2006;
  final ageMonths = z.ageMonths;
  bool bad(GrowthIndicator i) => z.implausible.contains(i);

  IndicatorResult weightForHeight(GrowthIndicator i, double value) {
    if (bad(i)) return _implausible(i, value);
    final (category, severity) = _bmiLike(value, under5: under5);
    return IndicatorResult(indicator: i, z: value, category: category, severity: severity);
  }

  // Wasting: weight-for-height under 5 years, BMI-for-age when that is not
  // available (height outside the table) and from 5 years.
  IndicatorResult? wasting;
  if (under5) {
    if (z.wfh != null) {
      wasting = weightForHeight(GrowthIndicator.wfh, z.wfh!);
    } else if (z.bfa != null) {
      wasting = weightForHeight(GrowthIndicator.bfa, z.bfa!);
    }
  } else if (z.bfa != null) {
    wasting = weightForHeight(GrowthIndicator.bfa, z.bfa!);
  }

  IndicatorResult? stunting;
  if (z.hfa != null) {
    final v = z.hfa!;
    stunting = bad(GrowthIndicator.hfa)
        ? _implausible(GrowthIndicator.hfa, v)
        : switch (v) {
            < -3 => _result(GrowthIndicator.hfa, v, 'Severely stunted', Severity.severe),
            < -2 => _result(GrowthIndicator.hfa, v, 'Stunted', Severity.moderate),
            > 3 => _result(GrowthIndicator.hfa, v, 'Very tall for age', Severity.watch),
            _ => _result(GrowthIndicator.hfa, v, 'Normal', Severity.normal),
          };
  }

  IndicatorResult? underweight;
  if (z.wfa != null) {
    final v = z.wfa!;
    underweight = bad(GrowthIndicator.wfa)
        ? _implausible(GrowthIndicator.wfa, v)
        : switch (v) {
            < -3 => _result(GrowthIndicator.wfa, v, 'Severely underweight', Severity.severe),
            < -2 => _result(GrowthIndicator.wfa, v, 'Underweight', Severity.moderate),
            > 2 => _result(GrowthIndicator.wfa, v, 'Heavy for age', Severity.watch),
            _ => _result(GrowthIndicator.wfa, v, 'Normal', Severity.normal),
          };
  }

  // MUAC cut-offs apply to 6-59 months only.
  IndicatorResult? muac;
  final muacApplies =
      under5 &&
      muacCm != null &&
      ageMonths >= WhoCutoffs.muacMinMonths &&
      ageMonths < WhoCutoffs.muacMaxMonths + 1;
  if (muacApplies) {
    if (bad(GrowthIndicator.muac)) {
      muac = IndicatorResult(
        indicator: GrowthIndicator.muac,
        z: z.muac,
        valueCm: muacCm,
        category: 'Check measurement',
        severity: Severity.watch,
        implausible: true,
      );
    } else {
      final (category, severity) = switch (muacCm) {
        < WhoCutoffs.muacSevereCm => ('Severe acute malnutrition', Severity.severe),
        < WhoCutoffs.muacModerateCm => ('Moderate acute malnutrition', Severity.moderate),
        _ => ('Normal', Severity.normal),
      };
      muac = IndicatorResult(
        indicator: GrowthIndicator.muac,
        z: z.muac,
        valueCm: muacCm,
        category: category,
        severity: severity,
      );
    }
  }

  final indicators = <IndicatorResult>[?wasting, if (under5) ?muac, ?stunting, ?underweight];

  // ---- headline ----------------------------------------------------------
  double? usable(IndicatorResult? r) => (r == null || r.implausible) ? null : r.z;
  final wastingZ = usable(wasting);
  final muacUsable = muac != null && !muac.implausible;

  final findings = <_Finding>[];
  if (under5) {
    final acuteSevere =
        oedema || (wastingZ != null && wastingZ < -3) || (muacUsable && muacCm! < WhoCutoffs.muacSevereCm);
    final acuteModerate =
        !acuteSevere &&
        ((wastingZ != null && wastingZ < -2) || (muacUsable && muacCm! < WhoCutoffs.muacModerateCm));
    if (acuteSevere) {
      findings.add(const _Finding(Severity.severe, 'Severe acute malnutrition', 0));
    } else if (acuteModerate) {
      findings.add(const _Finding(Severity.moderate, 'Moderate acute malnutrition', 0));
    } else if (wasting != null && !wasting.implausible && wasting.severity != Severity.normal) {
      findings.add(_Finding(wasting.severity, wasting.category, 0));
    }
  } else {
    if (oedema) {
      findings.add(const _Finding(Severity.severe, 'Bilateral oedema: needs medical assessment', 0));
    }
    if (wasting != null && !wasting.implausible && wasting.severity != Severity.normal) {
      findings.add(_Finding(wasting.severity, wasting.category, 1));
    }
  }
  for (final (r, priority) in [(stunting, 2), (underweight, 3)]) {
    if (r != null && !r.implausible && r.severity != Severity.normal) {
      findings.add(_Finding(r.severity, r.category, priority));
    }
  }

  final hasImplausible = indicators.any((i) => i.implausible);
  if (findings.isEmpty) {
    final usableCount = indicators.where((i) => !i.implausible).length;
    return NutritionAssessment(
      zScores: z,
      indicators: indicators,
      severity: Severity.normal,
      headline: usableCount > 0
          ? 'Within normal range'
          : (hasImplausible ? 'Check the measurements' : 'Not enough data for a WHO assessment'),
      oedema: oedema,
      hasImplausible: hasImplausible,
    );
  }

  findings.sort((a, b) {
    final bySeverity = b.severity.index.compareTo(a.severity.index);
    return bySeverity != 0 ? bySeverity : a.priority.compareTo(b.priority);
  });
  final top = findings.first;
  return NutritionAssessment(
    zScores: z,
    indicators: indicators,
    severity: top.severity,
    headline: top.label,
    otherConcerns: [for (final f in findings.skip(1)) f.label],
    oedema: oedema,
    hasImplausible: hasImplausible,
  );
}

IndicatorResult _result(GrowthIndicator i, double z, String category, Severity severity) =>
    IndicatorResult(indicator: i, z: z, category: category, severity: severity);

IndicatorResult _implausible(GrowthIndicator i, double z) => IndicatorResult(
  indicator: i,
  z: z,
  category: 'Check measurement',
  severity: Severity.watch,
  implausible: true,
);

/// Weight-for-height (under 5) and BMI-for-age categories.
(String, Severity) _bmiLike(double z, {required bool under5}) {
  if (under5) {
    return switch (z) {
      < -3 => ('Severe wasting', Severity.severe),
      < -2 => ('Moderate wasting', Severity.moderate),
      > 3 => ('Obese', Severity.severe),
      > 2 => ('Overweight', Severity.moderate),
      > 1 => ('Possible risk of overweight', Severity.watch),
      _ => ('Normal', Severity.normal),
    };
  }
  return switch (z) {
    < -3 => ('Severe thinness', Severity.severe),
    < -2 => ('Thinness', Severity.moderate),
    > 2 => ('Obesity', Severity.severe),
    > 1 => ('Overweight', Severity.moderate),
    _ => ('Normal', Severity.normal),
  };
}
