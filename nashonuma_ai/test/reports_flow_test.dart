import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/screens/reports/reports_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/reminder_test_data.dart';
import 'support/report_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/test_lock.dart';
import 'support/who_test_data.dart';

final _today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

class _Setup {
  _Setup(this.children, this.measurements, this.exporter);
  final InMemoryChildRepository children;
  final InMemoryMeasurementRepository measurements;
  final FakeReportExporter exporter;
}

/// Opens the app on the Reports tab. [kids] is how many visits each child has.
Future<_Setup> _open(WidgetTester tester, {List<int> kids = const [], String? language}) async {
  SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true, 'language_v1': ?language});
  final children = InMemoryChildRepository();
  final measurements = InMemoryMeasurementRepository();
  for (final visits in kids) {
    final child = await children.create(sex: Sex.female, dateOfBirth: DateTime(_today.year - 8, _today.month, 1));
    for (var i = 0; i < visits; i++) {
      await measurements.create(Measurement(
        childId: child.id!,
        measuredOn: _today.subtract(Duration(days: 30 * (visits - i))),
        heightCm: 120.0 + i,
        heightMethod: HeightMethod.height,
        weightKg: 21.0 + i / 2,
        createdAt: _today,
        updatedAt: _today,
      ));
    }
  }
  final exporter = FakeReportExporter();
  await tester.pumpWidget(NashonumaApp(
    preferences: await PreferencesService.create(),
    children: children,
    measurements: measurements,
    lock: await testLock(),
    who: testWho,
    screening: testScreening,
    reminders: await testReminders(),
    exporter: exporter,
  ));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  final tab = language == 'ur' ? 'رپورٹس' : 'Reports';
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
  await tester.pumpAndSettle();
  return _Setup(children, measurements, exporter);
}

