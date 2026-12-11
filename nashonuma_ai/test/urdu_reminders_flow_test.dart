import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/app/routes.dart';
import 'package:nashonuma_ai/l10n/app_language.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/screens/children/child_detail_screen.dart';
import 'package:nashonuma_ai/screens/dashboard/dashboard_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_detail_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_form_screen.dart';
import 'package:nashonuma_ai/screens/settings/reminders_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:nashonuma_ai/services/reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/test_lock.dart';
import 'support/who_test_data.dart';

final _today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

class _App {
  _App(this.prefs, this.children, this.measurements, this.reminders, this.scheduler);
  final PreferencesService prefs;
  final InMemoryChildRepository children;
  final InMemoryMeasurementRepository measurements;
  final ReminderService reminders;
  final FakeNotificationScheduler scheduler;
}

Future<_App> _open(
  WidgetTester tester, {
  String? language,
  bool withChild = false,
  bool withVisit = false,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_complete_v1': true,
    'language_v1': ?language,
    ...prefs,
  });
  final preferences = await PreferencesService.create();
  final children = InMemoryChildRepository();
  final measurements = InMemoryMeasurementRepository();
  if (withChild) {
    final child = await children.create(sex: Sex.female, dateOfBirth: DateTime(_today.year - 8, _today.month, 1));
    if (withVisit) {
      await measurements.create(Measurement(
        childId: child.id!,
        measuredOn: _today.subtract(const Duration(days: 20)),
        heightCm: 120,
        heightMethod: HeightMethod.height,
        weightKg: 21,
        muacCm: 16,
        createdAt: _today,
        updatedAt: _today,
      ));
    }
  }
  final scheduler = FakeNotificationScheduler();
  final reminders = await testReminders(scheduler: scheduler);
  await tester.pumpWidget(NashonumaApp(
    preferences: preferences,
    children: children,
    measurements: measurements,
    lock: await testLock(),
    who: testWho,
    screening: testScreening,
    reminders: reminders,
  ));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  return _App(preferences, children, measurements, reminders, scheduler);
}

NavigatorState _navigator(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first);

