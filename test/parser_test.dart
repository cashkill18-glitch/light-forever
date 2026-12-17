import 'dart:convert';
import 'dart:io';

import 'package:dtek_svitlo/core/parser.dart';
import 'package:dtek_svitlo/core/schedule.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, String> hours(String Function(int h) f) => {for (var h = 1; h <= 24; h++) '$h': f(h)};

// 16.12.2026 00:00 Europe/Kyiv (UTC+2) = 15.12.2026 22:00 UTC
const today = 1797372000;
const tomorrow = today + 86400;

String page() {
  final fact = {
    'data': {
      '$today': {
        // нет света 08:00–12:00, 18:30–19:00 нет (second), 20–21 возможно
        'GPV1.1': hours((h) => h >= 9 && h <= 12
            ? 'no'
            : h == 19
                ? 'second'
                : h == 21
                    ? 'maybe'
                    : 'yes'),
        'GPV2.1': hours((h) => 'yes'),
      },
      '$tomorrow': {
        'GPV1.1': hours((h) => h == 1 ? 'first' : 'yes'),
        'GPV2.1': hours((h) => 'no'),
      },
    },
    'update': '16.12.2026 20:15',
    'today': today,
  };
  final preset = {
    'data': {
      'GPV1.1': {for (var d = 1; d <= 7; d++) '$d': hours((h) => h <= 2 ? 'no' : 'yes')},
    },
  };
  return '''<html><head><meta name="csrf-token" content="tok123"></head><body>
<script>
DisconSchedule.streets = {"м. Ірпінь":["вул. Соборна","вул. Університетська"],"с. Гора":["вул. Шкільна"]}
DisconSchedule.preset = ${jsonEncode(preset)}
DisconSchedule.fact = ${jsonEncode(fact)}
var other = "}";
</script></body></html>''';
}

void main() {
  test('kyivDate maps Kyiv midnight timestamps to the right date (winter and summer)', () {
    expect(DtekParser.kyivDate(today), DateTime(2026, 12, 16));
    // 01.07.2026 00:00 Kyiv (UTC+3) = 30.06.2026 21:00 UTC
    expect(DtekParser.kyivDate(1782853200), DateTime(2026, 7, 1));
  });

  test('parses fact, preset, csrf and streets', () {
    final p = DtekParser.parsePage(page());
    expect(p.csrf, 'tok123');
    expect(p.updateFact, '16.12.2026 20:15');
    expect(p.schedule.days.map((d) => d.date), [DateTime(2026, 12, 16), DateTime(2026, 12, 17)]);
    expect(p.schedule.groups, ['GPV1.1', 'GPV2.1']);
    expect(DtekParser.cities(p.streets), ['м. Ірпінь', 'с. Гора']);
    expect(DtekParser.streetsFor(p.streets, 'с. Гора'), ['вул. Шкільна']);
    expect(p.schedule.plan[3]!['GPV1.1']!.take(5), [Slot.off, Slot.off, Slot.off, Slot.off, Slot.on]);
  });

  test('slots, spans and changes', () {
    final s = DtekParser.parsePage(page()).schedule;
    final day = s.dayFor(DateTime(2026, 12, 16))!;
    final spans = day.spans('GPV1.1').where((x) => x.slot != Slot.on).toList();
    expect(spans.map((x) => '${x.start.hour}:${x.start.minute}-${x.end.hour}:${x.end.minute} ${x.slot.name}'), [
      '8:0-12:0 off',
      '18:30-19:0 off',
      '20:0-21:0 maybe',
    ]);

    expect(s.slotAt('GPV1.1', DateTime(2026, 12, 16, 9, 45)), Slot.off);
    expect(s.slotAt('GPV1.1', DateTime(2026, 12, 16, 18, 10)), Slot.on);

    final ch = s.changes('GPV1.1', DateTime(2026, 12, 16, 7, 10));
    expect(ch.first.at, DateTime(2026, 12, 16, 8));
    expect(ch.first.to, Slot.off);
    expect(ch[1].at, DateTime(2026, 12, 16, 12));
    expect(ch[1].to, Slot.on);
    // Переход через полночь: завтра 00:00–00:30 нет света.
    expect(ch.any((c) => c.at == DateTime(2026, 12, 17) && c.to == Slot.off), isTrue);
  });

  test('falls back to weekly plan when no fact for the day', () {
    final s = DtekParser.parsePage(page()).schedule;
    final d = s.dayFor(DateTime(2026, 12, 18))!;
    expect(d.isPlan, isTrue);
    expect(d.groups['GPV1.1']![0], Slot.off);
  });

  test('codec round-trip keeps schedule', () {
    final s = DtekParser.parsePage(page()).schedule;
    final back = ScheduleCodec.decode(jsonDecode(jsonEncode(ScheduleCodec.encode(s))) as Map);
    expect(ScheduleCodec.fingerprint(back, 'GPV1.1'), ScheduleCodec.fingerprint(s, 'GPV1.1'));
    expect(back.plan[1]!['GPV1.1'], s.plan[1]!['GPV1.1']);
    expect(back.updated, s.updated);
  });

  test('detects anti-bot page', () {
    expect(() => DtekParser.parsePage('<html><script src="/_Incapsula_Resource?x"></script></html>'),
        throwsA(isA<ParseException>()));
    expect(() => DtekParser.parsePage('<html>nothing</html>'), throwsA(isA<ParseException>()));
  });

  test('parses getHomeNum response', () {
    const body = '{"result":true,"data":{"12":{"sub_type":"","start_date":"","end_date":"","type":"",'
        '"sub_type_reason":["GPV3.2"]},"12А":{"sub_type":"Екстренні відключення","start_date":"14:00 16.12.2026",'
        '"end_date":"18:00 16.12.2026","type":"2","sub_type_reason":["GPV4.1"]}}}';
    final a = DtekParser.parseHome(body, '12')!;
    expect(a.group, 'GPV3.2');
    expect(a.hasOutage, isFalse);
    final b = DtekParser.parseHome(body, '12а')!;
    expect(b.group, 'GPV4.1');
    expect(b.hasOutage, isTrue);
    expect(b.outageType, 'Екстренні відключення');
    expect(DtekParser.parseHome(body, '99'), isNull);
    expect(DtekParser.parseHouses(body).keys, ['12', '12А']);
  });

  test('natural sort of house numbers', () {
    final l = ['10', '2', '10А', '1/3', '1', '21'];
    l.sort(DtekParser.naturalCompare);
    expect(l, ['1', '1/3', '2', '10', '10А', '21']);
  });

  test('parses open mirror JSON (real snapshot)', () {
    final s = DtekParser.parseMirror(File('test/fixtures/mirror_kyiv.json').readAsStringSync());
    expect(s.source, 'mirror');
    expect(s.days, isNotEmpty);
    expect(s.groups, contains('GPV1.1'));
    expect(s.days.first.groups['GPV1.1'], hasLength(48));
    expect(s.plan, hasLength(7));
    expect(s.updated, isNotNull);
    expect(s.attention, isNot(contains('\u200b')));
  });

  test('mirror JSON without schedule throws', () {
    expect(() => DtekParser.parseMirror('{"regionId":"x"}'), throwsA(isA<ParseException>()));
  });
}
