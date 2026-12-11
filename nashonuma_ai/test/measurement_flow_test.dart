import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/screens/children/child_detail_screen.dart';
import 'package:nashonuma_ai/screens/dashboard/dashboard_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_detail_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_form_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/test_lock.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

final _today = dateOnly(DateTime.now());

/// A child aged about 3 years (so standing height is the WHO default).
Future<Child> _addChild(InMemoryChildRepository repo) =>
    repo.create(sex: Sex.male, dateOfBirth: DateTime(_today.year - 3, _today.month, 1));

Future<void> _openApp(WidgetTester tester, InMemoryChildRepository children,
    InMemoryMeasurementRepository measurements) async {
  SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true});
  final prefs = await PreferencesService.create();
  await tester.pumpWidget(NashonumaApp(preferences: prefs, children: children, measurements: measurements, lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
}

Future<void> _openProfile(WidgetTester tester, String code) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Children')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(code));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('add a measurement from the child profile', (tester) async {
    final children = InMemoryChildRepository();
    final measurements = InMemoryMeasurementRepository();
    await _addChild(children);
    await _openApp(tester, children, measurements);
    await _openProfile(tester, 'NA-TEST01');

    await _tap(tester, find.text('Add measurement'));
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
    expect(find.text('New measurement'), findsOneWidget);

    // Standing height is preselected for a 3-year-old.
    final method = tester.widget<SegmentedButton<HeightMethod>>(find.byType(SegmentedButton<HeightMethod>));
    expect(method.selected, {HeightMethod.height});

    // Empty and out-of-range values are rejected.
    await _tap(tester, find.text('Save measurement'));
    expect(find.text('Enter at least one of height, weight or MUAC'), findsOneWidget);
    await tester.enterText(_field('Weight'), '900');
    await _tap(tester, find.text('Save measurement'));
    expect(find.text('Must be between 0.5 and 200 kg'), findsOneWidget);
    expect(measurements.items, isEmpty);

    await tester.enterText(_field('Height'), '95,4');
    await tester.enterText(_field('Weight'), '14.25');
    await tester.enterText(_field('MUAC (mid-upper arm)'), '15.1');
    await _tap(tester, find.text('Save measurement'));

    // The WHO result opens straight away.
    expect(find.byType(MeasurementDetailScreen), findsOneWidget);
    expect(find.text('Growth assessment'), findsOneWidget);
    expect(find.text('Measurement saved'), findsOneWidget);
    final saved = measurements.items.single;
    expect((saved.heightCm, saved.heightMethod, saved.weightKg, saved.muacCm, saved.measuredOn),
        (95.4, HeightMethod.height, 14.25, 15.1, _today));
    final child = (await children.list()).single;
    expect(find.text(testWho.assessVisit(child, saved).headline), findsOneWidget);
    expect(find.text('Height-for-age'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Recorded values'), 200,
        scrollable: find.descendant(of: find.byType(MeasurementDetailScreen), matching: find.byType(Scrollable)));
    expect(find.text('95.4 cm'), findsOneWidget);

    // Back goes to the profile, where the visit is listed with its status.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ChildDetailScreen), findsOneWidget);
    expect(find.text('95.4 cm'), findsOneWidget);
    expect(find.text('14.25 kg'), findsOneWidget);
    expect(find.text('1 visit'), findsOneWidget);
    expect(find.text(testWho.assessVisit(child, saved).headline), findsOneWidget);
  });

  testWidgets('unusual values ask for a check before saving', (tester) async {
    final children = InMemoryChildRepository();
    final measurements = InMemoryMeasurementRepository();
    final child = await _addChild(children);
    await measurements.create(Measurement(
      childId: child.id!, measuredOn: _today.subtract(const Duration(days: 60)),
      heightCm: 100, heightMethod: HeightMethod.height, createdAt: _today, updatedAt: _today,
    ));
    await _openApp(tester, children, measurements);
    await _openProfile(tester, 'NA-TEST01');
    await _tap(tester, find.text('Add measurement'));

    await tester.enterText(_field('Height'), '95');
    await _tap(tester, find.text('Save measurement'));
    expect(find.text('Please check'), findsOneWidget);
    expect(find.textContaining('5 cm less than at the previous visit'), findsOneWidget);

    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
    expect(measurements.items, hasLength(1));

    await _tap(tester, find.text('Save measurement'));
    await tester.tap(find.text('Save anyway'));
    await tester.pumpAndSettle();
    expect(find.byType(MeasurementDetailScreen), findsOneWidget);
    expect(measurements.items, hasLength(2));
  });

  testWidgets('open, edit and delete a measurement', (tester) async {
    final children = InMemoryChildRepository();
    final measurements = InMemoryMeasurementRepository();
    final child = await _addChild(children);
    await measurements.create(Measurement(
      childId: child.id!, measuredOn: _today, weightKg: 14, createdAt: _today, updatedAt: _today,
    ));
    await _openApp(tester, children, measurements);
    await _openProfile(tester, 'NA-TEST01');

    // Tapping a visit opens its assessment.
    await _tap(tester, find.text('14 kg'));
    expect(find.byType(MeasurementDetailScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit measurement'), findsOneWidget);
    expect(tester.widget<TextFormField>(_field('Weight')).controller!.text, '14');

    await tester.enterText(_field('Weight'), '14.6');
    await _tap(tester, find.text('Bilateral pitting oedema'));
    await _tap(tester, find.text('Save changes'));
    // Back on the assessment, which shows the new values.
    expect(find.byType(MeasurementDetailScreen), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Recorded values'), 200,
        scrollable: find.descendant(of: find.byType(MeasurementDetailScreen), matching: find.byType(Scrollable)));
    expect(find.text('14.6 kg'), findsOneWidget);
    expect(find.text('Present'), findsOneWidget);
    expect(measurements.items.single.oedema, isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Bilateral oedema'), findsOneWidget);

    // Deleting from the edit form leaves both the form and the assessment.
    await _tap(tester, find.text('14.6 kg'));
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildDetailScreen), findsOneWidget);
    expect(measurements.items, isEmpty);
    expect(find.textContaining('No measurements yet'), findsOneWidget);
  });

  testWidgets('dashboard "New measurement" needs a child, then lets you pick one', (tester) async {
    final children = InMemoryChildRepository();
    final measurements = InMemoryMeasurementRepository();
    await _openApp(tester, children, measurements);

    Future<void> tapNewMeasurement() async {
      final action = find.text('New measurement');
      await tester.scrollUntilVisible(action, 150,
          scrollable: find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)).first);
      await _tap(tester, action);
    }

    await tapNewMeasurement();
    expect(find.text('Register a child first.'), findsOneWidget);
    // The message times out on its own (it must not linger over the screen).
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Register a child first.'), findsNothing);

    await _addChild(children);
    await children.create(sex: Sex.female, dateOfBirth: DateTime(_today.year - 1, 1, 1));
    await tester.pumpAndSettle();
    await tapNewMeasurement();
    expect(find.text('Which child are you measuring?'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('NA-TEST02')));
    await tester.pumpAndSettle();
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
    expect(find.text('NA-TEST02'), findsOneWidget);

    // Saving shows the result; going back returns to the dashboard with the new count.
    await tester.enterText(_field('Weight'), '9');
    await _tap(tester, find.text('Save measurement'));
    expect(find.byType(MeasurementDetailScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.bySemanticsLabel('Measurements: 1'), -150,
        scrollable: find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)).first);
    expect(find.bySemanticsLabel('Measurements: 1'), findsOneWidget);
  });

  testWidgets('small phone (360x640): measurement screens have no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final children = InMemoryChildRepository();
    final measurements = InMemoryMeasurementRepository();
    final child = await _addChild(children);
    await measurements.create(Measurement(
      childId: child.id!, measuredOn: _today, heightCm: 95.4, heightMethod: HeightMethod.height,
      weightKg: 14.25, muacCm: 15.1, oedema: true, notes: 'Measured with light clothes on after a meal',
      createdAt: _today, updatedAt: _today,
    ));
    await _openApp(tester, children, measurements);
    await _openProfile(tester, 'NA-TEST01');
    await _tap(tester, find.text('Add measurement'));
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
    await _tap(tester, find.text('Save measurement'));
    expect(find.text('Enter at least one of height, weight or MUAC'), findsOneWidget);
  });
}
