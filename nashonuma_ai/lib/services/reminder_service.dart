import 'dart:convert';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/translate.dart';
import '../utils/age.dart' show daysBetween;
import 'notification_scheduler.dart';

/// The repeating "record measurements" reminder.
class WeeklyReminder {
  const WeeklyReminder({this.enabled = false, this.weekday = DateTime.monday, this.hour = 9, this.minute = 0});

  final bool enabled;

  /// 1 = Monday ... 7 = Sunday, as in [DateTime.weekday].
  final int weekday;
  final int hour;
  final int minute;

  WeeklyReminder copyWith({bool? enabled, int? weekday, int? hour, int? minute}) => WeeklyReminder(
        enabled: enabled ?? this.enabled,
        weekday: weekday ?? this.weekday,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );
}

/// Outcome of turning the weekly reminder on.
enum ReminderPermission { granted, denied }

/// Saves reminder settings and keeps the phone's scheduled notifications in
/// step with them.
///
/// Notifications carry no child ID or name: they appear on the lock screen,
/// and the app promises not to reveal who the children are.
class ReminderService extends ChangeNotifier {
  ReminderService(this._prefs, this._scheduler, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final SharedPreferences _prefs;
  final NotificationScheduler _scheduler;
  final DateTime Function() _clock;

  static const _kEnabled = 'reminder_weekly_enabled_v1';
  static const _kWeekday = 'reminder_weekly_weekday_v1';
  static const _kHour = 'reminder_weekly_hour_v1';
  static const _kMinute = 'reminder_weekly_minute_v1';
  static const _kFollowUps = 'reminder_followups_v1';

  static const weeklyId = 1;
  static int followUpId(int childId) => 1000 + childId;

  /// Follow-up reminders go off at this time on the chosen day.
  static const followUpHour = 9;

  WeeklyReminder get weekly => WeeklyReminder(
        enabled: _prefs.getBool(_kEnabled) ?? false,
        weekday: _prefs.getInt(_kWeekday) ?? DateTime.monday,
        hour: _prefs.getInt(_kHour) ?? 9,
        minute: _prefs.getInt(_kMinute) ?? 0,
      );

  Map<int, DateTime> get _followUps {
    final raw = _prefs.getString(_kFollowUps);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return {for (final e in decoded.entries) int.parse(e.key): DateTime.parse(e.value as String)};
  }

  Future<void> _saveFollowUps(Map<int, DateTime> map) => _prefs.setString(
        _kFollowUps,
        jsonEncode({for (final e in map.entries) '${e.key}': _dateOnly(e.value).toIso8601String().substring(0, 10)}),
      );

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// The follow-up date set for [childId], if any.
  DateTime? followUpFor(int childId) => _followUps[childId];

  /// How many follow-ups are due today or overdue.
  int followUpsDue() {
    final today = _dateOnly(_clock());
    return _followUps.values.where((d) => daysBetween(today, d) <= 0).length;
  }

  Future<void> _showWeekly(WeeklyReminder w, Locale locale) => _scheduler.scheduleWeekly(
        id: weeklyId,
        title: translate(locale, 'Time to record measurements'),
        body: translate(locale, 'Open Nashonuma-AI to record growth measurements.'),
        weekday: w.weekday,
        hour: w.hour,
        minute: w.minute,
      );

  Future<void> _showFollowUp(int childId, DateTime date, Locale locale) => _scheduler.scheduleOnce(
        id: followUpId(childId),
        title: translate(locale, 'Follow-up measurement due'),
        body: translate(locale, 'A child is due for a follow-up measurement.'),
        at: DateTime(date.year, date.month, date.day, followUpHour),
      );

  /// Turns the weekly reminder on or off, or changes its day and time.
  ///
  /// Turning it on asks for notification permission first and stays off if the
  /// user says no.
  Future<ReminderPermission> setWeekly(WeeklyReminder value, Locale locale) async {
    if (value.enabled && !await _scheduler.requestPermission()) {
      await _prefs.setBool(_kEnabled, false);
      notifyListeners();
      return ReminderPermission.denied;
    }
    await _prefs.setBool(_kEnabled, value.enabled);
    await _prefs.setInt(_kWeekday, value.weekday);
    await _prefs.setInt(_kHour, value.hour);
    await _prefs.setInt(_kMinute, value.minute);
    if (value.enabled) {
      await _showWeekly(value, locale);
    } else {
      await _scheduler.cancel(weeklyId);
    }
    notifyListeners();
    return ReminderPermission.granted;
  }

  /// Sets (or moves) the follow-up reminder for [childId]. Returns false if the
  /// user did not allow notifications; the date is still remembered so the
  /// dashboard can count it as due.
  Future<bool> setFollowUp(int childId, DateTime date, Locale locale) async {
    final map = _followUps..[childId] = _dateOnly(date);
    await _saveFollowUps(map);
    final allowed = await _scheduler.isPermitted || await _scheduler.requestPermission();
    if (allowed) await _showFollowUp(childId, date, locale);
    notifyListeners();
    return allowed;
  }

  Future<void> clearFollowUp(int childId) async {
    final map = _followUps;
    if (map.remove(childId) == null) return;
    await _saveFollowUps(map);
    await _scheduler.cancel(followUpId(childId));
    notifyListeners();
  }

  /// Removes every follow-up, e.g. when all data is erased.
  Future<void> clearAllFollowUps() async {
    for (final id in _followUps.keys) {
      await _scheduler.cancel(followUpId(id));
    }
    await _prefs.remove(_kFollowUps);
    notifyListeners();
  }

  /// Schedules everything again, in [locale]'s language. Called when the app
  /// starts and when the language changes, so notification text matches the app.
  Future<void> refresh(Locale locale) async {
    final w = weekly;
    if (w.enabled && await _scheduler.isPermitted) {
      await _showWeekly(w, locale);
    }
    if (await _scheduler.isPermitted) {
      for (final e in _followUps.entries) {
        await _showFollowUp(e.key, e.value, locale);
      }
    }
  }
}
