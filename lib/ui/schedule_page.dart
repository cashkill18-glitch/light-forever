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
            const SizedBox(height: 18),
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
                  child: InkWell(
                    onTap: () => state.setGroup(g),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        SizedBox(
                          width: 52,
                          child: Row(children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: g == mine ? 4 : 0,
                              height: 22,
                              color: Deco.gold,
                            ),
                            SizedBox(width: g == mine ? 6 : 0),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(Schedule.label(g),
                                    style: Deco.display(17,
                                        weight: g == mine ? 700 : 400,
                                        color: g == mine ? Deco.gold : Deco.cream,
                                        spacing: 1)),
                              ),
                            ),
                          ]),
                        ),
                        Expanded(
                          child: DayStrip(
                            slots: day.groups[g] ?? List.filled(48, Slot.unknown),
                            now: _day == 0 ? now : null,
                            highlight: g == mine,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(left: 52, top: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final h in [0, 3, 6, 9, 12, 15, 18, 21, 24])
                      Text('$h'.padLeft(2, '0'), style: Deco.display(11, weight: 400, color: Deco.muted, spacing: 0)),
                  ],
                ),
              ),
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
