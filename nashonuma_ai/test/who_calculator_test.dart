import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/who/lms.dart';
import 'package:nashonuma_ai/core/who/who_calculator.dart';
import 'package:nashonuma_ai/core/who/who_tables.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';

import 'support/who_test_data.dart';

Sex _sex(int code) => code == 1 ? Sex.male : Sex.female;

HeightMethod? _method(String? m) => switch (m) {
      'l' => HeightMethod.length,
      'h' => HeightMethod.height,
      _ => null,
    };

void _expectZ(double? actual, num? expected, String what, [double tol = 0.011]) {
  if (expected == null) {
    expect(actual, isNull, reason: '$what should be missing');
  } else {
    expect(actual, isNotNull, reason: '$what should be calculated');
    expect((actual! - expected).abs(), lessThanOrEqualTo(tol), reason: '$what: $actual vs $expected');
  }
}

void main() {
  group('LMS formulas', () {
    const lms = Lms(-0.3521, 7.4327, 0.08217); // a weight-for-height row

    test('median gives z = 0 and SD points give +/- k', () {
      expect(zScoreLms(lms.m, lms), closeTo(0, 1e-12));
      for (final k in [-2.0, -1.0, 1.0, 2.0]) {
        final y = lms.m * math.pow(1 + lms.l * lms.s * k, 1 / lms.l);
        expect(zScoreLms(y, lms), closeTo(k, 1e-9));
        expect(zScoreLmsAdjusted(y, lms), closeTo(k, 1e-9));
      }
    });

    test('adjusted z-score extends linearly beyond 3 SD', () {
      double sd(double k) => lms.m * math.pow(1 + lms.l * lms.s * k, 1 / lms.l);
      // 1 "SD unit" beyond +3 is the distance between +3 and +2 SD.
      expect(zScoreLmsAdjusted(sd(3) + (sd(3) - sd(2)), lms), closeTo(4, 1e-9));
      expect(zScoreLmsAdjusted(sd(-3) - (sd(-2) - sd(-3)), lms), closeTo(-4, 1e-9));
      // Plain LMS would differ there.
      expect(zScoreLms(sd(3) + (sd(3) - sd(2)), lms), isNot(closeTo(4, 0.05)));
    });

    test('roundUp rounds halves up; roundZ rounds to 2 dp away from zero', () {
      expect(roundUp(10.4), 10);
      expect(roundUp(10.5), 11);
      expect(roundUp(0), 0);
      expect(roundZ(1.006), 1.01);
      expect(roundZ(1.004), 1);
      expect(roundZ(-1.006), -1.01);
      expect(roundZ(-0.004), 0);
      expect(roundZ(-0.004)!.isNegative, isFalse);
      expect(roundZ(double.nan), isNull);
      expect(roundZ(double.infinity), isNull);
    });
  });

  group('tables', () {
    test('every table is loaded with both sexes', () {
      final t = testWho.tables;
      expect(t.at(WhoTable.lenanthro, 1, 0)!.m, closeTo(49.8842, 1e-9));
      expect(t.at(WhoTable.lenanthro, 2, 1826), isNotNull);
      expect(t.at(WhoTable.wflanthro, 1, 450), isNotNull); // 45.0 cm
      expect(t.at(WhoTable.wfhanthro, 2, 1200), isNotNull); // 120.0 cm
      expect(t.at(WhoTable.hfawho2007, 1, 60)!.m, closeTo(109.7265, 1e-9));
      expect(t.at(WhoTable.bfawho2007, 2, 228), isNotNull);
      expect(t.at(WhoTable.acanthro, 1, 91)!.m, closeTo(13.4779, 1e-9));
      expect(t.at(WhoTable.lenanthro, 1, 99999), isNull);
    });

    test('missing or malformed tables are rejected', () {
      expect(() => WhoTables.fromTexts({}), throwsArgumentError);
      expect(
        () => WhoTables.fromTexts({for (final t in WhoTable.values) t: 'sex\tage\tx\n1\t0\t1'}),
        throwsFormatException,
      );
    });
  });

  test('matches the Python implementation on every golden case', () {
    final cases = jsonDecode(File('test/fixtures/who_golden.json').readAsStringSync()) as List;
    expect(cases.length, greaterThan(1000));
    var checked = 0;
    for (final raw in cases) {
      final c = raw as Map<String, dynamic>;
      final i = c['input'] as Map<String, dynamic>;
      final e = c['expected'] as Map<String, dynamic>;
      final what = 'case ${jsonEncode(i)}';

      final r = testWho.assess(
        sex: _sex(i['sex'] as int),
        ageDays: (i['age_days'] as num).toDouble(),
        weightKg: (i['weight_kg'] as num?)?.toDouble(),
        lengthHeightCm: (i['lenhei_cm'] as num?)?.toDouble(),
        method: _method(i['measured'] as String?),
        muacCm: (i['muac_cm'] as num?)?.toDouble(),
        oedema: i['oedema'] as bool,
      );

      final expectedReference = switch (e['reference'] as String) {
        'WHO 2006 (0-5y)' => WhoReference.standards2006,
        'WHO 2007 (5-19y)' => WhoReference.reference2007,
        _ => WhoReference.outOfRange,
      };
      expect(r.reference, expectedReference, reason: what);
      expect(r.ageMonths, closeTo((e['age_months'] as num).toDouble(), 1e-9), reason: what);
      _expectZ(r.lengthHeightCm, e['length_height_cm'] as num?, '$what length/height', 1e-9);
      _expectZ(r.bmi, e['bmi'] as num?, '$what bmi', 1e-9);
      _expectZ(r.hfa, e['hfa'] as num?, '$what hfa');
      _expectZ(r.wfa, e['wfa'] as num?, '$what wfa');
      _expectZ(r.wfh, e['wfh'] as num?, '$what wfh');
      _expectZ(r.bfa, e['bfa'] as num?, '$what bfa');
      _expectZ(r.muac, e['muac'] as num?, '$what muac');

      final flags = {
        for (final f in (e['flags'] as Map<String, dynamic>).entries)
          if (f.value == true) f.key,
      };
      expect({for (final f in r.implausible) f.name}, flags, reason: '$what flags');
      checked++;
    }
    expect(checked, cases.length);
  });

  test('matches WHO official output for 932 children aged 5-19 (anthroplus survey)', () {
    final lines = File('test/fixtures/who2007_survey_expected.csv').readAsLinesSync();
    final header = lines.first.split(',').map((h) => h.replaceAll('"', '')).toList();
    int col(String n) => header.indexOf(n);
    final (iSex, iAge, iW, iH, iOed) = (col('sex'), col('agemons'), col('weight'), col('height'), col('oedema'));
    final (iHfa, iWfa, iBfa) = (col('zhfa'), col('zwfa'), col('zbfa'));

    double? num_(List<String> c, int i) {
      final v = c[i].replaceAll('"', '').trim();
      return v.isEmpty || v == 'NA' ? null : double.parse(v);
    }

    var rows = 0, withHfa = 0, withWfa = 0, withBfa = 0;
    for (final line in lines.skip(1).where((l) => l.trim().isNotEmpty)) {
      final c = line.split(',');
      final sex = num_(c, iSex), age = num_(c, iAge);
      if (sex == null || age == null) continue;
      final r = testWho.from5(
        _sex(sex.toInt()),
        age,
        num_(c, iW),
        num_(c, iH),
        c[iOed].replaceAll('"', '').toLowerCase() == 'y',
      );
      final what = 'row ${c[1]}';
      _expectZ(r.hfa, num_(c, iHfa), '$what hfa');
      _expectZ(r.wfa, num_(c, iWfa), '$what wfa');
      _expectZ(r.bfa, num_(c, iBfa), '$what bfa');
      rows++;
      if (r.hfa != null) withHfa++;
      if (r.wfa != null) withWfa++;
      if (r.bfa != null) withBfa++;
    }
    expect(rows, greaterThan(900));
    // Weight-for-age exists only up to 10 years, so fewer rows have it.
    expect([withHfa > 800, withWfa > 200, withBfa > 800], everyElement(isTrue), reason: '$withHfa/$withWfa/$withBfa');
  });

  group('0-5 years: WHO standard curves', () {
    for (final sex in [1, 2]) {
      for (final k in [-3, -2, 0, 2, 3]) {
        test('sex $sex: a measurement exactly at $k SD returns z = $k', () {
          for (var day = 0; day < 1826; day += 97) {
            double at(WhoTable t) {
              final lms = testWho.tables.at(t, sex, day)!;
              return lms.m * math.pow(1 + lms.l * lms.s * k, 1 / lms.l);
            }

            final weight = testWho.assess(sex: _sex(sex), ageDays: day.toDouble(), weightKg: at(WhoTable.weianthro));
            _expectZ(weight.wfa, k, 'wfa day $day');
            final method = day < 731 ? HeightMethod.length : HeightMethod.height;
            final height = testWho.assess(
                sex: _sex(sex), ageDays: day.toDouble(), lengthHeightCm: at(WhoTable.lenanthro), method: method);
            _expectZ(height.hfa, k, 'hfa day $day');
          }
        });
      }
    }
  });

  group('0-5 years: WHO rules', () {
    test('length/height adjustment', () {
      WhoZScores run(int day, double cm, HeightMethod m) =>
          testWho.assess(sex: Sex.male, ageDays: day.toDouble(), lengthHeightCm: cm, method: m);
      expect(run(400, 75, HeightMethod.height).lengthHeightCm, closeTo(75.7, 1e-9));
      expect(run(800, 85, HeightMethod.length).lengthHeightCm, closeTo(84.3, 1e-9));
      expect(run(400, 75, HeightMethod.length).lengthHeightCm, 75);
      expect(run(800, 85, HeightMethod.height).lengthHeightCm, 85);
      // Standing height before 9 months is not adjusted.
      expect(run(200, 65, HeightMethod.height).lengthHeightCm, 65);
    });

    test('weight-for-length interpolates between 0.1 cm rows', () {
      final t = testWho.tables;
      final lo = t.at(WhoTable.wflanthro, 2, 700)!, hi = t.at(WhoTable.wflanthro, 2, 701)!;
      final mid = lo.lerp(hi, 0.5);
      final expected = roundZ(zScoreLmsAdjusted(8.0, mid));
      final r = testWho.assess(
          sex: Sex.female, ageDays: 300, weightKg: 8.0, lengthHeightCm: 70.05, method: HeightMethod.length);
      expect(r.wfh, expected);
    });

    test('weight-for-height is only given inside the WHO table range', () {
      WhoZScores run(double cm, int day, HeightMethod m) => testWho.assess(
          sex: Sex.male, ageDays: day.toDouble(), weightKg: 8, lengthHeightCm: cm, method: m);
      expect(run(44.0, 20, HeightMethod.length).wfh, isNull); // below 45 cm
      expect(run(70.0, 300, HeightMethod.length).wfh, isNotNull);
      expect(run(64.0, 1000, HeightMethod.height).wfh, isNull); // standing below 65 cm
    });

    test('oedema removes the weight-based z-scores', () {
      final r = testWho.assess(
        sex: Sex.female, ageDays: 400, weightKg: 8, lengthHeightCm: 75, method: HeightMethod.length, oedema: true,
      );
      expect((r.wfa, r.wfh, r.bfa, r.bmi != null), (null, null, null, true));
      expect(r.hfa, isNotNull);
    });

    test('MUAC-for-age exists only from 3 to 59 months', () {
      double? muac(int day) => testWho.assess(sex: Sex.male, ageDays: day.toDouble(), muacCm: 14).muac;
      expect(muac(60), isNull);
      expect(muac(91), isNotNull);
      expect(muac(1826), isNotNull); // last day under 60 months
      expect(muac(1827), isNull); // 5-19 reference has no MUAC
    });
  });

  group('references and age boundaries', () {
    test('standards below 60 months, reference from 60 months, nothing from 19 years', () {
      const m = WhoCalculator.daysPerMonth;
      WhoReference ref(double days) =>
          testWho.assess(sex: Sex.male, ageDays: days, weightKg: 18, lengthHeightCm: 108).reference;
      expect(ref(60 * m - 1), WhoReference.standards2006);
      expect(ref(60 * m), WhoReference.reference2007);
      expect(ref(228.9 * m), WhoReference.reference2007);
      expect(ref(229 * m), WhoReference.outOfRange);
    });

    test('weight-for-age stops at 10 years', () {
      final r = testWho.from5(Sex.male, 125, 30, 140, false);
      expect(r.wfa, isNull);
      expect(r.hfa, isNotNull);
      expect(testWho.from5(Sex.male, 100, 25, 125, false).wfa, isNotNull);
    });

    test('implausible values are flagged', () {
      final r = testWho.assess(sex: Sex.male, ageDays: 700, weightKg: 40, lengthHeightCm: 80, method: HeightMethod.length);
      expect(r.implausible, contains(GrowthIndicator.wfa));
    });
  });

  test('assessVisit uses the child sex, birth date and the visit', () {
    final dob = DateTime(2025, 12, 11);
    final child = Child(
      id: 1, code: 'NA-TEST01', sex: Sex.female, dateOfBirth: dob,
      createdAt: dob, updatedAt: dob,
    );
    final m = Measurement(
      childId: 1,
      measuredOn: DateTime(2026, 12, 11), // exactly 365 days
      heightCm: 74, heightMethod: HeightMethod.length, weightKg: 9, muacCm: 14,
      createdAt: dob, updatedAt: dob,
    );
    final result = testWho.assessVisit(child, m);
    final direct = testWho.assess(
      sex: Sex.female, ageDays: 365, weightKg: 9, lengthHeightCm: 74, method: HeightMethod.length, muacCm: 14,
    );
    expect(result.zScores.hfa, direct.hfa);
    expect(result.zScores.wfh, direct.wfh);
    expect(result.zScores.reference, WhoReference.standards2006);
    expect(result.hasResults, isTrue);
  });
}
