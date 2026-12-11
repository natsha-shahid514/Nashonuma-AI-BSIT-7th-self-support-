import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/who/growth_chart_data.dart';
import 'package:nashonuma_ai/core/who/who_calculator.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';

import 'support/who_test_data.dart';

final _now = DateTime(2026, 6, 15);

Child _child(DateTime dob, {Sex sex = Sex.male}) =>
    Child(id: 1, code: 'NA-TEST01', sex: sex, dateOfBirth: dob, createdAt: _now, updatedAt: _now);

Measurement _visit(DateTime on,
        {int? id, double? height, double? weight, double? muac, bool oedema = false, HeightMethod? method}) =>
    Measurement(
      id: id,
      childId: 1,
      measuredOn: on,
      heightCm: height,
      heightMethod: height == null ? null : (method ?? HeightMethod.height),
      weightKg: weight,
      muacCm: muac,
      oedema: oedema,
      createdAt: on,
      updatedAt: on,
    );

GrowthChartData _build(Child c, List<Measurement> v, GrowthIndicator i) =>
    GrowthChartData.build(testWho, c, v, i, today: _now);

void main() {
  final dob = DateTime(2022, 6, 15); // 4 years old on _now

  test('points are oldest first, with the z-score the calculator gives', () {
    final child = _child(dob);
    final visits = [
      _visit(DateTime(2026, 6, 15), id: 2, height: 102, weight: 16),
      _visit(DateTime(2025, 6, 15), id: 1, height: 94, weight: 13.5),
    ];
    final d = _build(child, visits, GrowthIndicator.hfa);
    expect(d.points.map((p) => p.measurementId), [1, 2]);
    for (final p in d.points) {
      final m = visits.firstWhere((v) => v.id == p.measurementId);
      expect(p.z, testWho.assessVisit(child, m).zScores.hfa);
    }
    expect(d.points.first.ageYears, closeTo(3.0, 0.01));
    expect(d.notPlotted, 0);
  });

  test('height is plotted after the WHO lying/standing adjustment', () {
    // Lying length at 3 years is lowered by 0.7 cm, as in the z-score.
    final child = _child(dob);
    final m = _visit(DateTime(2025, 6, 15), id: 1, height: 94, method: HeightMethod.length);
    final p = _build(child, [m], GrowthIndicator.hfa).points.single;
    expect(p.value, closeTo(93.3, 1e-9));
  });

  test('weight-for-age plots weight, BMI-for-age plots BMI', () {
    final child = _child(dob);
    final m = _visit(DateTime(2026, 6, 15), id: 1, height: 100, weight: 16);
    expect(_build(child, [m], GrowthIndicator.wfa).points.single.value, 16);
    expect(_build(child, [m], GrowthIndicator.bfa).points.single.value, closeTo(16, 1e-9)); // 16 / 1.00²
  });

  test('visits missing the needed input are left off without being counted as errors', () {
    final child = _child(dob);
    final m = _visit(DateTime(2026, 6, 15), id: 1, weight: 16);
    final hfa = _build(child, [m], GrowthIndicator.hfa);
    expect(hfa.points, isEmpty);
    expect(hfa.notPlotted, 0);
    expect(_build(child, [m], GrowthIndicator.bfa).points, isEmpty); // BMI needs height too
  });

  test('implausible values are not plotted and are counted', () {
    final child = _child(dob);
    final good = _visit(DateTime(2025, 6, 15), id: 1, height: 94, weight: 13.5);
    final bad = _visit(DateTime(2026, 6, 15), id: 2, height: 102, weight: 40);
    final d = _build(child, [good, bad], GrowthIndicator.wfa);
    expect(d.points.map((p) => p.measurementId), [1]);
    expect(d.notPlotted, 1);
  });

  test('oedema hides weight-based points but not height', () {
    final child = _child(dob);
    final m = _visit(DateTime(2026, 6, 15), id: 1, height: 100, weight: 20, oedema: true);
    expect(_build(child, [m], GrowthIndicator.hfa).points, hasLength(1));
    final w = _build(child, [m], GrowthIndicator.wfa);
    expect(w.points, isEmpty);
    expect(w.notPlotted, 0);
  });

  test('zChange is the latest z minus the previous one', () {
    final child = _child(dob);
    final d = _build(child, [
      _visit(DateTime(2025, 6, 15), id: 1, height: 94),
      _visit(DateTime(2026, 6, 15), id: 2, height: 100),
    ], GrowthIndicator.hfa);
    expect(d.zChange, closeTo(d.points[1].z - d.points[0].z, 1e-9));
    expect(_build(child, [_visit(DateTime(2026, 6, 15), id: 1, height: 100)], GrowthIndicator.hfa).zChange, isNull);
  });

  group('window', () {
    test('is at least two years wide and starts at a whole year', () {
      final child = _child(dob);
      final d = _build(child, [_visit(DateTime(2026, 6, 15), id: 1, height: 100)], GrowthIndicator.hfa);
      expect(d.maxX - d.minX, greaterThanOrEqualTo(2));
      expect(d.minX, d.minX.roundToDouble());
      expect(d.minX, lessThanOrEqualTo(4));
      expect(d.maxX, greaterThanOrEqualTo(4));
    });

    test('a newborn starts at zero', () {
      final born = DateTime(2026, 5, 15);
      final d = _build(_child(born), [_visit(DateTime(2026, 6, 15), id: 1, height: 55, method: HeightMethod.length)],
          GrowthIndicator.hfa);
      expect(d.minX, 0);
      expect(d.maxX, 2);
    });

    test('never runs past the reference: weight-for-age stops at 10 years', () {
      final child = _child(DateTime(2017, 6, 15)); // 9 years old
      final d = _build(child, [_visit(DateTime(2026, 6, 15), id: 1, weight: 28)], GrowthIndicator.wfa);
      expect(d.maxX, lessThanOrEqualTo(10));
      expect(d.maxX - d.minX, greaterThanOrEqualTo(2));
    });

    test('the value range holds every curve point and every child point', () {
      final child = _child(dob);
      final d = _build(child, [_visit(DateTime(2026, 6, 15), id: 1, height: 102)], GrowthIndicator.hfa);
      for (final c in d.curves) {
        for (final p in c.points) {
          expect(p.value, inInclusiveRange(d.minY, d.maxY));
          expect(p.ageYears, inInclusiveRange(d.minX, d.maxX));
        }
      }
      expect(d.points.single.value, inInclusiveRange(d.minY, d.maxY));
    });
  });

  group('availability', () {
    test('weight-for-age is unavailable for a 14-year-old with no usable visits', () {
      final child = _child(DateTime(2012, 6, 15));
      final d = _build(child, [_visit(DateTime(2026, 6, 15), id: 1, height: 160, weight: 50)], GrowthIndicator.wfa);
      expect(d.unavailable, contains('above 10 years'));
      expect(d.curves, isEmpty);
    });

    test('older children still get height and BMI charts', () {
      final child = _child(DateTime(2012, 6, 15));
      final v = [_visit(DateTime(2026, 6, 15), id: 1, height: 160, weight: 50, method: HeightMethod.height)];
      for (final i in [GrowthIndicator.hfa, GrowthIndicator.bfa]) {
        final d = _build(child, v, i);
        expect(d.unavailable, isNull);
        expect(d.points, hasLength(1));
        expect(d.curves, hasLength(5));
      }
    });

    test('with no visits the chart shows the reference curves for the current age', () {
      final d = _build(_child(dob), const [], GrowthIndicator.hfa);
      expect(d.hasPoints, isFalse);
      expect(d.unavailable, isNull);
      expect(d.curves, hasLength(5));
      expect(d.minX, lessThanOrEqualTo(4));
      expect(d.maxX, greaterThanOrEqualTo(4));
    });
  });
}
