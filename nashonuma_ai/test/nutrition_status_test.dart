import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/who/nutrition_status.dart';
import 'package:nashonuma_ai/core/who/who_calculator.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';

import 'support/who_test_data.dart';

WhoZScores _z({
  WhoReference ref = WhoReference.standards2006,
  double ageMonths = 12,
  double? hfa,
  double? wfa,
  double? wfh,
  double? bfa,
  double? muac,
  Set<GrowthIndicator> implausible = const {},
}) =>
    WhoZScores(
      reference: ref, ageMonths: ageMonths, hfa: hfa, wfa: wfa, wfh: wfh, bfa: bfa, muac: muac,
      implausible: implausible,
    );

IndicatorResult _of(NutritionAssessment a, GrowthIndicator i) => a.indicators.singleWhere((r) => r.indicator == i);

/// A real child assessed with the WHO tables, 365 days old on the visit.
NutritionAssessment _real({
  required Sex sex,
  required int ageDays,
  double? weight,
  double? height,
  HeightMethod? method,
  double? muac,
  bool oedema = false,
}) {
  final dob = DateTime(2020, 1, 1);
  final child = Child(id: 1, code: 'NA-TEST01', sex: sex, dateOfBirth: dob, createdAt: dob, updatedAt: dob);
  final m = Measurement(
    childId: 1,
    measuredOn: dob.add(Duration(days: ageDays)),
    heightCm: height, heightMethod: height == null ? null : method,
    weightKg: weight, muacCm: muac, oedema: oedema,
    createdAt: dob, updatedAt: dob,
  );
  return testWho.assessVisit(child, m);
}

