import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/screens/onboarding/onboarding_content.dart';
import 'package:nashonuma_ai/screens/children/children_screen.dart';
import 'package:nashonuma_ai/screens/dashboard/dashboard_screen.dart';
import 'package:nashonuma_ai/screens/onboarding/onboarding_screen.dart';
import 'package:nashonuma_ai/screens/reports/reports_screen.dart';
import 'package:nashonuma_ai/screens/settings/settings_screen.dart';
import 'package:nashonuma_ai/screens/shell/main_shell.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/test_lock.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

Future<PreferencesService> _prefs(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return PreferencesService.create();
}

Future<void> _passSplash(WidgetTester tester) async {
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('first launch: splash leads to onboarding', (tester) async {
    await tester.pumpWidget(NashonumaApp(preferences: await _prefs({}), children: InMemoryChildRepository(), measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Nashonuma-AI'), findsOneWidget);

    await _passSplash(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text(onboardingSlides.first.title), findsOneWidget);
  });

  testWidgets('returning user: splash leads to home', (tester) async {
    final prefs = await _prefs({'onboarding_complete_v1': true});
    await tester.pumpWidget(NashonumaApp(preferences: prefs, children: InMemoryChildRepository(), measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
    await _passSplash(tester);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('onboarding: Next advances, Get started needs acknowledgement', (tester) async {
    final prefs = await _prefs({});
    await tester.pumpWidget(NashonumaApp(preferences: prefs, children: InMemoryChildRepository(), measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
    await _passSplash(tester);

    // Walk through every slide with Next.
    for (var i = 1; i < onboardingSlides.length; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text(onboardingSlides[i].title), findsOneWidget);
    }

    // Get started is disabled until the disclaimer is acknowledged.
    final getStarted = find.widgetWithText(FilledButton, 'Get started');
    expect(tester.widget<FilledButton>(getStarted).onPressed, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(getStarted).onPressed, isNotNull);

    await tester.tap(getStarted);
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(prefs.onboardingComplete, isTrue);
  });

  testWidgets('Skip jumps to the last slide; Back returns', (tester) async {
    await tester.pumpWidget(NashonumaApp(preferences: await _prefs({}), children: InMemoryChildRepository(), measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
    await _passSplash(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingSlides.last.title), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingSlides[onboardingSlides.length - 2].title), findsOneWidget);
  });

  Future<PreferencesService> openShell(WidgetTester tester) async {
    final prefs = await _prefs({'onboarding_complete_v1': true});
    await tester.pumpWidget(NashonumaApp(preferences: prefs, children: InMemoryChildRepository(), measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
    await _passSplash(tester);
    return prefs;
  }

  /// Scrolls [finder] to the middle of its list so the bottom bar can't cover it.
  Future<void> centre(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  Finder navTab(String label) =>
      find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

  testWidgets('dashboard shows greeting, zero counts and getting started', (tester) async {
    await openShell(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text('Getting started'), findsOneWidget);
    expect(find.bySemanticsLabel('Children: 0'), findsOneWidget);
    expect(find.bySemanticsLabel('Follow-ups due: 0'), findsOneWidget);
  });

  test('greeting follows the time of day', () {
    expect(greetingFor(DateTime(2026, 1, 1, 8)), 'Good morning');
    expect(greetingFor(DateTime(2026, 1, 1, 13)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 1, 1, 20)), 'Good evening');
  });

  testWidgets('bottom bar switches between all four tabs', (tester) async {
    await openShell(tester);
    final checks = <String, Type>{
      'Children': ChildrenScreen,
      'Reports': ReportsScreen,
      'Settings': SettingsScreen,
      'Home': DashboardScreen,
    };
    for (final MapEntry(key: label, value: type) in checks.entries) {
      await tester.tap(navTab(label));
      await tester.pumpAndSettle();
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, AppTab.values.firstWhere((t) => t.label == label).index);
      expect(find.byType(type), findsOneWidget);
    }
  });

  testWidgets('quick action "Reports" opens the Reports tab', (tester) async {
    await openShell(tester);
    final action = find.descendant(of: find.byType(DashboardScreen), matching: find.text('Reports'));
    await tester.scrollUntilVisible(action, 200,
        scrollable: find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)));
    await centre(tester, action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        AppTab.reports.index);
  });

  testWidgets('quick action "Growth charts" asks to register a child first when there are none', (tester) async {
    await openShell(tester);
    final action = find.text('Growth charts');
    await tester.scrollUntilVisible(action, 200,
        scrollable: find.descendant(of: find.byType(DashboardScreen), matching: find.byType(Scrollable)));
    await centre(tester, action);
    await tester.tap(action);
    await tester.pump();
    expect(find.text('Register a child first.'), findsOneWidget);
  });

  testWidgets('back button on another tab returns to Home first', (tester) async {
    await openShell(tester);
    await tester.tap(navTab('Settings'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        AppTab.dashboard.index);
  });

  testWidgets('settings: "View introduction again" resets onboarding', (tester) async {
    final prefs = await openShell(tester);
    await tester.tap(navTab('Settings'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('View introduction again'), 150,
        scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)));
    await centre(tester, find.text('View introduction again')); // keep it clear of the bottom bar
    await tester.tap(find.text('View introduction again'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(prefs.onboardingComplete, isFalse);
  });

  testWidgets('settings: privacy dialog opens and closes', (tester) async {
    await openShell(tester);
    await tester.tap(navTab('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Privacy & data'), 150,
        scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)));
    await centre(tester, find.text('Privacy & data')); // keep it clear of the bottom bar
    await tester.tap(find.text('Privacy & data'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('small phone (360x640): no layout overflow on any screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await _prefs({});
    await tester.pumpWidget(NashonumaApp(preferences: prefs, children: InMemoryChildRepository(), measurements: InMemoryMeasurementRepository(), lock: await testLock(), who: testWho, screening: testScreening, reminders: await testReminders()));
    await tester.pump(const Duration(milliseconds: 1600));
    await _passSplash(tester);
    for (var i = 1; i < onboardingSlides.length; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    for (final label in ['Children', 'Reports', 'Settings', 'Home']) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      await tester.pumpAndSettle();
    }
    // Any RenderFlex overflow would have failed the test with an exception.
  });
}
