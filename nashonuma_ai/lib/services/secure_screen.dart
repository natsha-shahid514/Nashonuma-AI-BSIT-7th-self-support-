import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Turns Android's FLAG_SECURE on or off: hides the app's content in the
/// recent-apps screen and blocks screenshots and screen recording.
///
/// Does nothing on other platforms and in tests.
abstract final class SecureScreen {
  static const _channel = MethodChannel('nashonuma/secure_screen');

  static Future<void> apply(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setSecure', enabled);
    } on MissingPluginException {
      // Not available (e.g. widget tests).
    } on PlatformException catch (e) {
      debugPrint('SecureScreen: ${e.message}');
    }
  }
}
