import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/who/growth_curves.dart';
import 'package:nashonuma_ai/core/who/lms.dart';
import 'package:nashonuma_ai/core/who/who_calculator.dart';
import 'package:nashonuma_ai/models/child.dart';

import 'support/who_test_data.dart';

void main() {
  group('valueAtZ', () {
    test('z = 0 is the median', () {
      expect(valueAtZ(const Lms(1, 50, 0.04), 0), closeTo(50, 1e-9));
      expect(valueAtZ(const Lms(-0.3, 14, 0.1), 0), closeTo(14, 1e-9));
    });

    test('is the inverse of the z-score formula', () {
      for (final lms in [const Lms(1, 80, 0.035), const Lms(-0.35, 14.5, 0.08), const Lms(0.2, 12, 0.12)]) {
        for (final z in [-3.0, -2.0, -0.5, 0.0, 1.0, 2.0, 3.0]) {
          expect(zScoreLms(valueAtZ(lms, z), lms), closeTo(z, 1e-9));
        }
      }
    });

    test('L = 0 uses the log-normal form', () {
      const lms = Lms(0, 10, 0.1);
      expect(zScoreLms(valueAtZ(lms, 2), lms.copyWithL(1e-9)), closeTo(2, 1e-4));
    });
  });

  group('lmsForAge', () {
    test('uses the 2006 standards below 60 months and the 2007 reference from 60', () {
      // Boys: length at birth ~49.9 cm; height at 5 years ~109.7 cm (the 2007 table starts here).
      expect(testWho.lmsForAge(GrowthIndicator.hfa, Sex.male, 0)!.m, closeTo(49.88, 0.01));
      expect(testWho.lmsForAge(GrowthIndicator.hfa, Sex.male, 60)!.m, closeTo(109.7265, 1e-4));
    });

    test('weight-for-age has no reference after 10 years', () {
      expect(testWho.lmsForAge(GrowthIndicator.wfa, Sex.female, 120), isNotNull);
      expect(testWho.lmsForAge(GrowthIndicator.wfa, Sex.female, 130), isNull);
    });

    test('indicators without an age table return null', () {
      expect(testWho.lmsForAge(GrowthIndicator.muac, Sex.male, 30), isNull);
    });
  });

  group('referenceCurves', () {
    test('curves are ordered by z at every age', () {
      for (final ind in chartIndicators) {
        final curves = testWho.referenceCurves(ind, Sex.female, fromMonths: 0, toMonths: 120);
        expect(curves.map((c) => c.z), [-3, -2, 0, 2, 3]);
        final n = curves.first.points.length;
        for (var i = 0; i < n; i++) {
          for (var k = 1; k < curves.length; k++) {
            expect(curves[k].points[i].value, greaterThan(curves[k - 1].points[i].value), reason: '$ind at point $i');
          }
        }
      }
    });

    test('covers the requested window, one point a month plus the end', () {
      final c = testWho.referenceCurves(GrowthIndicator.hfa, Sex.male, fromMonths: 12, toMonths: 36).first;
      expect(c.points.first.ageYears, 1);
      expect(c.points.last.ageYears, 3);
      expect(c.points.length, 25);
    });

    test('stops where the tables stop', () {
      final c = testWho.referenceCurves(GrowthIndicator.wfa, Sex.male, fromMonths: 100, toMonths: 160).first;
      expect(c.points.last.ageYears, lessThanOrEqualTo(10.1));
    });

    test('height, weight and BMI curves land on their z-scores when put through the calculator', () {
      // Cross-checks the curves against the z-score code: put a value read off
      // a curve back in and the calculator must return that curve's z-score.
      for (final sex in Sex.values) {
        for (final ageMonths in [3.0, 12.0, 30.0, 59.0, 60.0, 84.0, 108.0, 150.0, 200.0]) {
          final days = ageMonths * WhoCalculator.daysPerMonth;
          final ageD = days.roundToDouble();
          for (final z in [-3.0, -2.0, 0.0, 2.0, 3.0]) {
            // Heights under 5 years are standing/lying neutral here: no method given.
            final lmsAge = ageMonths < 60 ? ageD / WhoCalculator.daysPerMonth : ageMonths;
            final lmsH = testWho.lmsForAge(GrowthIndicator.hfa, sex, lmsAge)!;
            final h = valueAtZ(lmsH, z);
            final got = testWho.assess(sex: sex, ageDays: ageMonths < 60 ? ageD : days, lengthHeightCm: h);
            expect(got.hfa, closeTo(z, 0.02), reason: '${sex.name} hfa $z at $ageMonths m');

            if (ageMonths <= 108) {
              final w = valueAtZ(testWho.lmsForAge(GrowthIndicator.wfa, sex, lmsAge)!, z);
              final gotW = testWho.assess(sex: sex, ageDays: ageMonths < 60 ? ageD : days, weightKg: w);
              expect(gotW.wfa, closeTo(z, 0.02), reason: '${sex.name} wfa $z at $ageMonths m');
            }
            final bmi = valueAtZ(testWho.lmsForAge(GrowthIndicator.bfa, sex, lmsAge)!, z);
            final gotB = testWho.assess(
              sex: sex,
              ageDays: ageMonths < 60 ? ageD : days,
              lengthHeightCm: 100,
              weightKg: bmi * 1.0 * 1.0, // height 100 cm = 1 m, so weight = BMI
            );
            expect(gotB.bfa, closeTo(z, 0.02), reason: '${sex.name} bfa $z at $ageMonths m');
          }
        }
      }
    });
  });
}

extension on Lms {
  Lms copyWithL(double l) => Lms(l, m, s);
}
