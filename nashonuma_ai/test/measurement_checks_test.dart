import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/data/measurement_repository.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/models/measurement_checks.dart';

final _now = DateTime(2026, 12, 11);

Child _child(DateTime dob) =>
    Child(id: 1, code: 'NA-TEST01', sex: Sex.male, dateOfBirth: dob, createdAt: _now, updatedAt: _now);

Measurement _m(DateTime on, {double? h, HeightMethod? method, double? w, double? muac, int? id}) => Measurement(
      id: id,
      childId: 1,
      measuredOn: on,
      heightCm: h,
      heightMethod: h == null ? null : (method ?? HeightMethod.height),
      weightKg: w,
      muacCm: muac,
      createdAt: _now,
      updatedAt: _now,
    );

void main() {
  group('input parsing and field limits', () {
    test('accepts a dot or comma as decimal separator', () {
      expect(parseMeasure('92.4'), 92.4);
      expect(parseMeasure(' 92,4 '), 92.4);
      expect(parseMeasure(''), isNull);
      expect(parseMeasure('9.2.4'), isNull);
    });

    test('field validation: blank ok, invalid and out-of-range rejected', () {
      String? check(String v) => validateMeasureField(v, min: 35, max: 220, unit: 'cm');
      expect(check(''), isNull);
      expect(check('92.4'), isNull);
      expect(check('abc'), 'Enter a number');
      expect(check('30'), 'Must be between 35 and 220 cm');
      expect(check('250'), isNotNull);
    });

    test('measurement date must be between birth, today and 19 years', () {
      final child = _child(DateTime(2020, 5, 1));
      expect(validateMeasuredOn(DateTime(2024, 1, 1), child, _now), isNull);
      expect(validateMeasuredOn(null, child, _now), 'Enter the measurement date');
      expect(validateMeasuredOn(DateTime(2026, 12, 12), child, _now), 'Date cannot be in the future');
      expect(validateMeasuredOn(DateTime(2020, 4, 30), child, _now), contains('before'));
      final old = _child(DateTime(2007, 1, 1));
      expect(validateMeasuredOn(DateTime(2026, 6, 1), old, _now), contains('over 19'));
    });
  });

  group('derived values', () {
    test('WHO method switches at 24 months', () {
      expect(HeightMethod.recommendedFor(23), HeightMethod.length);
      expect(HeightMethod.recommendedFor(24), HeightMethod.height);
    });

    test('BMI needs both height and weight', () {
      expect(_m(_now, h: 100, w: 16).bmi, closeTo(16.0, 1e-9));
      expect(_m(_now, w: 16).bmi, isNull);
    });

    test('formatMeasure trims trailing zeros', () {
      expect(formatMeasure(92.40), '92.4');
      expect(formatMeasure(14.0), '14');
      expect(formatMeasure(13.25, decimals: 2), '13.25');
      expect(formatMeasure(13.20, decimals: 2), '13.2');
    });

    test('previousMeasurement takes the latest earlier visit, skipping the edited one', () {
      final a = _m(DateTime(2026, 1, 1), w: 10, id: 1);
      final b = _m(DateTime(2026, 6, 1), w: 11, id: 2);
      final c = _m(DateTime(2026, 9, 1), w: 12, id: 3);
      expect(previousMeasurement([a, b, c], DateTime(2026, 9, 1))!.id, 2);
      expect(previousMeasurement([a, b, c], DateTime(2026, 12, 1))!.id, 3);
      expect(previousMeasurement([a, b, c], DateTime(2026, 12, 1), excludeId: 3)!.id, 2);
      expect(previousMeasurement([a], DateTime(2026, 1, 1)), isNull);
    });
  });

  group('warnings', () {
    final toddler = _child(DateTime(2025, 6, 1)); // 18 months on 1 Dec 2026
    final schoolChild = _child(DateTime(2018, 1, 1));

    test('normal values give no warnings', () {
      final prev = _m(DateTime(2026, 6, 1), h: 76, method: HeightMethod.length, w: 9.5);
      final now = _m(DateTime(2026, 12, 1), h: 80, method: HeightMethod.length, w: 10.4, muac: 14);
      expect(measurementWarnings(now, toddler, prev), isEmpty);
    });

    test('method that differs from the WHO recommendation', () {
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), h: 80, method: HeightMethod.height), toddler, null),
          [contains('length lying down')]);
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), h: 120, method: HeightMethod.length), schoolChild, null),
          [contains('standing height')]);
    });

    test('MUAC outside 6-59 months', () {
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), muac: 18), schoolChild, null),
          [contains('6–59 months')]);
    });

    test('height lower than the previous visit by more than 1.5 cm', () {
      final prev = _m(DateTime(2026, 6, 1), h: 82, method: HeightMethod.length);
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), h: 81, method: HeightMethod.length), toddler, prev), isEmpty);
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), h: 80, method: HeightMethod.length), toddler, prev),
          [contains('2 cm less')]);
    });

    test('weight change of more than 20%', () {
      final prev = _m(DateTime(2026, 6, 1), w: 10);
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), w: 11.9), toddler, prev), isEmpty);
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), w: 12.5), toddler, prev), [contains('20%')]);
      expect(measurementWarnings(_m(DateTime(2026, 12, 1), w: 7.5), toddler, prev), [contains('20%')]);
    });
  });
}