/// Lets the report be built: reading the fonts is real file work, which the
/// test clock does not wait for.
Future<void> _letReportFinish(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

String _head(List<int> bytes) => latin1.decode(bytes.sublist(0, 5));

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ur');
  });

  testWidgets('without children, explains what Reports will offer', (tester) async {
    await _open(tester);
    expect(find.byType(ReportsScreen), findsOneWidget);
    expect(find.text('No reports yet'), findsOneWidget);
    expect(find.text('Export CSV'), findsNothing);
  });

  testWidgets('lists the children and the CSV export', (tester) async {
    await _open(tester, kids: [2, 0]);
    expect(find.text('Export all data'), findsOneWidget);
    expect(find.text('Child reports'), findsOneWidget);
    expect(find.text('NA-TEST01'), findsOneWidget);
    expect(find.text('NA-TEST02'), findsOneWidget);
  });

  testWidgets('the child list can be searched', (tester) async {
    await _open(tester, kids: [1, 1]);
    await tester.enterText(find.byType(TextField), 'TEST02');
    await tester.pumpAndSettle();
    expect(find.text('NA-TEST01'), findsNothing);
    expect(find.text('NA-TEST02'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ZZZ');
    await tester.pumpAndSettle();
    expect(find.textContaining('No child ID or note contains'), findsOneWidget);
  });

  group('CSV export', () {
    testWidgets('asks before sharing, then shares every visit', (tester) async {
      final app = await _open(tester, kids: [2, 1]);
      await _tap(tester, find.text('Export CSV'));
      expect(find.text('Share child data?'), findsOneWidget);
      expect(app.exporter.csvs, isEmpty, reason: 'nothing leaves before the user agrees');

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      final shared = app.exporter.csvs.single;
      expect(shared.fileName, matches(RegExp(r'^nashonuma_measurements_\d{8}\.csv$')));
      final rows = shared.csv.split('\r\n')..removeLast();
      expect(rows, hasLength(1 + 3));
      expect(shared.csv, contains('NA-TEST01'));
      expect(shared.csv, contains('NA-TEST02'));
    });

    testWidgets('cancelling shares nothing', (tester) async {
      final app = await _open(tester, kids: [2]);
      await _tap(tester, find.text('Export CSV'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.exporter.csvs, isEmpty);
    });

    testWidgets('says so when there is nothing to export', (tester) async {
      final app = await _open(tester, kids: [0]);
      await _tap(tester, find.text('Export CSV'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('There are no measurements to export yet.'), findsOneWidget);
      expect(app.exporter.csvs, isEmpty);
    });

    testWidgets('reports a failure instead of crashing', (tester) async {
      final app = await _open(tester, kids: [1]);
      app.exporter.failNext = true;
      await _tap(tester, find.text('Export CSV'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('The report could not be created. Please try again.'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'the progress dialog closes');
    });
  });

  group('PDF report', () {
    testWidgets('share: asks first, then shares a PDF named for the child', (tester) async {
      final app = await _open(tester, kids: [3]);
      await _tap(tester, find.text('NA-TEST01'));
      expect(find.text('Growth report for NA-TEST01'), findsOneWidget);
      await tester.tap(find.text('Share report'));
      await tester.pumpAndSettle();
      expect(find.text('Share child data?'), findsOneWidget);
      expect(app.exporter.pdfs, isEmpty);

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await _letReportFinish(tester);
      final pdf = app.exporter.pdfs.single;
      expect(pdf.fileName, matches(RegExp(r'^nashonuma_report_NA-TEST01_\d{8}\.pdf$')));
      expect(_head(pdf.bytes), '%PDF-');
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('print: opens the print preview with the report', (tester) async {
      final app = await _open(tester, kids: [2]);
      await _tap(tester, find.text('NA-TEST01'));
      await tester.tap(find.text('Print or save as PDF'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await _letReportFinish(tester);
      expect(app.exporter.pdfs, isEmpty);
      expect(app.exporter.prints.single.name, 'Growth report NA-TEST01');
      expect(_head(app.exporter.prints.single.bytes), '%PDF-');
    });

    testWidgets('a child with no visits gets an explanation, not a report', (tester) async {
      final app = await _open(tester, kids: [0]);
      await _tap(tester, find.text('NA-TEST01'));
      await tester.tap(find.text('Share report'));
      await tester.pumpAndSettle();
      expect(find.text('This child has no measurements yet. Add a visit first.'), findsOneWidget);
      expect(find.text('Share child data?'), findsNothing);
      expect(app.exporter.pdfs, isEmpty);
    });

    testWidgets('cancelling the question shares nothing', (tester) async {
      final app = await _open(tester, kids: [1]);
      await _tap(tester, find.text('NA-TEST01'));
      await tester.tap(find.text('Share report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.exporter.pdfs, isEmpty);
    });

    testWidgets('a failure shows a message and closes the progress dialog', (tester) async {
      final app = await _open(tester, kids: [1]);
      app.exporter.failNext = true;
      await _tap(tester, find.text('NA-TEST01'));
      await tester.tap(find.text('Share report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await _letReportFinish(tester);
      expect(find.text('The report could not be created. Please try again.'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('in Urdu', () {
    testWidgets('the screen and its prompts are translated', (tester) async {
      final app = await _open(tester, kids: [2], language: 'ur');
      expect(find.text('تمام ڈیٹا ایکسپورٹ کریں'), findsOneWidget);
      expect(find.text('بچوں کی رپورٹس'), findsOneWidget);

      await _tap(tester, find.text('CSV ایکسپورٹ کریں'));
      expect(find.text('بچوں کا ڈیٹا شیئر کریں؟'), findsOneWidget);
      await tester.tap(find.text('جاری رکھیں'));
      await tester.pumpAndSettle();
      // The CSV is for analysis, so it stays in English whatever the app language.
      expect(app.exporter.csvs.single.csv, startsWith('child_id,sex,'));
    });

    testWidgets('the PDF is made in Urdu', (tester) async {
      final app = await _open(tester, kids: [2], language: 'ur');
      await _tap(tester, find.text('NA-TEST01'));
      await tester.tap(find.text('رپورٹ شیئر کریں'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('جاری رکھیں'));
      await tester.pump();
      await _letReportFinish(tester);
      final pdf = latin1.decode(app.exporter.pdfs.single.bytes, allowInvalid: true);
      expect(pdf, contains('NotoNaskhArabic'));
    });

    testWidgets('no overflow on a small phone', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _open(tester, kids: [2, 1], language: 'ur');
      // The tiles are built lazily, so scroll down to the first one.
      await tester.scrollUntilVisible(find.text('NA-TEST01'), 100, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('NA-TEST01'));
      await tester.pumpAndSettle();
      expect(find.text('رپورٹ شیئر کریں'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
