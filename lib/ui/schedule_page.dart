import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';
import '../services/app_state.dart';
import 'deco.dart';
import 'hour_grid.dart';
import 'now_page.dart';
import 'theme.dart';

/// Графики всех очередей на выбранный день.
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.state});
  final AppState state;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  int _day = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.schedule;
    final now = state.now;
    final dates = [now, now.add(const Duration(days: 1))];
    final day = s?.dayFor(dates[_day]);
    final mine = state.settings.group;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
      children: [
        Narrow(
          maxWidth: 1000,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PageHeader(state: state, title: 'Все очереди'),
            const SizedBox(height: 12),
            DayTabs(index: _day, dates: dates, onChanged: (i) => setState(() => _day = i)),
            const SizedBox(height: 10),
            if (day != null)
              Text(dateLong(day.date) + (day.isPlan ? ' · предварительный план' : ''),
                  style: const TextStyle(fontSize: 13, color: Deco.muted)),
            const SizedBox(height: 12),
            if (s != null && day != null)
              const Padding(padding: EdgeInsets.only(left: 72, right: 8, bottom: 4), child: _HourAxis()),
            if (s == null)
              const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator()))
            else if (day == null)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: Text('ДТЭК ещё не опубликовал график на этот день', style: TextStyle(color: Deco.muted))),
              )
            else ...[
              for (final (i, g) in s.groups.where((g) => day.groups.containsKey(g) || g == mine).indexed)
                Reveal(
                  key: ValueKey('$_day-$g'),
                  delay: i * .04,
                  offset: 14,
                  child: _QueueRow(
                    group: g,
                    mine: g == mine,
                    slots: day.groups[g] ?? List.filled(48, Slot.unknown),
                    now: _day == 0 ? now : null,
                    onTap: () => state.setGroup(g),
                  ),
                ),
              const Padding(padding: EdgeInsets.only(left: 72, right: 8, top: 4), child: _HourAxis()),
              const SizedBox(height: 24),
              const Legend(),
              const SizedBox(height: 10),
              const Text('Нажмите на строку, чтобы выбрать свою очередь.',
                  style: TextStyle(fontSize: 13, color: Deco.goldDim)),
            ],
          ]),
        ),
      ],
    );
  }
}

/// Подписи часов над и под сеткой: каждый час, если хватает места, иначе через три.
class _HourAxis extends StatelessWidget {
  const _HourAxis();

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        const gap = 3.0;
        final cw = (c.maxWidth - gap * 23) / 24;
        final every = cw >= 26 ? 1 : (cw >= 13 ? 2 : 3);
        return SizedBox(
          height: 16,
          child: Stack(children: [
            for (var h = 0; h < 24; h += every)
              Positioned(
                left: h * (cw + gap),
                width: cw,
                child: Text(h.toString().padLeft(2, '0'),
                    textAlign: TextAlign.center,
                    style: Deco.display(11, weight: 500, color: Deco.muted, spacing: 0)),
              ),
          ]),
        );
      });
}

/// Строка очереди: своя очередь выделяется сразу — золотая плашка с номером и подсветка строки.
class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.group, required this.mine, required this.slots, required this.now, required this.onTap});
  final String group;
  final bool mine;
  final List<Slot> slots;
  final DateTime? now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: mine,
      label: 'Очередь ${Schedule.label(group)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
            decoration: BoxDecoration(
              color: mine ? Deco.gold.withValues(alpha: .12) : Colors.transparent,
              border: Border.all(color: mine ? Deco.gold : Colors.transparent, width: 1.5),
            ),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 52,
                height: 30,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: mine ? Deco.gold : Colors.transparent,
                  shape: BeveledRectangleBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(5)),
                    side: BorderSide(color: mine ? Deco.gold : Deco.goldDim),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Schedule.label(group),
                      style: Deco.display(17, weight: mine ? 700 : 400, color: mine ? Deco.black : Deco.cream, spacing: .5)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: DayStrip(slots: slots, now: now, highlight: mine, height: 30)),
            ]),
          ),
        ),
      ),
    );
  }
}
