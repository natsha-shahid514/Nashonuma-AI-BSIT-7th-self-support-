import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:nashonuma_ai/core/reports/pdf_report.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';

import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

final _now = DateTime(2026, 12, 11);

Child _child({Sex sex = Sex.female, DateTime? dob, String? notes, bool estimated = false}) => Child(
      id: 1,
      code: 'NA-7K3P2Q',
      sex: sex,
      dateOfBirth: dob ?? DateTime(2018, 3, 15),
      dobEstimated: estimated,
      notes: notes,
      createdAt: _now,
      updatedAt: _now,
    );

Measurement _visit(DateTime on, {double? height, double? weight, double? muac, bool oedema = false}) => Measurement(
      id: 1,
      childId: 1,
      measuredOn: on,
      heightCm: height,
      heightMethod: height == null ? null : HeightMethod.height,
      weightKg: weight,
      muacCm: muac,
      oedema: oedema,
      createdAt: _now,
      updatedAt: _now,
    );

/// The page total the PDF's page tree reports (`/Count n`).
int _pageCount(Uint8List pdf) => int.parse(RegExp(r'/Count (\d+)').firstMatch(latin1.decode(pdf, allowInvalid: true))!.group(1)!);

void main() {
  late ReportFonts fonts;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('ur');
    fonts = await ReportFonts.load(rootBundle);
  });

  Future<Uint8List> build(Child child, List<Measurement> visits, {String language = 'en'}) => buildChildReport(
        child: child,
        visits: visits,
        who: testWho,
        screening: testScreening,
        fonts: fonts,
        locale: Locale(language),
        generatedOn: _now,
      );

  final typical = [
    _visit(DateTime(2023, 5, 2), height: 104, weight: 15.2, muac: 15),
    _visit(DateTime(2024, 6, 10), height: 110.5, weight: 17.3, muac: 15.5),
    _visit(DateTime(2026, 11, 20), height: 124.2, weight: 21, muac: 16),
  ];

  for (final language in ['en', 'ur']) {
    group('PDF report in $language', () {
      test('is a valid PDF with the charts page', () async {
        final pdf = await build(_child(notes: 'Class 2'), typical, language: language);
        expect(latin1.decode(pdf.sublist(0, 5)), '%PDF-');
        expect(latin1.decode(pdf.sublist(pdf.length - 6)), contains('%%EOF'));
        expect(pdf.length, greaterThan(15000), reason: 'fonts and charts are embedded');
        expect(_pageCount(pdf), inInclusiveRange(2, 3));
      });

      test('copes with every kind of visit', () async {
        final cases = <String, List<Measurement>>{
          'only a weight': [_visit(DateTime(2026, 11, 20), weight: 21)],
          'only a MUAC': [_visit(DateTime(2026, 11, 20), muac: 16)],
          'oedema': [_visit(DateTime(2026, 11, 20), height: 120, weight: 25, oedema: true)],
          'implausible values': [_visit(DateTime(2026, 11, 20), height: 100, weight: 90)],
          'no weight, height and MUAC': [_visit(DateTime(2026, 11, 20), height: 125, muac: 16)],
        };
        for (final MapEntry(:key, :value) in cases.entries) {
          final pdf = await build(_child(), value, language: language);
          expect(latin1.decode(pdf.sublist(0, 5)), '%PDF-', reason: key);
        }
      });

      test('copes with children of every age', () async {
        final babies = _child(sex: Sex.male, dob: DateTime(2026, 6, 1));
        final infant = [_visit(DateTime(2026, 11, 1), height: 64, weight: 7.4, muac: 14)];
        expect(latin1.decode((await build(babies, infant, language: language)).sublist(0, 5)), '%PDF-');

        final teen = _child(dob: DateTime(2009, 2, 1), estimated: true);
        final teenVisits = [_visit(DateTime(2026, 5, 1), height: 160, weight: 52)];
        expect(latin1.decode((await build(teen, teenVisits, language: language)).sublist(0, 5)), '%PDF-');

        // Older than the WHO tables: no chart, but the report still builds.
        final adult = _child(dob: DateTime(2000, 1, 1));
        final adultVisits = [_visit(DateTime(2026, 5, 1), height: 170, weight: 65)];
        expect(latin1.decode((await build(adult, adultVisits, language: language)).sublist(0, 5)), '%PDF-');
      });

      test('long histories run over several pages', () async {
        final many = [
          for (var i = 0; i < 40; i++) _visit(DateTime(2023, 1, 1).add(Duration(days: i * 20)), height: 100 + i * 0.3, weight: 15 + i * 0.1),
        ];
        final pdf = await build(_child(), many, language: language);
        expect(_pageCount(pdf), greaterThan(_pageCount(await build(_child(), typical, language: language))));
      });
    });
  }

  test('the Urdu report embeds the Urdu font, the English one the Latin font', () async {
    final en = latin1.decode(await build(_child(), typical), allowInvalid: true);
    final ur = latin1.decode(await build(_child(), typical, language: 'ur'), allowInvalid: true);
    expect(ur, contains('NotoNaskhArabic'));
    expect(en, contains('NotoSans'));
  });

  test('the report needs at least one visit', () {
    expect(() => build(_child(), []), throwsA(isA<AssertionError>()));
  });

  test('visit order does not matter', () async {
    final a = await build(_child(), typical);
    final b = await build(_child(), typical.reversed.toList());
    expect(_pageCount(a), _pageCount(b));
  });
}
