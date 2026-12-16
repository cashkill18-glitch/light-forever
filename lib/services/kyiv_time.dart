import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Все графики ДТЭК — по киевскому времени, независимо от пояса устройства.
class KyivTime {
  static late tz.Location location;

  static void init() {
    tzdata.initializeTimeZones();
    try {
      location = tz.getLocation('Europe/Kyiv');
    } catch (_) {
      location = tz.getLocation('Europe/Kiev');
    }
  }

  /// Текущее киевское время как «настенное» DateTime без зоны.
  static DateTime now() {
    final t = tz.TZDateTime.now(location);
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  static tz.TZDateTime toTz(DateTime wall) => tz.TZDateTime(
      location, wall.year, wall.month, wall.day, wall.hour, wall.minute);
}
