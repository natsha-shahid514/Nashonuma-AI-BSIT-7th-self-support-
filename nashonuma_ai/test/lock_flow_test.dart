import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/screens/lock/lock_screen.dart';
import 'package:nashonuma_ai/screens/lock/pin_setup_screen.dart';
import 'package:nashonuma_ai/screens/settings/settings_screen.dart';
import 'package:nashonuma_ai/screens/shell/main_shell.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/app_lock_service.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:nashonuma_ai/widgets/pin_pad.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/test_lock.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

class _Env {
  _Env(this.lock, this.children);
  final AppLockService lock;
  final InMemoryChildRepository children;
}

/// Starts the app (past onboarding), optionally with a PIN already set.
Future<_Env> _start(WidgetTester tester, {String? pin, Duration? lockAfter, InMemoryChildRepository? children}) async {
  SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true});
  final prefs = await PreferencesService.create();
  final lock = await testLock();
  if (pin != null) await lock.setPin(pin);
  if (lockAfter != null) await lock.setLockAfter(lockAfter);
  final repo = children ?? InMemoryChildRepository();
  await tester.pumpWidget(NashonumaApp(
    preferences: prefs,
    children: repo,
    measurements: InMemoryMeasurementRepository(),
    lock: lock,
    who: testWho, screening: testScreening, reminders: await testReminders(),
  ));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  return _Env(lock, repo);
}

Future<void> _type(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.descendant(of: find.byType(PinPad), matching: find.text(d)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> _background(WidgetTester tester) async {
  for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Settings')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no PIN set: the app opens without a lock', (tester) async {
    await _start(tester);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    await _background(tester);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('turn on app lock from Settings', (tester) async {
    final env = await _start(tester);
    await _openSettings(tester);
    await tester.tap(find.text('App lock'));
    await tester.pumpAndSettle();
    expect(find.byType(PinSetupScreen), findsOneWidget);

    await _type(tester, '1111');
    expect(find.textContaining('too easy to guess'), findsOneWidget);
    await _type(tester, '2580');
    expect(find.text('Enter the same PIN again'), findsOneWidget);
    await _type(tester, '2581');
    expect(find.textContaining('did not match'), findsOneWidget);
    await _type(tester, '2580');
    await _type(tester, '2580');

    expect(find.byType(PinSetupScreen), findsNothing);
    expect(find.text('App lock is on'), findsOneWidget);
    expect(env.lock.isEnabled, isTrue);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(await env.lock.verify('2580'), isA<PinAccepted>());
  });

  testWidgets('with a PIN, the app starts locked and back cannot skip it', (tester) async {
    await _start(tester, pin: '2580');
    expect(find.byType(LockScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);

    await _type(tester, '1234');
    expect(find.textContaining('Wrong PIN. 4 tries left'), findsOneWidget);
    expect(find.byType(LockScreen), findsOneWidget);

    await _type(tester, '2580');
    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('locks again after returning from the background', (tester) async {
    await _start(tester, pin: '2580', lockAfter: Duration.zero);
    await _type(tester, '2580');
    await _openSettings(tester);

    await _background(tester);
    expect(find.byType(LockScreen), findsOneWidget);
    await _type(tester, '2580');
    // The screen behind the lock kept its state.
    expect(find.text('Change PIN'), findsOneWidget);
  });

  testWidgets('a short trip to the background within the delay does not lock', (tester) async {
    await _start(tester, pin: '2580', lockAfter: const Duration(minutes: 1));
    await _type(tester, '2580');
    await _background(tester);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('five wrong PINs pause entry', (tester) async {
    await _start(tester, pin: '2580');
    for (var i = 0; i < 5; i++) {
      await _type(tester, '0000');
    }
    expect(find.textContaining('Try again in'), findsOneWidget);
    // Keys are disabled during the pause.
    await _type(tester, '2580');
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('forgot PIN: erasing all data removes the lock', (tester) async {
    final children = InMemoryChildRepository();
    await children.create(sex: Sex.female, dateOfBirth: DateTime(2022, 1, 1));
    final env = await _start(tester, pin: '2580', children: children);

    await tester.tap(find.text('Forgot PIN?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    expect(await children.count(), 1);

    await tester.tap(find.text('Forgot PIN?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase everything'));
    await tester.pumpAndSettle();

    expect(find.byType(LockScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(await children.count(), 0);
    expect(env.lock.isEnabled, isFalse);
    expect(find.text('All data erased. App lock is off.'), findsOneWidget);
  });

  testWidgets('turning the lock off needs the current PIN', (tester) async {
    final env = await _start(tester, pin: '2580');
    await _type(tester, '2580');
    await _openSettings(tester);

    await tester.tap(find.text('App lock'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your current PIN'), findsOneWidget);
    await _type(tester, '1111');
    expect(find.textContaining('Wrong PIN'), findsOneWidget);
    expect(env.lock.isEnabled, isTrue);
    await _type(tester, '2580');
    expect(env.lock.isEnabled, isFalse);
    expect(find.text('App lock is off'), findsOneWidget);
  });

  testWidgets('change PIN', (tester) async {
    final env = await _start(tester, pin: '2580');
    await _type(tester, '2580');
    await _openSettings(tester);
    await tester.tap(find.text('Change PIN'));
    await tester.pumpAndSettle();
    await _type(tester, '2580');
    await _type(tester, '3691');
    await _type(tester, '3691');
    expect(find.text('PIN changed'), findsOneWidget);
    expect(await env.lock.verify('3691'), isA<PinAccepted>());
    expect(await env.lock.verify('2580'), isA<PinRejected>());
  });

  testWidgets('small phone (360x640): lock and PIN screens have no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await _start(tester, pin: '2580');
    expect(find.byType(LockScreen), findsOneWidget);
    await _type(tester, '2580');
    await _openSettings(tester);
    await tester.scrollUntilVisible(find.text('Change PIN'), 150,
        scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)));
    await tester.tap(find.text('Change PIN'));
    await tester.pumpAndSettle();
    expect(find.byType(PinSetupScreen), findsOneWidget);
  });
}
