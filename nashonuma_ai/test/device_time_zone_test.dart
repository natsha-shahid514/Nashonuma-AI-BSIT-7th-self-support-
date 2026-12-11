import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/services/device_time_zone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tz_data.initializeTimeZones);

  final now = DateTime.utc(2026, 12, 12, 8);

  test('a phone set to Pakistan time gets Asia/Karachi', () {
    final zone = deviceTimeZone(now: now, offset: const Duration(hours: 5), abbreviation: 'PKT');
    expect(zone.name, 'Asia/Karachi');
  });

  test('other offsets and abbreviations find their own zone', () {
    // The database also lists old names for some zones; Android knows those too.
    expect(deviceTimeZone(now: now, offset: const Duration(hours: 5, minutes: 30), abbreviation: 'IST').name, anyOf('Asia/Kolkata', 'Asia/Calcutta'));
  });

  test('without a matching abbreviation it still picks a real zone with the right offset', () {
    final zone = deviceTimeZone(now: now, offset: const Duration(hours: 5), abbreviation: '+05');
    expect(zone.timeZone(now.millisecondsSinceEpoch).offset, const Duration(hours: 5));
    expect(zone.name, contains('/'));
  });

  test('the zone name is one the phone can look up', () {
    final zone = deviceTimeZone(now: now, offset: const Duration(hours: 5), abbreviation: 'PKT');
    expect(tz.getLocation(zone.name), same(zone));
  });

  test('an offset no zone has falls back to UTC', () {
    expect(deviceTimeZone(now: now, offset: const Duration(hours: 5, minutes: 7), abbreviation: 'XYZ'), tz.UTC);
  });

  test('summer time is read at the given moment', () {
    // Many zones share an offset, and the abbreviation only narrows it down; what
    // matters is that the zone really is at that offset at that moment.
    final summer = DateTime.utc(2026, 7, 1, 12);
    final bst = deviceTimeZone(now: summer, offset: const Duration(hours: 1), abbreviation: 'BST');
    expect(bst.timeZone(summer.millisecondsSinceEpoch).offset, const Duration(hours: 1));
    final winter = DateTime.utc(2026, 12, 1, 12);
    final gmt = deviceTimeZone(now: winter, offset: Duration.zero, abbreviation: 'GMT');
    expect(gmt.timeZone(winter.millisecondsSinceEpoch).offset, Duration.zero);
  });

  test('uses the real clock when nothing is given', () {
    final zone = deviceTimeZone();
    expect(tz.getLocation(zone.name), same(zone));
  });
}