void main() {
  group('under 5 years: acute malnutrition', () {
    test('weight-for-height below -3 is severe acute malnutrition', () {
      final a = classify(_z(wfh: -3.2));
      expect((a.headline, a.severity), ('Severe acute malnutrition', Severity.severe));
      expect(_of(a, GrowthIndicator.wfh).category, 'Severe wasting');
    });

    test('weight-for-height between -3 and -2 is moderate acute malnutrition', () {
      final a = classify(_z(wfh: -2.5));
      expect((a.headline, a.severity), ('Moderate acute malnutrition', Severity.moderate));
      expect(classify(_z(wfh: -2.0)).severity, Severity.normal); // -2 itself is not below -2
    });

    test('MUAC cut-offs: below 11.5 severe, below 12.5 moderate', () {
      expect(classify(_z(wfh: 0), muacCm: 11.4).headline, 'Severe acute malnutrition');
      expect(classify(_z(wfh: 0), muacCm: 11.5).headline, 'Moderate acute malnutrition');
      expect(classify(_z(wfh: 0), muacCm: 12.4).headline, 'Moderate acute malnutrition');
      expect(classify(_z(wfh: 0), muacCm: 12.5).headline, 'Within normal range');
    });

    test('MUAC applies only from 6 to 59 months', () {
      final young = classify(_z(wfh: 0, ageMonths: 5.9), muacCm: 10);
      expect(young.headline, 'Within normal range');
      expect(young.indicators.any((i) => i.indicator == GrowthIndicator.muac), isFalse);
      expect(classify(_z(wfh: 0, ageMonths: 6), muacCm: 10).headline, 'Severe acute malnutrition');
      expect(classify(_z(wfh: 0, ageMonths: 59.9), muacCm: 10).headline, 'Severe acute malnutrition');
    });

    test('oedema is severe acute malnutrition whatever the z-scores', () {
      final a = classify(_z(hfa: 0.2), oedema: true);
      expect((a.headline, a.severity, a.oedema), ('Severe acute malnutrition', Severity.severe, true));
    });

    test('BMI-for-age stands in when weight-for-height is unavailable', () {
      final a = classify(_z(bfa: -3.4));
      expect(a.headline, 'Severe acute malnutrition');
      expect(a.indicators.single.indicator, GrowthIndicator.bfa);
    });

    test('weight-for-height above the cut-offs', () {
      expect(classify(_z(wfh: 1.5)).headline, 'Possible risk of overweight');
      expect(classify(_z(wfh: 1.5)).severity, Severity.watch);
      expect(classify(_z(wfh: 2.5)).headline, 'Overweight');
      expect(classify(_z(wfh: 3.5)).headline, 'Obese');
      expect(classify(_z(wfh: 3.5)).severity, Severity.severe);
    });
  });

  group('stunting and underweight', () {
    test('height-for-age', () {
      expect(_of(classify(_z(hfa: -3.1)), GrowthIndicator.hfa).category, 'Severely stunted');
      expect(_of(classify(_z(hfa: -2.1)), GrowthIndicator.hfa).category, 'Stunted');
      expect(_of(classify(_z(hfa: -1.9)), GrowthIndicator.hfa).category, 'Normal');
      expect(_of(classify(_z(hfa: 3.2)), GrowthIndicator.hfa).severity, Severity.watch);
    });

    test('weight-for-age', () {
      expect(_of(classify(_z(wfa: -3.1)), GrowthIndicator.wfa).category, 'Severely underweight');
      expect(_of(classify(_z(wfa: -2.5)), GrowthIndicator.wfa).category, 'Underweight');
      expect(_of(classify(_z(wfa: 2.5)), GrowthIndicator.wfa).category, 'Heavy for age');
    });

    test('the most serious finding is the headline; others are listed', () {
      final a = classify(_z(hfa: -2.5, wfa: -2.6, wfh: -3.5));
      expect(a.headline, 'Severe acute malnutrition');
      expect(a.otherConcerns, ['Stunted', 'Underweight']);
    });

    test('equal severity: stunting is listed before underweight', () {
      final a = classify(_z(hfa: -2.5, wfa: -2.6, wfh: 0));
      expect(a.headline, 'Stunted');
      expect(a.otherConcerns, ['Underweight']);
    });
  });

  group('5 to 19 years', () {
    WhoZScores z5({double? hfa, double? wfa, double? bfa}) =>
        _z(ref: WhoReference.reference2007, ageMonths: 100, hfa: hfa, wfa: wfa, bfa: bfa);

    test('BMI-for-age categories', () {
      expect(classify(z5(bfa: -3.5)).headline, 'Severe thinness');
      expect(classify(z5(bfa: -2.5)).headline, 'Thinness');
      expect(classify(z5(bfa: 0.9)).headline, 'Within normal range');
      expect(classify(z5(bfa: 1.5)).headline, 'Overweight');
      expect(classify(z5(bfa: 1.5)).severity, Severity.moderate);
      expect(classify(z5(bfa: 2.5)).headline, 'Obesity');
      expect(classify(z5(bfa: 2.5)).severity, Severity.severe);
    });

    test('MUAC cut-offs do not apply', () {
      final a = classify(z5(bfa: 0), muacCm: 10);
      expect(a.headline, 'Within normal range');
      expect(a.indicators.any((i) => i.indicator == GrowthIndicator.muac), isFalse);
    });

    test('oedema is flagged for medical assessment', () {
      final a = classify(z5(bfa: 0.1), oedema: true);
      expect(a.headline, startsWith('Bilateral oedema'));
      expect(a.severity, Severity.severe);
    });
  });

  group('edge cases', () {
    test('implausible z-scores are flagged and left out of the headline', () {
      final a = classify(_z(wfh: -5.6, wfa: -2.5, implausible: {GrowthIndicator.wfh}));
      expect(a.hasImplausible, isTrue);
      expect(_of(a, GrowthIndicator.wfh).implausible, isTrue);
      expect(_of(a, GrowthIndicator.wfh).category, 'Check measurement');
      expect(a.headline, 'Underweight');
    });

    test('only implausible values: ask to check the measurements', () {
      final a = classify(_z(wfa: -7, implausible: {GrowthIndicator.wfa}));
      expect((a.headline, a.severity), ('Check the measurements', Severity.normal));
    });

    test('nothing calculable', () {
      final a = classify(_z());
      expect(a.hasResults, isFalse);
      expect(a.headline, 'Not enough data for a WHO assessment');
    });

    test('outside the reference range', () {
      final a = classify(_z(ref: WhoReference.outOfRange, ageMonths: 240));
      expect(a.hasResults, isFalse);
      expect(a.headline, contains('Outside the WHO reference range'));
    });
  });

  group('real children (z-scores from the WHO tables)', () {
    // Expected categories checked against the Python reference implementation.
    test('boy of 12 months at the median is within normal range', () {
      final a = _real(sex: Sex.male, ageDays: 365, weight: 9.6, height: 75.7, method: HeightMethod.length);
      expect((a.headline, a.severity), ('Within normal range', Severity.normal));
      expect(a.zScores.reference, WhoReference.standards2006);
    });

    test('boy of 12 months, 7.0 kg at 75 cm: severe acute malnutrition and underweight', () {
      final a = _real(sex: Sex.male, ageDays: 365, weight: 7.0, height: 75, method: HeightMethod.length);
      expect(a.headline, 'Severe acute malnutrition');
      expect(a.otherConcerns, ['Underweight']);
      expect(_of(a, GrowthIndicator.wfh).z, -3.81);
    });

    test('boy of 12 months, 7.6 kg at 75 cm: moderate acute malnutrition', () {
      final a = _real(sex: Sex.male, ageDays: 365, weight: 7.6, height: 75, method: HeightMethod.length);
      expect((a.headline, a.severity), ('Moderate acute malnutrition', Severity.moderate));
    });

    test('an implausibly low weight is flagged, other results still show', () {
      final a = _real(sex: Sex.male, ageDays: 365, weight: 6.0, height: 75, method: HeightMethod.length);
      expect(a.hasImplausible, isTrue); // weight-for-height -5.47
      expect(a.headline, 'Severely underweight'); // weight-for-age -4.14
    });

    test('MUAC alone can show acute malnutrition', () {
      NutritionAssessment run(double muac) =>
          _real(sex: Sex.male, ageDays: 365, weight: 9.6, height: 75.7, method: HeightMethod.length, muac: muac);
      expect(run(11.0).headline, 'Severe acute malnutrition');
      expect(run(12.0).headline, 'Moderate acute malnutrition');
      expect(run(13.0).headline, 'Within normal range');
      final muac = _of(run(11.0), GrowthIndicator.muac);
      expect((muac.valueCm, muac.z), (11.0, -3.62));
    });

    test('girl of 18 months, 12.9 kg at 80 cm: overweight', () {
      final a = _real(sex: Sex.female, ageDays: 548, weight: 12.9, height: 80, method: HeightMethod.length);
      expect((a.headline, a.severity), ('Overweight', Severity.moderate));
    });

    test('girl of 3 years, 85 cm: stunted only', () {
      final a = _real(sex: Sex.female, ageDays: 1095, weight: 11.5, height: 85, method: HeightMethod.height);
      expect(a.headline, 'Stunted');
      expect(a.otherConcerns, isEmpty);
    });

    test('girl of 7 years: normal, severe thinness and obesity', () {
      const days = 2557; // 84 months
      NutritionAssessment run(double w) => _real(sex: Sex.female, ageDays: days, weight: w, height: 122);
      expect(_real(sex: Sex.female, ageDays: days, weight: 24, height: 120).headline, 'Within normal range');
      final thin = run(15);
      expect(thin.headline, 'Severe thinness');
      expect(thin.otherConcerns, ['Underweight']);
      expect(thin.zScores.reference, WhoReference.reference2007);
      expect(run(40).headline, 'Obesity');
    });

    test('boy of 14 years, 130 cm: severely stunted', () {
      final a = _real(sex: Sex.male, ageDays: 5113, weight: 40, height: 130);
      expect(a.headline, 'Severely stunted');
      expect(a.otherConcerns, ['Overweight']);
    });
  });
}
