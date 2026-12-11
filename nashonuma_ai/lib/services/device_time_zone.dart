import 'package:timezone/timezone.dart' as tz;

/// Finds the time zone, by its real name (such as `Asia/Karachi`), that matches
/// the phone's clock.
///
/// The notification plugin hands the zone's name to Android, which only knows
/// real zone names, so a made-up one fails. Dart can read the phone's offset
/// from UTC and its zone abbreviation (`PKT`) but not the zone's name, so this
/// looks for the zone in the bundled database that has both. Call
/// `initializeTimeZones()` first.
///
/// With no match (an unusual offset) it falls back to UTC, and reminders then
/// fire at the wrong local time rather than failing.
tz.Location deviceTimeZone({
  DateTime? now,
  Duration? offset,
  String? abbreviation,
}) {
  final instant = now ?? DateTime.now();
  final wanted = offset ?? instant.timeZoneOffset;
  final wantedAbbreviation = abbreviation ?? instant.timeZoneName;
  final millis = instant.toUtc().millisecondsSinceEpoch;

  final sameOffset = <tz.Location>[
    for (final location in tz.timeZoneDatabase.locations.values)
      // Etc/ zones are never what a phone is set to. (The database also lists a
      // few old names for the same zone; Android knows those too.)
      if (location.name.contains('/') &&
          !location.name.startsWith('Etc/') &&
          location.timeZone(millis).offset == wanted)
        location,
  ]..sort((a, b) => a.name.compareTo(b.name));

  for (final location in sameOffset) {
    if (location.timeZone(millis).abbreviation == wantedAbbreviation) {
      return location;
    }
  }
  return sameOffset.isNotEmpty ? sameOffset.first : tz.UTC;
}