Future<void> _push(WidgetTester tester, String route, [Object? args]) async {
  _navigator(tester).pushNamed(route, arguments: args);
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Words written in Latin letters that are still on screen. In Urdu mode the
/// only ones that should remain are abbreviations and units that health
/// workers read in Latin script.
List<String> _latinWords(WidgetTester tester) {
  const allowed = {
    'cm', 'kg', 'SD', 'BMI', 'MUAC', 'PIN', 'NA', 'WHO', 'AI', 'NHANES', 'F1', 'PDF', 'CSV', 'z', 'y', 'm', 'min', 'oedema',
  };
  final texts = <String>[];
  for (final w in tester.widgetList<Text>(find.byType(Text))) {
    texts.add(w.data ?? w.textSpan?.toPlainText() ?? '');
  }
  for (final w in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
    texts.add(w.message ?? '');
  }
  return {
    for (final t in texts)
      for (final m in RegExp(r'[A-Za-z][A-Za-z0-9\-]*').allMatches(t))
        // Child IDs look like NA-7K3P2Q.
        if (!allowed.contains(m.group(0)) && !m.group(0)!.startsWith('NA-')) m.group(0)!,
  }.toList()
    ..sort();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ur');
  });

  group('language switching', () {
    testWidgets('Settings: choosing Urdu shows the app in Urdu without flipping the layout', (tester) async {
      final app = await _open(tester);
      await _tab(tester, 'Settings');
      expect(Directionality.of(tester.element(find.byType(NavigationBar))), TextDirection.ltr);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اردو').last);
      await tester.pumpAndSettle();

      expect(app.prefs.language, AppLanguage.urdu);
      expect(Directionality.of(tester.element(find.byType(NavigationBar))), TextDirection.ltr);
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('ترتیبات')), findsOneWidget);
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Settings')), findsNothing);

      // And back to English.
      await tester.tap(find.text('زبان'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(app.prefs.language, AppLanguage.english);
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Settings')), findsOneWidget);
    });

    testWidgets('a saved Urdu choice is used at start-up', (tester) async {
      await _open(tester, language: 'ur');
      expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('ہوم')), findsOneWidget);
      expect(Directionality.of(tester.element(find.byType(NavigationBar))), TextDirection.ltr);
    });

    testWidgets('switching language reschedules notifications in Urdu', (tester) async {
      final app = await _open(tester);
      await app.reminders.setWeekly(const WeeklyReminder(enabled: true), const Locale('en'));
      expect(app.scheduler.weekly.values.single.title, 'Time to record measurements');

      await _tab(tester, 'Settings');
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اردو').last);
      await tester.pumpAndSettle();
      expect(app.scheduler.weekly.values.single.title, 'پیمائش درج کرنے کا وقت');
    });
  });

  group('Urdu screens', () {
    testWidgets('main tabs show no untranslated English', (tester) async {
      await _open(tester, language: 'ur');
      for (final tab in ['ہوم', 'بچے', 'رپورٹس', 'ترتیبات']) {
        await _tab(tester, tab);
        expect(_latinWords(tester), isEmpty, reason: 'tab $tab');
      }
    });

    testWidgets('home with a child, profile, assessment and charts show no untranslated English', (tester) async {
      final app = await _open(tester, language: 'ur', withChild: true, withVisit: true);
      expect(_latinWords(tester), isEmpty, reason: 'home');

      final child = (await app.children.list()).single;
      await _push(tester, AppRoutes.childDetail, child.id);
      expect(find.byType(ChildDetailScreen), findsOneWidget);
      expect(_latinWords(tester), isEmpty, reason: 'profile');

      await _push(tester, AppRoutes.measurementForm, MeasurementFormArgs(child: child));
      expect(_latinWords(tester), isEmpty, reason: 'measurement form');
      _navigator(tester).pop();
      await tester.pumpAndSettle();

      final visit = app.measurements.items.single;
      await _push(tester, AppRoutes.measurementDetail, MeasurementDetailArgs(child: child, measurementId: visit.id!));
      expect(_latinWords(tester), isEmpty, reason: 'assessment');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(_latinWords(tester), isEmpty, reason: 'assessment, lower part');
      _navigator(tester).pop();
      await tester.pumpAndSettle();

      await _push(tester, AppRoutes.growthCharts, child.id);
      expect(_latinWords(tester), isEmpty, reason: 'charts');
    });

    testWidgets('child form, PIN setup and reminders show no untranslated English', (tester) async {
      await _open(tester, language: 'ur');
      await _push(tester, AppRoutes.childForm);
      expect(_latinWords(tester), isEmpty, reason: 'child form');
      _navigator(tester).pop();
      await tester.pumpAndSettle();
      await _push(tester, AppRoutes.reminders);
      expect(_latinWords(tester), isEmpty, reason: 'reminders');
    });

    testWidgets('dates use Urdu month names', (tester) async {
      final app = await _open(tester, language: 'ur', withChild: true);
      final child = (await app.children.list()).single;
      await _push(tester, AppRoutes.childDetail, child.id);
      final dob = DateTime(_today.year - 8, _today.month, 1);
      // Urdu month name for the child's birth month appears in the details.
      final months = ['جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'];
      expect(find.textContaining(months[dob.month - 1]), findsWidgets);
    });

    for (final size in [const Size(360, 640), const Size(320, 568)]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}: Urdu layouts do not overflow', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await _open(tester, language: 'ur', withChild: true, withVisit: true);
        for (final tab in ['بچے', 'رپورٹس', 'ترتیبات', 'ہوم']) {
          await _tab(tester, tab);
        }
        final child = (await app.children.list()).single;
        await _push(tester, AppRoutes.childDetail, child.id);
        _navigator(tester).pop();
        await tester.pumpAndSettle();
        await _push(tester, AppRoutes.measurementForm, MeasurementFormArgs(child: child));
        _navigator(tester).pop();
        await tester.pumpAndSettle();
        await _push(tester, AppRoutes.measurementDetail,
            MeasurementDetailArgs(child: child, measurementId: app.measurements.items.single.id!));
        _navigator(tester).pop();
        await tester.pumpAndSettle();
        await _push(tester, AppRoutes.growthCharts, child.id);
        _navigator(tester).pop();
        await tester.pumpAndSettle();
        await _push(tester, AppRoutes.reminders);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('reminders screen', () {
    testWidgets('weekly reminder: turn on, change day and time, turn off', (tester) async {
      final app = await _open(tester);
      await _push(tester, AppRoutes.reminders);
      expect(find.byType(RemindersScreen), findsOneWidget);
      expect(find.text('Day'), findsNothing);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(app.reminders.weekly.enabled, isTrue);
      expect(app.scheduler.weekly.values.single.weekday, DateTime.monday);

      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Friday'));
      await tester.pumpAndSettle();
      expect(app.scheduler.weekly.values.single.weekday, DateTime.friday);
      expect(find.text('Friday'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(app.scheduler.weekly, isEmpty);
    });

    testWidgets('refused permission leaves the reminder off and explains why', (tester) async {
      final app = await _open(tester);
      app.scheduler
        ..permitted = false
        ..grantsPermission = false;
      await _push(tester, AppRoutes.reminders);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.textContaining('Notifications are turned off'), findsOneWidget);
    });

    testWidgets('settings shows the weekly schedule', (tester) async {
      final app = await _open(tester);
      await _tab(tester, 'Settings');
      expect(find.text('Weekly reminder is off'), findsOneWidget);
      await app.reminders.setWeekly(const WeeklyReminder(enabled: true, weekday: DateTime.wednesday, hour: 9, minute: 0), const Locale('en'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Weekly on Wednesday'), findsOneWidget);
    });
  });

  group('follow-up reminders', () {
    testWidgets('set from the profile, shown, changed and removed', (tester) async {
      final app = await _open(tester, withChild: true);
      final child = (await app.children.list()).single;
      await _push(tester, AppRoutes.childDetail, child.id);

      await _tap(tester, find.text('Set follow-up reminder'));
      await tester.tap(find.text('In 2 weeks'));
      await tester.pumpAndSettle();
      final due = _today.add(const Duration(days: 14));
      expect(app.reminders.followUpFor(child.id!), due);
      expect(app.scheduler.once[ReminderService.followUpId(child.id!)]!.at, DateTime(due.year, due.month, due.day, 9));
      expect(find.text('Follow-up reminder set.'), findsOneWidget);
      expect(find.textContaining('Reminder on'), findsOneWidget);

      await _tap(tester, find.text('Change'));
      await tester.tap(find.text('In 3 months'));
      await tester.pumpAndSettle();
      expect(app.scheduler.once, hasLength(1));
      expect(app.reminders.followUpFor(child.id!)!.isAfter(due), isTrue);

      await _tap(tester, find.text('Remove'));
      expect(app.reminders.followUpFor(child.id!), isNull);
      expect(app.scheduler.once, isEmpty);
      expect(find.text('Set follow-up reminder'), findsOneWidget);
    });

    testWidgets('the dashboard counts follow-ups that are due', (tester) async {
      final app = await _open(tester, withChild: true);
      final child = (await app.children.list()).single;
      expect(find.byType(DashboardScreen), findsOneWidget);
      final stat = find.ancestor(of: find.text('Follow-ups due'), matching: find.byType(Column)).first;
      expect(find.descendant(of: stat, matching: find.text('0')), findsOneWidget);

      await app.reminders.setFollowUp(child.id!, _today.subtract(const Duration(days: 1)), const Locale('en'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: stat, matching: find.text('1')), findsOneWidget);
    });

    testWidgets('recording a new visit clears the reminder', (tester) async {
      final app = await _open(tester, withChild: true);
      final child = (await app.children.list()).single;
      await app.reminders.setFollowUp(child.id!, _today.add(const Duration(days: 14)), const Locale('en'));
      await _push(tester, AppRoutes.measurementForm, MeasurementFormArgs(child: child));
      await tester.enterText(find.widgetWithText(TextFormField, 'Height'), '120');
      await _tap(tester, find.text('Save measurement'));
      expect(app.measurements.items, hasLength(1));
      expect(app.reminders.followUpFor(child.id!), isNull);
      expect(app.scheduler.once, isEmpty);
    });

    testWidgets('deleting a child clears the reminder', (tester) async {
      final app = await _open(tester, withChild: true);
      final child = (await app.children.list()).single;
      await app.reminders.setFollowUp(child.id!, _today.add(const Duration(days: 14)), const Locale('en'));
      await _push(tester, AppRoutes.childDetail, child.id);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(app.reminders.followUpFor(child.id!), isNull);
      expect(app.scheduler.once, isEmpty);
    });

    testWidgets('profile card works in Urdu', (tester) async {
      final app = await _open(tester, language: 'ur', withChild: true);
      final child = (await app.children.list()).single;
      await _push(tester, AppRoutes.childDetail, child.id);
      await _tap(tester, find.text('فالو اپ یاد دہانی مقرر کریں'));
      await tester.tap(find.text('2 ہفتے بعد'));
      await tester.pumpAndSettle();
      expect(app.scheduler.once.values.single.title, 'فالو اپ پیمائش کا وقت');
      expect(find.text('فالو اپ یاد دہانی مقرر ہو گئی۔'), findsOneWidget);
    });
  });
}
