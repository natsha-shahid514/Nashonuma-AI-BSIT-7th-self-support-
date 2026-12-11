import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/services/app_lock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;

  AppLockService service() =>
      AppLockService(prefs, iterations: 10, hashInBackground: false, clock: () => now);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 12, 11, 10);
  });

  test('off by default; setting a PIN turns it on and stores no plain PIN', () async {
    final lock = service();
    expect(lock.isEnabled, isFalse);
    await lock.setPin('2580');
    expect(lock.isEnabled, isTrue);
    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains('2580')));
    }
    expect(await lock.verify('2580'), isA<PinAccepted>());
  });

  test('rejects malformed PINs', () {
    final lock = service();
    expect(() => lock.setPin('123'), throwsArgumentError);
    expect(() => lock.setPin('12a4'), throwsArgumentError);
    expect(AppLockService.isValidPin('0000'), isTrue);
  });

  test('the PIN survives a restart (new service, same storage)', () async {
    await service().setPin('2580');
    final restarted = service();
    expect(restarted.isEnabled, isTrue);
    expect(await restarted.verify('2580'), isA<PinAccepted>());
    expect(await restarted.verify('1111'), isA<PinRejected>());
  });

  test('five wrong tries start a pause that doubles and survives restarts', () async {
    final lock = service();
    await lock.setPin('2580');
    for (var left = 4; left >= 1; left--) {
      final r = await lock.verify('0000');
      expect((r as PinRejected).attemptsBeforePause, left);
    }
    expect((await lock.verify('0000') as PinRejected).attemptsBeforePause, 0);
    expect(lock.pauseRemaining, const Duration(seconds: 30));

    // Even the right PIN is refused during the pause, including after a restart.
    expect(await service().verify('2580'), isA<PinLockedOut>());

    now = now.add(const Duration(seconds: 31));
    expect(lock.pauseRemaining, isNull);
    await lock.verify('0000'); // 6th wrong: 60 s
    expect(lock.pauseRemaining, const Duration(seconds: 60));

    now = now.add(const Duration(seconds: 61));
    expect(await lock.verify('2580'), isA<PinAccepted>());
    expect(lock.failedAttempts, 0);
  });

  test('pause lengths double up to 15 minutes', () {
    expect(AppLockService.pauseFor(4), Duration.zero);
    expect(AppLockService.pauseFor(5), const Duration(seconds: 30));
    expect(AppLockService.pauseFor(6), const Duration(minutes: 1));
    expect(AppLockService.pauseFor(9), const Duration(minutes: 8));
    expect(AppLockService.pauseFor(10), const Duration(minutes: 15));
    expect(AppLockService.pauseFor(40), const Duration(minutes: 15));
  });

  test('disable forgets the PIN; settings persist', () async {
    final lock = service();
    await lock.setPin('2580');
    await lock.setLockAfter(const Duration(minutes: 5));
    await lock.setSecureScreen(true);
    await lock.disable();
    expect(lock.isEnabled, isFalse);
    expect(service().lockAfter, const Duration(minutes: 5));
    expect(service().secureScreen, isTrue);
  });

  test('default auto-lock delay is one minute', () {
    expect(service().lockAfter, const Duration(minutes: 1));
  });
}
