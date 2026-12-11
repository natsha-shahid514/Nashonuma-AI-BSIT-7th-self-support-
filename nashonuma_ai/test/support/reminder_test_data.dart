import 'package:nashonuma_ai/services/notification_scheduler.dart';
import 'package:nashonuma_ai/services/reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers what was scheduled instead of showing notifications.
class FakeNotificationScheduler implements NotificationScheduler {
  FakeNotificationScheduler({this.permitted = true, this.grantsPermission = true});

  /// Whether notifications are already allowed.
  bool permitted;

  /// What the permission prompt answers when asked.
  bool grantsPermission;

  int permissionRequests = 0;
  final weekly = <int, ({String title, String body, int weekday, int hour, int minute})>{};
  final once = <int, ({String title, String body, DateTime at})>{};

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantsPermission) permitted = true;
    return permitted;
  }

  @override
  Future<bool> get isPermitted async => permitted;

  @override
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) async =>
      weekly[id] = (title: title, body: body, weekday: weekday, hour: hour, minute: minute);

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async =>
      once[id] = (title: title, body: body, at: at);

  @override
  Future<void> cancel(int id) async {
    weekly.remove(id);
    once.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    weekly.clear();
    once.clear();
  }
}

/// A [ReminderService] on the current mock preferences with a fake scheduler.
/// Call after `SharedPreferences.setMockInitialValues`.
Future<ReminderService> testReminders({FakeNotificationScheduler? scheduler, DateTime Function()? clock}) async =>
    ReminderService(await SharedPreferences.getInstance(), scheduler ?? FakeNotificationScheduler(), clock: clock);
