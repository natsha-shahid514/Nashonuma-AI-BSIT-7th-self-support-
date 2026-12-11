import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pin_hasher.dart';

/// Result of checking a PIN.
sealed class PinCheck {
  const PinCheck();
}

class PinAccepted extends PinCheck {
  const PinAccepted();
}

class PinRejected extends PinCheck {
  const PinRejected({required this.attemptsBeforePause});

  /// Wrong tries left before entry is paused; 0 means a pause has started.
  final int attemptsBeforePause;
}

class PinLockedOut extends PinCheck {
  const PinLockedOut(this.remaining);
  final Duration remaining;
}

/// The app PIN lock: setting, checking and removing the PIN, wrong-attempt
/// pauses and the auto-lock delay.
///
/// Only a salted PBKDF2 hash of the PIN is stored, never the PIN itself. The
/// failed-attempt count and pause end are stored too, so restarting the app
/// does not reset them.
class AppLockService extends ChangeNotifier {
  AppLockService(
    this._prefs, {
    DateTime Function()? clock,
    this.iterations = PinHasher.defaultIterations,
    this.hashInBackground = true,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  final Random _random;

  /// PBKDF2 iterations for newly set PINs.
  final int iterations;

  /// Hash on a background isolate so the PIN pad stays smooth. Tests turn this off.
  final bool hashInBackground;

  static const pinLength = 4;
  static const freeAttempts = 5;
  static const firstPause = Duration(seconds: 30);
  static const maxPause = Duration(minutes: 15);
  static const lockAfterChoices = [
    Duration.zero,
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
  ];

  static const _kHash = 'lock_pin_hash_v1';
  static const _kSalt = 'lock_pin_salt_v1';
  static const _kIterations = 'lock_pin_iterations_v1';
  static const _kFailed = 'lock_failed_attempts_v1';
  static const _kPausedUntil = 'lock_paused_until_v1';
  static const _kLockAfter = 'lock_after_seconds_v1';
  static const _kSecureScreen = 'lock_secure_screen_v1';

  bool get isEnabled => _prefs.getString(_kHash) != null;

  /// How long the app may stay in the background before asking for the PIN again.
  Duration get lockAfter => Duration(seconds: _prefs.getInt(_kLockAfter) ?? 60);

  Future<void> setLockAfter(Duration value) async {
    await _prefs.setInt(_kLockAfter, value.inSeconds);
    notifyListeners();
  }

  /// Hide the app in the recent-apps screen and block screenshots.
  bool get secureScreen => _prefs.getBool(_kSecureScreen) ?? false;

  Future<void> setSecureScreen(bool value) async {
    await _prefs.setBool(_kSecureScreen, value);
    notifyListeners();
  }

  int get failedAttempts => _prefs.getInt(_kFailed) ?? 0;

  /// Time left before another PIN may be tried, or null if entry is allowed.
  Duration? get pauseRemaining {
    final until = _prefs.getInt(_kPausedUntil);
    if (until == null) return null;
    final left = DateTime.fromMillisecondsSinceEpoch(until).difference(_clock());
    return left > Duration.zero ? left : null;
  }

  static bool isValidPin(String pin) => pin.length == pinLength && RegExp(r'^\d+$').hasMatch(pin);

  /// Sets (or replaces) the PIN and turns the lock on.
  Future<void> setPin(String pin) async {
    if (!isValidPin(pin)) throw ArgumentError('PIN must be $pinLength digits');
    final salt = PinHasher.newSalt(_random);
    final hash = await _hash(pin, salt, iterations);
    await _prefs.setString(_kSalt, base64Encode(salt));
    await _prefs.setInt(_kIterations, iterations);
    await _prefs.setString(_kHash, base64Encode(hash));
    await _resetAttempts();
    notifyListeners();
  }

  /// Checks [pin], counting failures and starting pauses after too many.
  Future<PinCheck> verify(String pin) async {
    final paused = pauseRemaining;
    if (paused != null) return PinLockedOut(paused);
    final stored = _prefs.getString(_kHash);
    if (stored == null) return const PinAccepted();

    final salt = base64Decode(_prefs.getString(_kSalt)!);
    final rounds = _prefs.getInt(_kIterations) ?? PinHasher.defaultIterations;
    final hash = await _hash(pin, salt, rounds);
    if (PinHasher.constantTimeEquals(hash, base64Decode(stored))) {
      await _resetAttempts();
      return const PinAccepted();
    }

    final failed = failedAttempts + 1;
    await _prefs.setInt(_kFailed, failed);
    if (failed >= freeAttempts) {
      final pause = pauseFor(failed);
      await _prefs.setInt(_kPausedUntil, _clock().add(pause).millisecondsSinceEpoch);
      return const PinRejected(attemptsBeforePause: 0);
    }
    return PinRejected(attemptsBeforePause: freeAttempts - failed);
  }

  /// Pause after the [failed]th wrong attempt: 30 s, then doubling, at most 15 min.
  static Duration pauseFor(int failed) {
    if (failed < freeAttempts) return Duration.zero;
    final seconds = firstPause.inSeconds * pow(2, failed - freeAttempts);
    return seconds >= maxPause.inSeconds ? maxPause : Duration(seconds: seconds.toInt());
  }

  /// Turns the lock off and forgets the PIN.
  Future<void> disable() async {
    for (final k in [_kHash, _kSalt, _kIterations]) {
      await _prefs.remove(k);
    }
    await _resetAttempts();
    notifyListeners();
  }

  Future<void> _resetAttempts() async {
    await _prefs.remove(_kFailed);
    await _prefs.remove(_kPausedUntil);
  }

  Future<List<int>> _hash(String pin, List<int> salt, int rounds) => hashInBackground
      ? Isolate.run(() => PinHasher.hashPin(pin, salt, rounds))
      : Future.value(PinHasher.hashPin(pin, salt, rounds));
}
