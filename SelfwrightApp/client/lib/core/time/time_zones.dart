import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'local_date.dart';
import 'zone_converter.dart';

/// The time zone database and this phone's zone.
abstract final class TimeZones {
  static bool _loaded = false;

  /// Loads the zone database and sets the local zone. Safe to call again
  /// after the phone changes zone.
  static Future<String> initialize() async {
    if (!_loaded) {
      tzdata.initializeTimeZones();
      _loaded = true;
    }
    var id = 'UTC';
    try {
      id = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(id));
    } on Object {
      tz.setLocalLocation(tz.UTC);
      id = 'UTC';
    }
    return id;
  }

  static bool get isLoaded => _loaded;

  static String get localZone => _loaded ? tz.local.name : 'UTC';

  /// Every zone id, sorted.
  static List<String> get zoneIds =>
      _loaded ? (tz.timeZoneDatabase.locations.keys.toList()..sort()) : [];

  /// Converts fixed-zone event times to this phone's wall clock.
  static ZoneConverter? converter() {
    if (!_loaded) return null;
    return (date, minute, zone) {
      final location = tz.timeZoneDatabase.locations[zone];
      if (location == null) return (date: date, minute: minute);
      final there = tz.TZDateTime(
        location,
        date.year,
        date.month,
        date.day,
        minute ~/ 60,
        minute % 60,
      );
      final here = tz.TZDateTime.from(there, tz.local);
      return (
        date: LocalDate(here.year, here.month, here.day),
        minute: here.hour * 60 + here.minute,
      );
    };
  }

  /// A local wall-clock time as a zoned time for the scheduler.
  static tz.TZDateTime toLocalZoned(DateTime wall) => tz.TZDateTime(
    tz.local,
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
  );
}
