import 'dart:convert';

import 'schedule.dart';

/// Разбор HTML страницы `https://www.dtek-*.com.ua/ua/shutdowns`.
///
/// Ключи `data` в fact — unix-время полуночи дня.
///
/// ДТЭК встраивает данные в скрипт страницы:
///   DisconSchedule.fact    = {"data": {"1797372000": {"GPV1.1": {"1": "yes", ...}}}, "update": "...", "today": ...}
///   DisconSchedule.preset  = {"data": {"GPV1.1": {"1": {"1": "yes", ...}, ... "7": {...}}}, ...}
///   DisconSchedule.streets = [...] или {"м. Ірпінь": [...]}
class PageData {
  PageData({required this.schedule, this.csrf, this.streets, this.updateFact});

  final Schedule schedule;
  final String? csrf;

  /// Список улиц (Киев) или населённый пункт → улицы (области).
  final Object? streets;

  /// Значение `updateFact`, которое сайт передаёт в запросе по адресу.
  final String? updateFact;
}

class ParseException implements Exception {
  ParseException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DtekParser {
  /// Признаки страницы-заглушки антибот-защиты вместо графиков.
  static bool isBlocked(String html) =>
      html.contains('_Incapsula_Resource') ||
      html.contains('Incapsula incident') ||
      (html.contains('Request unsuccessful') && !html.contains('DisconSchedule'));

  static PageData parsePage(String html) {
    if (isBlocked(html)) {
      throw ParseException('Сайт ДТЕК тимчасово не пустив запит (антибот-захист). Спробуйте пізніше.');
    }
    final fact = extractObject(html, 'DisconSchedule.fact');
    final preset = extractObject(html, 'DisconSchedule.preset');
    if (fact == null && preset == null) {
      throw ParseException('На сторінці ДТЕК не знайдено графік. Можливо, сайт змінився.');
    }
    final csrf = RegExp(r'''<meta\s+name=["']csrf-token["']\s+content=["']([^"']+)''')
        .firstMatch(html)
        ?.group(1);
    final updateFact = (fact is Map ? fact['update'] : null)?.toString() ??
        (preset is Map ? preset['updateFact'] : null)?.toString();
    final attention = extractObject(html, 'DisconSchedule.attention');
    return PageData(
      schedule: Schedule(
        days: parseFact(fact),
        plan: parsePreset(preset),
        updated: updateFact,
        attention: _attention(attention),
        source: 'dtek',
      ),
      csrf: csrf,
      streets: extractObject(html, 'DisconSchedule.streets'),
      updateFact: updateFact,
    );
  }

  /// Разбор JSON из открытого зеркала: те же объекты fact/preset, что и на сайте ДТЭК.
  static Schedule parseMirror(String body) {
    final j = jsonDecode(body);
    if (j is! Map || (j['fact'] == null && j['preset'] == null)) {
      throw ParseException('Дзеркало графіків повернуло неочікувані дані.');
    }
    final fact = j['fact'], preset = j['preset'];
    final days = parseFact(fact);
    final plan = parsePreset(preset);
    if (days.isEmpty && plan.isEmpty) {
      throw ParseException('У дзеркалі немає графіка для цього регіону.');
    }
    return Schedule(
      days: days,
      plan: plan,
      updated: (fact is Map ? fact['update'] : null)?.toString() ??
          (preset is Map ? preset['updateFact'] : null)?.toString(),
      attention: _attention(j['attention']),
      source: 'mirror',
    );
  }

  static String? _attention(Object? a) {
    final t = a is Map ? a['text'] : a;
    if (t is! String) return null;
    final clean = t.replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('\u200b', '').replaceAll(RegExp(r'[ \t]+'), ' ').trim();
    return clean.isEmpty ? null : clean;
  }

  static List<DaySchedule> parseFact(Object? fact) {
    if (fact is! Map || fact['data'] is! Map) return [];
    final days = <DaySchedule>[];
    (fact['data'] as Map).forEach((key, value) {
      final ts = int.tryParse('$key');
      if (ts == null || value is! Map) return;
      days.add(DaySchedule(date: kyivDate(ts), groups: _groups(value)));
    });
    days.sort((a, b) => a.date.compareTo(b.date));
    return days;
  }

  static Map<int, Map<String, List<Slot>>> parsePreset(Object? preset) {
    final res = <int, Map<String, List<Slot>>>{};
    if (preset is! Map || preset['data'] is! Map) return res;
    (preset['data'] as Map).forEach((group, week) {
      if (week is! Map) return;
      week.forEach((day, hours) {
        final wd = int.tryParse('$day');
        if (wd == null || wd < 1 || wd > 7 || hours is! Map) return;
        (res[wd] ??= {})['$group'] = DaySchedule.parseHours(hours);
      });
    });
    return res;
  }

  static Map<String, List<Slot>> _groups(Map value) => {
        for (final e in value.entries)
          if (e.value is Map) '${e.key}': DaySchedule.parseHours(e.value as Map),
      };

  /// Unix-время полуночи по Киеву → календарная дата.
  /// Полночь в Киеве — это 21:00 или 22:00 UTC предыдущего дня, поэтому
  /// +12 часов всегда попадает в нужный день.
  static DateTime kyivDate(int unixSeconds) {
    final t = DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000, isUtc: true)
        .add(const Duration(hours: 12));
    return DateTime(t.year, t.month, t.day);
  }

