import 'package:nashonuma_ai/services/app_lock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A lock service on the mocked preferences, hashing quickly and synchronously
/// (background isolates don't run inside widget tests' fake time).
Future<AppLockService> testLock({DateTime Function()? clock}) async => AppLockService(
      await SharedPreferences.getInstance(),
      iterations: 10,
      hashInBackground: false,
      clock: clock,
    );
