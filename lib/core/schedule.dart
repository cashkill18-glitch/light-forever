/// Состояние одного получасового интервала.
enum Slot { on, off, maybe, unknown }

/// Одна смена состояния (для уведомлений и экрана «Сейчас»).
class Change {
  const Change(this.at, this.to);
  final DateTime at;
  final Slot to;
}

/// Непрерывный отрезок с одинаковым состоянием.
class Span {
  const Span(this.start, this.end, this.slot);
  final DateTime start;
  final DateTime end;
  final Slot slot;
}

/// День графика: 48 получасовых слотов для каждой очереди.
class DaySchedule {
  DaySchedule({required this.date, required this.groups, this.isPlan = false});

  /// Полночь дня (локальное время Киева, без зоны — только дата).
  final DateTime date;

  /// Ключ очереди (например, `GPV1.1`) → 48 слотов.
  final Map<String, List<Slot>> groups;

  /// true, если это недельный план, а не фактический график.
  final bool isPlan;

  /// Перевод значения ячейки ДТЭК в два получасовых слота.
  static List<Slot> cell(Object? v) => switch (v) {
        'yes' => [Slot.on, Slot.on],
        'no' => [Slot.off, Slot.off],
        'maybe' => [Slot.maybe, Slot.maybe],
        'first' => [Slot.off, Slot.on],
        'second' => [Slot.on, Slot.off],
        'mfirst' => [Slot.maybe, Slot.on],
        'msecond' => [Slot.on, Slot.maybe],
        _ => [Slot.unknown, Slot.unknown],
      };

  /// Разбор объекта вида {"1": "yes", ..., "24": "no"}.
  static List<Slot> parseHours(Map hours) => [
        for (var h = 1; h <= 24; h++) ...cell(hours['$h']),
      ];

  List<Span> spans(String group) {
    final slots = groups[group];
    if (slots == null) return const [];
    final res = <Span>[];
    var start = 0;
    for (var i = 1; i <= slots.length; i++) {
      if (i == slots.length || slots[i] != slots[start]) {
        res.add(Span(_at(start), _at(i), slots[start]));
        start = i;
      }
    }
    return res;
  }

  DateTime _at(int slot) => DateTime(date.year, date.month, date.day, 0, slot * 30);
}

/// Все известные дни + метаданные.
class Schedule {
  Schedule({required this.days, this.updated, this.plan = const {}, this.attention, this.source});

  /// Объявление ДТЭК над графиком (например, «сегодня действуют стабилизационные отключения»).
  final String? attention;

  /// Откуда взят график: 'mirror' или 'dtek'.
  final String? source;

  /// Фактические графики (обычно сегодня и завтра), по возрастанию даты.
  final List<DaySchedule> days;

  /// Недельный план: день недели (1 = понедельник) → очередь → слоты.
  final Map<int, Map<String, List<Slot>>> plan;

  /// Строка «обновлено» с сайта ДТЭК.
  final String? updated;

  List<String> get groups {
    final set = <String>{
      for (final d in days) ...d.groups.keys,
      for (final p in plan.values) ...p.keys,
    };
    final list = set.toList()..sort(_compareGroups);
    return list;
  }

  /// День по дате: факт, а если его нет — план на этот день недели.
  DaySchedule? dayFor(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    for (final day in days) {
      if (day.date == d) return day;
    }
    final p = plan[d.weekday];
    if (p == null || p.isEmpty) return null;
    return DaySchedule(date: d, groups: p, isPlan: true);
  }

  Slot slotAt(String group, DateTime t) {
    final day = dayFor(t);
    final slots = day?.groups[group];
    if (slots == null) return Slot.unknown;
    return slots[t.hour * 2 + (t.minute >= 30 ? 1 : 0)];
  }

  /// Ближайшие смены «есть свет» ↔ «нет / возможно нет» в пределах [horizon].
  List<Change> changes(String group, DateTime from,
      {Duration horizon = const Duration(hours: 48)}) {
    final res = <Change>[];
    var t = DateTime(from.year, from.month, from.day, from.hour, from.minute >= 30 ? 30 : 0);
    var prev = slotAt(group, t);
    final end = from.add(horizon);
    while (t.isBefore(end)) {
      t = DateTime(t.year, t.month, t.day, t.hour, t.minute + 30);
      final s = slotAt(group, t);
      if (s != prev && s != Slot.unknown) res.add(Change(t, s));
      prev = s;
    }
    return res;
  }

  /// Подпись очереди: `GPV1.1` → `1.1`.
  static String label(String group) =>
      group.replaceFirst(RegExp(r'^GPV', caseSensitive: false), '');

  static int _compareGroups(String a, String b) {
    List<int> nums(String s) =>
        RegExp(r'\d+').allMatches(s).map((m) => int.parse(m[0]!)).toList();
    final na = nums(a), nb = nums(b);
    for (var i = 0; i < na.length && i < nb.length; i++) {
      if (na[i] != nb[i]) return na[i].compareTo(nb[i]);
    }
    return a.compareTo(b);
  }
}

/// Компактная сериализация для офлайн-кэша.
class ScheduleCodec {
  static const _chars = {Slot.on: '1', Slot.off: '0', Slot.maybe: '?', Slot.unknown: '-'};

  static String _enc(List<Slot> s) => s.map((e) => _chars[e]).join();
  static List<Slot> _dec(String s) => [
        for (final c in s.split(''))
          _chars.entries.firstWhere((e) => e.value == c, orElse: () => const MapEntry(Slot.unknown, '-')).key,
      ];

  static Map<String, Object?> encode(Schedule s) => {
        'updated': s.updated,
        'attention': s.attention,
        'source': s.source,
        'days': [
          for (final d in s.days)
            {
              'date': d.date.toIso8601String(),
              'groups': d.groups.map((k, v) => MapEntry(k, _enc(v))),
            },
        ],
        'plan': s.plan.map((wd, g) => MapEntry('$wd', g.map((k, v) => MapEntry(k, _enc(v))))),
      };

  static Schedule decode(Map j) => Schedule(
        updated: j['updated'] as String?,
        attention: j['attention'] as String?,
        source: j['source'] as String?,
        days: [
          for (final d in (j['days'] as List? ?? const []))
            DaySchedule(
              date: DateTime.parse(d['date'] as String),
              groups: (d['groups'] as Map).map((k, v) => MapEntry('$k', _dec('$v'))),
            ),
        ],
        plan: ((j['plan'] as Map?) ?? const {}).map((wd, g) => MapEntry(
              int.parse('$wd'),
              (g as Map).map((k, v) => MapEntry('$k', _dec('$v'))),
            )),
      );

  /// Отпечаток для определения, изменился ли график.
  static String fingerprint(Schedule s, String group) => [
        for (final d in s.days) '${d.date.toIso8601String()}:${_enc(d.groups[group] ?? const [])}',
      ].join('|');
}