  /// Находит `<name> = {...};` (или `[...]`) и декодирует JSON.
  static Object? extractObject(String src, String name) {
    final m = RegExp('${RegExp.escape(name)}\\s*=\\s*').firstMatch(src);
    if (m == null) return null;
    final start = m.end;
    if (start >= src.length) return null;
    final open = src[start];
    if (open != '{' && open != '[') return null;
    final close = open == '{' ? '}' : ']';
    var depth = 0;
    String? quote;
    for (var i = start; i < src.length; i++) {
      final c = src[i];
      if (quote != null) {
        if (c == r'\') {
          i++;
        } else if (c == quote) {
          quote = null;
        }
        continue;
      }
      if (c == '"' || c == "'") {
        quote = c;
      } else if (c == open) {
        depth++;
      } else if (c == close) {
        depth--;
        if (depth == 0) {
          try {
            return jsonDecode(src.substring(start, i + 1));
          } on FormatException {
            return null;
          }
        }
      }
    }
    return null;
  }

  /// Ответ `POST /ua/ajax` с `method=getHomeNum`: номер дома → очередь и текущее отключение.
  static Map<String, HouseInfo> parseHouses(String body) {
    Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException {
      throw ParseException('Сайт ДТЕК повернув не ту відповідь. Спробуйте пізніше.');
    }
    if (json is! Map || json['data'] is! Map) return const {};
    String? s(Object? v) => v == null || '$v'.trim().isEmpty ? null : '$v'.trim();
    final res = <String, HouseInfo>{};
    for (final e in (json['data'] as Map).entries) {
      final entry = e.value;
      final key = '${e.key}'.trim();
      if (entry is! Map || key.isEmpty) continue;
      final reasons = entry['sub_type_reason'];
      res[key] = HouseInfo(
        group: reasons is List && reasons.isNotEmpty ? '${reasons.first}' : null,
        outageType: s(entry['sub_type']) ?? s(entry['type']),
        outageStart: s(entry['start_date']),
        outageEnd: s(entry['end_date']),
      );
    }
    final keys = res.keys.toList()..sort(naturalCompare);
    return {for (final k in keys) k: res[k]!};
  }

  static HouseInfo? parseHome(String body, String house) {
    final all = parseHouses(body);
    final norm = house.trim().toLowerCase();
    for (final e in all.entries) {
      if (e.key.toLowerCase() == norm) return e.value;
    }
    return null;
  }

  /// Сравнение «по-человечески»: 2 < 10 < 10А < 10/1.
  static int naturalCompare(String a, String b) {
    final ra = RegExp(r'\d+|\D+').allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
    final rb = RegExp(r'\d+|\D+').allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
    for (var i = 0; i < ra.length && i < rb.length; i++) {
      final na = int.tryParse(ra[i]), nb = int.tryParse(rb[i]);
      final c = na != null && nb != null ? na.compareTo(nb) : ra[i].compareTo(rb[i]);
      if (c != 0) return c;
    }
    return ra.length.compareTo(rb.length);
  }

  /// Список улиц для населённого пункта (или всех улиц в Киеве).
  static List<String> streetsFor(Object? streets, String? city) {
    List<String> sorted(List l) => l.map((e) => '$e').toList()..sort();
    if (streets is List) return sorted(streets);
    if (streets is Map) {
      final v = city == null ? null : streets[city];
      if (v is List) return sorted(v);
      if (v is Map) return sorted(v.values.toList());
    }
    return const [];
  }

  static List<String> cities(Object? streets) =>
      streets is Map ? (streets.keys.map((e) => '$e').toList()..sort()) : const [];
}

class HouseInfo {
  const HouseInfo({this.group, this.outageType, this.outageStart, this.outageEnd});
  final String? group;
  final String? outageType;
  final String? outageStart;
  final String? outageEnd;

  bool get hasOutage => outageStart != null;

  Map<String, Object?> toJson() => {
        'group': group,
        'type': outageType,
        'start': outageStart,
        'end': outageEnd,
      };

  factory HouseInfo.fromJson(Map j) => HouseInfo(
        group: j['group'] as String?,
        outageType: j['type'] as String?,
        outageStart: j['start'] as String?,
        outageEnd: j['end'] as String?,
      );
}
