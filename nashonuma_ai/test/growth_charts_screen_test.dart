import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/screens/dashboard/dashboard_screen.dart';
import 'package:nashonuma_ai/screens/growth/growth_charts_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_form_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:nashonuma_ai/widgets/growth_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/test_lock.dart';
import 'support/who_test_data.dart';

final _today = dateOnly(DateTime.now());

DateTime _yearsAgo(int years, [int months = 0]) => DateTime(_today.year - years, _today.month - months, _today.day);

Future<InMemoryMeasurementRepository> _openApp(
  WidgetTester tester, {
  required List<(DateTime dob, List<(DateTime on, double? height, double? weight)> visits)> children,
}) async {
  SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true});
  final childRepo = InMemoryChildRepository();
  final measurements = InMemoryMeasurementRepository();
  for (final (dob, visits) in children) {
    final child = await childRepo.create(sex: Sex.male, dateOfBirth: dob);
    for (final (on, height, weight) in visits) {
      await measurements.create(Measurement(
        childId: child.id!,
        measuredOn: on,
        heightCm: height,
        heightMethod: height == null ? null : HeightMethod.height,
        weightKg: weight,
        createdAt: _today,
        updatedAt: _today,
      ));
    }
  }
  await tester.pumpWidget(NashonumaApp(
    preferences: await PreferencesService.create(),
    children: childRepo,
    measurements: measurements,
    lock: await testLock(),
    who: testWho,
    screening: testScreening, reminders: await testReminders(),
  ));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  return measurements;
}

Future<void> _tapCentred(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openChartsFromProfile(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Children')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('NA-TEST01'));
  await tester.pumpAndSettle();
  await _tapCentred(tester, find.text('Growth charts'));
}


LineChartData _readChart(WidgetTester tester) => tester.widget<LineChart>(find.byType(LineChart)).data;

void main() {
  final threeYearsOld = _yearsAgo(3);
  final fourYearsOld = _yearsAgo(4);

  testWidgets('the profile offers charts only once there is a visit', (tester) async {
    await _openApp(tester, children: [(threeYearsOld, [])]);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Children')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NA-TEST01'));
    await tester.pumpAndSettle();
    expect(find.text('Growth charts'), findsNothing);
  });

  testWidgets('draws the child over five WHO curves and summarises the latest visit', (tester) async {
    await _openApp(tester, children: [
      (fourYearsOld, [
        (_yearsAgo(2), 86.0, 12.0),
        (_yearsAgo(1), 94.0, 13.5),
        (_today, 102.0, 16.0),
      ]),
    ]);
    await _openChartsFromProfile(tester);

    expect(find.byType(GrowthChartsScreen), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(3));
    expect(find.text('Height-for-age (cm)'), findsOneWidget);

    final bars = _readChart(tester).lineBarsData;
    expect(bars, hasLength(6)); // -3, -2, 0, +2, +3 and the child
    final child = bars.last;
    expect(child.color, GrowthChart.childColor);
    expect(child.spots, hasLength(3));
    expect(child.spots.last.y, 102.0);
    expect(child.spots.last.x, closeTo(4.0, 0.01));

    expect(find.text('Median'), findsOneWidget);
    expect(find.text('±2 SD'), findsOneWidget);
    expect(find.text('±3 SD'), findsOneWidget);
    expect(find.text('This child'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Latest visit'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('102.0 cm · z-score'), findsOneWidget);
    expect(find.textContaining('Change since the previous visit'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Screening support only'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Reference: WHO Child Growth Standards (2006)'), findsOneWidget);
  });

  testWidgets('switching to weight-for-age and BMI-for-age redraws the chart', (tester) async {
    await _openApp(tester, children: [
      (fourYearsOld, [(_yearsAgo(1), 94.0, 13.5), (_today, 102.0, 16.0)]),
    ]);
    await _openChartsFromProfile(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Weight-for-age'));
    await tester.pumpAndSettle();
    expect(find.text('Weight-for-age (kg)'), findsOneWidget);
    expect(_readChart(tester).lineBarsData.last.spots.map((s) => s.y), [13.5, 16.0]);

    await tester.tap(find.widgetWithText(ChoiceChip, 'BMI-for-age'));
    await tester.pumpAndSettle();
    expect(find.text('BMI-for-age (kg/m²)'), findsOneWidget);
    expect(_readChart(tester).lineBarsData.last.spots, hasLength(2));
  });

  testWidgets('a big drop in z-score shows a re-check prompt', (tester) async {
    await _openApp(tester, children: [
      (fourYearsOld, [(_yearsAgo(1), 96.0, null), (_today, 97.0, null)]),
    ]);
    await _openChartsFromProfile(tester);
    await tester.scrollUntilVisible(find.textContaining('Growth has dropped'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Re-check the measurements'), findsOneWidget);
  });

  testWidgets('weight-for-age explains itself for a child over 10', (tester) async {
    await _openApp(tester, children: [
      (_yearsAgo(14), [(_today, 160.0, 50.0)]),
    ]);
    await _openChartsFromProfile(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Weight-for-age'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no weight-for-age reference above 10 years'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);

    // The other two still work, using the 2007 reference.
    await tester.tap(find.widgetWithText(ChoiceChip, 'BMI-for-age'));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reference: WHO Growth Reference (2007)'), 200,
        scrollable: find.byType(Scrollable).first);
  });

  testWidgets('dashboard quick action: pick a child, see the chart; no visits offers to add one', (tester) async {
    await _openApp(tester, children: [(threeYearsOld, [])]);
    final action = find.descendant(of: find.byType(DashboardScreen), matching: find.text('Growth charts'));
    await tester.scrollUntilVisible(action, 200,
        scrollable: find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)));
    await _tapCentred(tester, action);

    expect(find.text('Whose growth chart?'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('NA-TEST01')));
    await tester.pumpAndSettle();

    expect(find.byType(GrowthChartsScreen), findsOneWidget);
    // Reference curves are still drawn, with no child line.
    expect(_readChart(tester).lineBarsData, hasLength(5));
    await tester.scrollUntilVisible(find.textContaining('No measurements yet'), 200,
        scrollable: find.byType(Scrollable).first);
    await _tapCentred(tester, find.text('Add measurement'));
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
  });

  testWidgets('a new visit appears on the chart straight away', (tester) async {
    final measurements = await _openApp(tester, children: [
      (fourYearsOld, [(_yearsAgo(1), 94.0, 13.5)]),
    ]);
    await _openChartsFromProfile(tester);
    expect(_readChart(tester).lineBarsData.last.spots, hasLength(1));

    await measurements.create(Measurement(
      childId: 1,
      measuredOn: _today,
      heightCm: 102,
      heightMethod: HeightMethod.height,
      createdAt: _today,
      updatedAt: _today,
    ));
    await tester.pumpAndSettle();
    expect(_readChart(tester).lineBarsData.last.spots, hasLength(2));
  });

  testWidgets('small phone (360x640): chart screen has no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await _openApp(tester, children: [
      (fourYearsOld, [(_yearsAgo(2), 86.0, 12.0), (_yearsAgo(1), 96.0, 13.5), (_today, 97.0, 16.0)]),
    ]);
    await _openChartsFromProfile(tester);
    expect(find.byType(LineChart), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Screening support only'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
  });
}
