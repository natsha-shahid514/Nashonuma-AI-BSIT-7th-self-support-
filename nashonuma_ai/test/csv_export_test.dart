import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/reports/csv_export.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';

import 'support/who_test_data.dart';

final _now = DateTime(2025, 1, 1);

Child _child(int id, String code, Sex sex, DateTime dob, {String? notes}) =>
    Child(id: id, code: code, sex: sex, dateOfBirth: dob, notes: notes, createdAt: _now, updatedAt: _now);

Measurement _visit(int childId, DateTime on,
        {double? height, double? weight, double? muac, bool oedema = false, String? notes}) =>
    Measurement(
      childId: childId,
      measuredOn: on,
      heightCm: height,
      heightMethod: height == null ? null : HeightMethod.height,
      weightKg: weight,
      muacCm: muac,
      oedema: oedema,
      notes: notes,
      createdAt: _now,
      updatedAt: _now,
    );

List<String> _lines(String csv) => csv.split('\r\n')..removeLast();

void main() {
  group('csvText', () {
    test('quotes commas, quotes and line breaks', () {
      expect(csvText('plain'), 'plain');
      expect(csvText('a,b'), '"a,b"');
      expect(csvText('say "hi"'), '"say ""hi"""');
      expect(csvText('two\nlines'), '"two\nlines"');
    });

    test('stops spreadsheet formulas', () {
      expect(csvText('=SUM(A1)'), "'=SUM(A1)");
      expect(csvText('+1'), "'+1");
      expect(csvText('-2'), "'-2");
      expect(csvText('@cmd'), "'@cmd");
    });
  });

  group('buildMeasurementsCsv', () {
    test('has only the header when nothing is recorded', () {
      final csv = buildMeasurementsCsv(testWho, []);
      expect(_lines(csv), [csvColumns.join(',')]);
      expect(buildMeasurementsCsv(testWho, [(child: _child(1, 'NA-A', Sex.male, DateTime(2020, 1, 1)), visits: [])]),
          '${csvColumns.join(',')}\r\n');
    });

    test('writes one row per visit, oldest first, with the WHO results', () {
      final child = _child(1, 'NA-7K3P2Q', Sex.female, DateTime(2018, 3, 15));
      final later = _visit(1, DateTime(2025, 6, 1), height: 125.5, weight: 24.25, muac: 17.5);
      final earlier = _visit(1, DateTime(2024, 3, 15), height: 115, weight: 20);
      final csv = buildMeasurementsCsv(testWho, [(child: child, visits: [later, earlier])]);
      final lines = _lines(csv);
      expect(lines, hasLength(3));
      expect(lines.first.split(','), csvColumns);

      final first = lines[1].split(',');
      expect(first[csvColumns.indexOf('child_id')], 'NA-7K3P2Q');
      expect(first[csvColumns.indexOf('sex')], 'female');
      expect(first[csvColumns.indexOf('measured_on')], '2024-03-15');
      expect(first[csvColumns.indexOf('age_months')], '72.0');
      expect(first[csvColumns.indexOf('height_cm')], '115.0');
      expect(first[csvColumns.indexOf('height_method')], 'height');
      expect(first[csvColumns.indexOf('weight_kg')], '20.00');
      expect(first[csvColumns.indexOf('muac_cm')], '');
      expect(first[csvColumns.indexOf('oedema')], 'no');
      expect(lines[2].split(',')[csvColumns.indexOf('measured_on')], '2025-06-01');

      // The z-scores are the calculator's, written with a dot as the decimal mark.
      final z = testWho.assessVisit(child, earlier).zScores;
      expect(first[csvColumns.indexOf('z_height_for_age')], z.hfa!.toStringAsFixed(2));
      expect(first[csvColumns.indexOf('z_weight_for_age')], z.wfa!.toStringAsFixed(2));
      expect(first[csvColumns.indexOf('z_bmi_for_age')], z.bfa!.toStringAsFixed(2));
      expect(first[csvColumns.indexOf('z_weight_for_height')], '');
      expect(lines[1], isNot(contains('−')), reason: 'plain minus signs, so spreadsheets read numbers');
    });

    test('labels the result and the reference in English', () {
      final child = _child(1, 'NA-A', Sex.male, DateTime(2022, 1, 1));
      final v = _visit(1, DateTime(2024, 1, 1), height: 85, weight: 11.5);
      final lines = _lines(buildMeasurementsCsv(testWho, [(child: child, visits: [v])]));
      final assessment = testWho.assessVisit(child, v);
      expect(lines[1], contains(assessment.headline));
      expect(lines[1], contains('WHO Child Growth Standards (2006)'));
    });

    test('keeps children apart and leaves out birth dates and notes', () {
      final a = _child(1, 'NA-AAAAAA', Sex.male, DateTime(2019, 7, 9), notes: 'Class 3, Rahim School');
      final b = _child(2, 'NA-BBBBBB', Sex.female, DateTime(2020, 2, 2));
      final csv = buildMeasurementsCsv(testWho, [
        (child: a, visits: [_visit(1, DateTime(2025, 1, 10), height: 112, weight: 19, notes: 'was unwell')]),
        (child: b, visits: [_visit(2, DateTime(2025, 1, 11), height: 100, weight: 15)]),
      ]);
      expect(_lines(csv), hasLength(3));
      expect(csv, contains('NA-AAAAAA'));
      expect(csv, contains('NA-BBBBBB'));
      for (final secret in ['2019-07-09', '2020-02-02', 'Rahim', 'Class 3', 'was unwell']) {
        expect(csv, isNot(contains(secret)), reason: secret);
      }
      expect(csvColumns, isNot(contains('date_of_birth')));
      expect(csvColumns, isNot(contains('notes')));
    });

    test('marks oedema and measurements that need a check', () {
      final child = _child(1, 'NA-A', Sex.male, DateTime(2022, 1, 1));
      final oedema = _visit(1, DateTime(2024, 1, 1), height: 85, weight: 11.5, oedema: true);
      final odd = _visit(1, DateTime(2024, 2, 1), height: 85, weight: 40); // far too heavy for 85 cm
      final lines = _lines(buildMeasurementsCsv(testWho, [(child: child, visits: [oedema, odd])]));
      expect(lines[1].split(',')[csvColumns.indexOf('oedema')], 'yes');
      expect(lines[2].split(',')[csvColumns.indexOf('measurement_needs_check')], 'yes');
      expect(lines[1].split(',').length, csvColumns.length, reason: 'no cell added a stray comma');
    });

    test('every row has the same number of columns, even with missing values', () {
      final child = _child(1, 'NA-A', Sex.male, DateTime(2024, 1, 1));
      final csv = buildMeasurementsCsv(testWho, [
        (
          child: child,
          visits: [
            _visit(1, DateTime(2024, 6, 1), muac: 14),
            _visit(1, DateTime(2024, 7, 1), weight: 7.5),
            _visit(1, DateTime(2024, 8, 1), height: 68),
          ]
        ),
      ]);
      for (final line in _lines(csv)) {
        expect(line.split(',').length, csvColumns.length, reason: line);
      }
    });
  });
}
