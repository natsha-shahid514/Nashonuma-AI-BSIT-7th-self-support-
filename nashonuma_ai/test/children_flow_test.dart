import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/screens/children/child_detail_screen.dart';
import 'package:nashonuma_ai/screens/children/child_form_screen.dart';
import 'package:nashonuma_ai/screens/children/children_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/test_lock.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

Future<InMemoryChildRepository> _openApp(WidgetTester tester, {InMemoryChildRepository? repo}) async {
  SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true});
  final prefs = await PreferencesService.create();
  final children = repo ?? InMemoryChildRepository();
  await tester.pumpWidget(NashonumaApp(preferences: prefs, children: children, measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  return children;
}

Future<void> _openChildrenTab(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Children')));
  await tester.pumpAndSettle();
}

/// Scrolls the screen's main list until [finder] is built and visible, then taps it.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 150, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('register a child from the Children tab', (tester) async {
    final repo = await _openApp(tester);
    await _openChildrenTab(tester);
    expect(find.text('No children registered yet'), findsOneWidget);

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildFormScreen), findsOneWidget);

    // Saving empty shows both errors and stores nothing.
    await _tapVisible(tester, find.text('Register child'));
    expect(find.text('Choose boy or girl'), findsOneWidget);
    expect(find.text('Enter the date of birth'), findsOneWidget);
    expect(await repo.count(), 0);

    await tester.tap(find.textContaining('Girl'));
    await tester.tap(find.byIcon(Icons.cake_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // accept the picker's default date (2 years ago)
    await tester.pumpAndSettle();
    expect(find.text('Age today: 2 y 0 m'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).last, '  Class 1  ');
    await _tapVisible(tester, find.text('Register child'));

    expect(find.byType(ChildDetailScreen), findsOneWidget);
    expect(find.text('NA-TEST01'), findsWidgets);
    expect(find.text('Registered NA-TEST01'), findsOneWidget);
    final saved = (await repo.list()).single;
    expect(saved.sex, Sex.female);
    expect(saved.notes, 'Class 1');

    // Back goes to the list, not to the form.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ChildrenScreen), findsOneWidget);
    expect(find.text('1 child'), findsOneWidget);
  });

  testWidgets('dashboard counts and lists recent registrations', (tester) async {
    final repo = InMemoryChildRepository();
    await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020, 1, 1));
    await _openApp(tester, repo: repo);

    expect(find.bySemanticsLabel('Children: 1'), findsOneWidget);
    expect(find.text('Getting started'), findsNothing);

    // A new registration updates the dashboard without a restart.
    await repo.create(sex: Sex.female, dateOfBirth: DateTime(2021, 1, 1));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Children: 2'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('NA-TEST01'), 150, scrollable: find.byType(Scrollable).first);
    expect(find.text('NA-TEST02'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
  });

  testWidgets('edit a child from the profile', (tester) async {
    final repo = InMemoryChildRepository();
    await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020, 1, 1));
    await _openApp(tester, repo: repo);
    await _openChildrenTab(tester);

    await tester.tap(find.text('NA-TEST01'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit NA-TEST01'), findsOneWidget);

    await tester.tap(find.textContaining('Girl'));
    await tester.tap(find.text('Date of birth is estimated'));
    await tester.enterText(find.byType(TextFormField).last, 'Moved to Bhakkar');
    await _tapVisible(tester, find.text('Save changes'));

    expect(find.byType(ChildDetailScreen), findsOneWidget);
    expect(find.text('Moved to Bhakkar'), findsOneWidget);
    expect(find.textContaining('Girl'), findsOneWidget);
    expect(find.textContaining('estimated'), findsOneWidget);
  });

  testWidgets('delete asks for confirmation, then returns to the list', (tester) async {
    final repo = InMemoryChildRepository();
    await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020, 1, 1));
    await _openApp(tester, repo: repo);
    await _openChildrenTab(tester);
    await tester.tap(find.text('NA-TEST01'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await repo.count(), 1);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(await repo.count(), 0);
    expect(find.byType(ChildrenScreen), findsOneWidget);
    expect(find.text('No children registered yet'), findsOneWidget);
  });

  testWidgets('search filters by ID or notes', (tester) async {
    final repo = InMemoryChildRepository();
    await repo.create(sex: Sex.male, dateOfBirth: DateTime(2020), notes: 'Mohalla Ali');
    await repo.create(sex: Sex.female, dateOfBirth: DateTime(2021), notes: 'School 4');
    await _openApp(tester, repo: repo);
    await _openChildrenTab(tester);
    expect(find.text('2 children'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mohalla');
    await tester.pumpAndSettle();
    expect(find.text('1 found'), findsOneWidget);
    expect(find.text('NA-TEST01'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'test02');
    await tester.pumpAndSettle();
    expect(find.text('NA-TEST02'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('2 children'), findsOneWidget);
  });

  testWidgets('small phone (360x640): child screens have no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = InMemoryChildRepository();
    await repo.create(sex: Sex.female, dateOfBirth: DateTime(2010, 6, 1), dobEstimated: true,
        notes: 'A fairly long note to check that wrapping works on small screens without overflow');
    await _openApp(tester, repo: repo);
    await _openChildrenTab(tester);
    await tester.tap(find.text('NA-TEST01'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildFormScreen), findsOneWidget);
  });
}
