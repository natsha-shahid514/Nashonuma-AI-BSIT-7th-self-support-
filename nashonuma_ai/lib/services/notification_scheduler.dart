import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Shows notifications at a chosen time. [LocalNotificationScheduler] is the
/// real one; tests use a fake so reminder logic can be checked without a phone.
abstract class NotificationScheduler {
  Future<void> initialize();

  /// Asks the user for permission to show notifications (Android 13 and later).
  /// Returns whether notifications are now allowed.
  Future<bool> requestPermission();

  /// Whether notifications are currently allowed for this app.
  Future<bool> get isPermitted;

  /// Repeats every week on [weekday] (1 = Monday ... 7 = Sunday) at [hour]:[minute].
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  });

  /// Shows once at [at] (device local time). Does nothing if [at] has passed.
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  });

  Future<void> cancel(int id);

  Future<void> cancelAll();
}

/// [NotificationScheduler] backed by `flutter_local_notifications` (Android).
///
/// Times are inexact: Android may deliver a reminder a few minutes late to save
/// battery. That avoids the "exact alarm" permission, which a reminder that
/// is only a nudge does not need. Scheduled reminders survive a reboot.
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channel = AndroidNotificationDetails(
    'growth_reminders',
    'Growth reminders',
    channelDescription: 'Reminders to record growth measurements',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );
  static const _details = NotificationDetails(android: _channel);

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      defaultTargetPlatform == TargetPlatform.android
          ? _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          : null;

  @override
  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    // The time zone database has no entry for "this phone", so build one from
    // the phone's current offset. Reminders are rescheduled each time the app
    // starts, which keeps this right if the offset ever changes.
    final offset = DateTime.now().timeZoneOffset;
    tz.setLocalLocation(tz.Location(
      'device',
      [tz.minTime],
      [0],
      [tz.TimeZone(offset, isDst: false, abbreviation: 'LOCAL')],
    ));
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
  }

  @override
  Future<bool> requestPermission() async => await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> get isPermitted async => await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (first.weekday != weekday || !first.isAfter(now)) {
      first = first.add(const Duration(days: 1));
    }
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: first,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    final when = tz.TZDateTime.from(at, tz.local);
    if (!when.isAfter(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}
