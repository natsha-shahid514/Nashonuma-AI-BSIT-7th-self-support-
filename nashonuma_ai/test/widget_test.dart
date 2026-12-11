import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/screens/home/home_screen.dart';
import 'package:nashonuma_ai/screens/onboarding/onboarding_content.dart';
import 'package:nashonuma_ai/screens/onboarding/onboarding_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    await tester.pumpWidget(NashonumaApp(preferences: await _prefs({})));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Nashonuma-AI'), findsOneWidget);

    await _passSplash(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text(onboardingSlides.first.title), findsOneWidget);
  });

  testWidgets('returning user: splash leads to home', (tester) async {
    final prefs = await _prefs({'onboarding_complete_v1': true});
    await tester.pumpWidget(NashonumaApp(preferences: prefs));
    await _passSplash(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('onboarding: Next advances, Get started needs acknowledgement', (tester) async {
    final prefs = await _prefs({});
    await tester.pumpWidget(NashonumaApp(preferences: prefs));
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
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(prefs.onboardingComplete, isTrue);
  });

  testWidgets('Skip jumps to the last slide; Back returns', (tester) async {
    await tester.pumpWidget(NashonumaApp(preferences: await _prefs({})));
    await _passSplash(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingSlides.last.title), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingSlides[onboardingSlides.length - 2].title), findsOneWidget);
  });

  testWidgets('home: "View introduction again" resets onboarding', (tester) async {
    final prefs = await _prefs({'onboarding_complete_v1': true});
    await tester.pumpWidget(NashonumaApp(preferences: prefs));
    await _passSplash(tester);

    final replay = find.text('View introduction again');
    await tester.scrollUntilVisible(replay, 200);
    await tester.tap(replay);
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(prefs.onboardingComplete, isFalse);
  });

  testWidgets('small phone (360x640): no layout overflow on any screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await _prefs({});
    await tester.pumpWidget(NashonumaApp(preferences: prefs));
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
    expect(find.byType(HomeScreen), findsOneWidget);
    // Any RenderFlex overflow would have failed the test with an exception.
  });
}
