import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:nashonuma_ai/l10n/app_language.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:nashonuma_ai/services/reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/reminder_test_data.dart';

const _en = Locale('en');
const _ur = Locale('ur');

void main() {
  late FakeNotificationScheduler scheduler;
  var now = DateTime(2025, 3, 10, 8);

  Future<ReminderService> service() async {
    SharedPreferences.setMockInitialValues({});
    scheduler = FakeNotificationScheduler();
    now = DateTime(2025, 3, 10, 8);
    return testReminders(scheduler: scheduler, clock: () => now);
  }

  group('weekly reminder', () {
    test('is off by default', () async {
      final r = await service();
      expect(r.weekly.enabled, isFalse);
      expect(r.weekly.weekday, DateTime.monday);
      expect(scheduler.weekly, isEmpty);
    });

    test('turning it on asks for permission, then schedules it', () async {
      final r = await service();
      scheduler.permitted = false;
      final result = await r.setWeekly(const WeeklyReminder(enabled: true, weekday: DateTime.friday, hour: 14, minute: 30), _en);
      expect(result, ReminderPermission.granted);
      expect(scheduler.permissionRequests, 1);
      final job = scheduler.weekly[ReminderService.weeklyId]!;
      expect((job.weekday, job.hour, job.minute), (DateTime.friday, 14, 30));
      expect(job.title, 'Time to record measurements');
      expect(r.weekly.enabled, isTrue);
    });

    test('stays off when the user refuses notifications', () async {
      final r = await service();
      scheduler
        ..permitted = false
        ..grantsPermission = false;
      final result = await r.setWeekly(const WeeklyReminder(enabled: true), _en);
      expect(result, ReminderPermission.denied);
      expect(r.weekly.enabled, isFalse);
      expect(scheduler.weekly, isEmpty);
    });

    test('turning it off cancels the notification and keeps the day and time', () async {
      final r = await service();
      await r.setWeekly(const WeeklyReminder(enabled: true, weekday: DateTime.sunday, hour: 7, minute: 15), _en);
      await r.setWeekly(r.weekly.copyWith(enabled: false), _en);
      expect(scheduler.weekly, isEmpty);
      expect(r.weekly.weekday, DateTime.sunday);
      expect((r.weekly.hour, r.weekly.minute), (7, 15));
    });

    test('notification text never mentions a child', () async {
      final r = await service();
      await r.setWeekly(const WeeklyReminder(enabled: true), _ur);
      await r.setFollowUp(7, DateTime(2025, 4, 1), _ur);
      for (final text in [
        scheduler.weekly.values.single.title,
        scheduler.weekly.values.single.body,
        scheduler.once.values.single.title,
        scheduler.once.values.single.body,
      ]) {
        expect(text, isNot(contains('NA-')));
        expect(text, isNot(contains('7')));
      }
    });

    test('settings survive a restart', () async {
      final r = await service();
      await r.setWeekly(const WeeklyReminder(enabled: true, weekday: DateTime.thursday, hour: 18, minute: 5), _en);
      final again = ReminderService(await SharedPreferences.getInstance(), scheduler);
      expect(again.weekly.enabled, isTrue);
      expect((again.weekly.weekday, again.weekly.hour, again.weekly.minute), (DateTime.thursday, 18, 5));
    });
  });

  group('follow-up reminders', () {
    test('are scheduled for 9am on the chosen day', () async {
      final r = await service();
      final allowed = await r.setFollowUp(3, DateTime(2025, 4, 2, 17, 45), _en);
      expect(allowed, isTrue);
      expect(r.followUpFor(3), DateTime(2025, 4, 2));
      final job = scheduler.once[ReminderService.followUpId(3)]!;
      expect(job.at, DateTime(2025, 4, 2, 9));
      expect(job.title, 'Follow-up measurement due');
    });

    test('moving one replaces the old notification', () async {
      final r = await service();
      await r.setFollowUp(3, DateTime(2025, 4, 2), _en);
      await r.setFollowUp(3, DateTime(2025, 5, 9), _en);
      expect(scheduler.once, hasLength(1));
      expect(scheduler.once.values.single.at, DateTime(2025, 5, 9, 9));
    });

    test('are remembered even when notifications are refused', () async {
      final r = await service();
      scheduler
        ..permitted = false
        ..grantsPermission = false;
      final allowed = await r.setFollowUp(3, DateTime(2025, 3, 9), _en);
      expect(allowed, isFalse);
      expect(scheduler.once, isEmpty);
      expect(r.followUpFor(3), DateTime(2025, 3, 9));
      expect(r.followUpsDue(), 1);
    });

    test('count only those due today or overdue', () async {
      final r = await service();
      await r.setFollowUp(1, DateTime(2025, 3, 9), _en); // overdue
      await r.setFollowUp(2, DateTime(2025, 3, 10), _en); // today
      await r.setFollowUp(3, DateTime(2025, 3, 11), _en); // tomorrow
      expect(r.followUpsDue(), 2);
      now = DateTime(2025, 3, 11, 20);
      expect(r.followUpsDue(), 3);
    });

    test('clearing one cancels only that child', () async {
      final r = await service();
      await r.setFollowUp(1, DateTime(2025, 4, 1), _en);
      await r.setFollowUp(2, DateTime(2025, 4, 2), _en);
      await r.clearFollowUp(1);
      expect(r.followUpFor(1), isNull);
      expect(r.followUpFor(2), isNotNull);
      expect(scheduler.once.keys, [ReminderService.followUpId(2)]);
      await r.clearFollowUp(99); // nothing to clear: no error
    });

    test('clearing all removes every notification', () async {
      final r = await service();
      await r.setFollowUp(1, DateTime(2025, 4, 1), _en);
      await r.setFollowUp(2, DateTime(2025, 4, 2), _en);
      await r.clearAllFollowUps();
      expect(r.followUpsDue(), 0);
      expect(r.followUpFor(1), isNull);
      expect(scheduler.once, isEmpty);
    });

    test('notify listeners when they change', () async {
      final r = await service();
      var calls = 0;
      r.addListener(() => calls++);
      await r.setFollowUp(1, DateTime(2025, 4, 1), _en);
      await r.clearFollowUp(1);
      expect(calls, 2);
    });
  });

  group('refresh', () {
    test('reschedules in the new language', () async {
      final r = await service();
      await r.setWeekly(const WeeklyReminder(enabled: true), _en);
      await r.setFollowUp(1, DateTime(2025, 4, 1), _en);
      await r.refresh(_ur);
      expect(scheduler.weekly.values.single.title, 'پیمائش درج کرنے کا وقت');
      expect(scheduler.once.values.single.title, 'فالو اپ پیمائش کا وقت');
    });

    test('does nothing while notifications are not allowed', () async {
      final r = await service();
      await r.setWeekly(const WeeklyReminder(enabled: true), _en);
      scheduler
        ..permitted = false
        ..weekly.clear();
      await r.refresh(_en);
      expect(scheduler.weekly, isEmpty);
    });
  });

  group('language preference', () {
    test('defaults to English and is remembered', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.create();
      var notified = 0;
      prefs.addListener(() => notified++);
      expect(prefs.language.code, 'en');
      await prefs.setLanguage(AppLanguage.urdu);
      expect(notified, 1);
      final again = await PreferencesService.create();
      expect(again.language.code, 'ur');
    });
  });
}
