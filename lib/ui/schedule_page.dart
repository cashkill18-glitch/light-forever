import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';
import '../services/app_state.dart';
import 'widgets.dart';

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
    final s = widget.state.schedule;
    final now = widget.state.now;
    final t = Theme.of(context).textTheme;
    if (s == null) {
      return const Center(child: Text('График ещё не загружен'));
    }
    final dates = [now, now.add(const Duration(days: 1))];
    final day = s.dayFor(dates[_day.clamp(0, 1)]);
    final mine = widget.state.settings.group;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Narrow(
          maxWidth: 900,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Графики по очередям', style: t.titleMedium),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Сегодня')),
                ButtonSegment(value: 1, label: Text('Завтра')),
              ],
              selected: {_day},
              onSelectionChanged: (v) => setState(() => _day = v.first),
              showSelectedIcon: false,
            ),
            const SizedBox(height: 8),
            if (day != null)
              Text(dayTitle(day.date, now) + (day.isPlan ? ' · предварительный план' : ''),
                  style: t.bodySmall),
            const SizedBox(height: 16),
            if (day == null)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(child: Text('ДТЭК ещё не опубликовал график на этот день')),
              )
            else ...[
              for (final g in s.groups)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => widget.state.setGroup(g),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      SizedBox(
                        width: 44,
                        child: Text(Schedule.label(g),
                            style: t.labelLarge?.copyWith(
                                fontWeight: g == mine ? FontWeight.w800 : FontWeight.w400,
                                color: g == mine ? Theme.of(context).colorScheme.primary : null)),
                      ),
                      Expanded(
                        child: DayBar(
                          slots: day.groups[g] ?? List.filled(48, Slot.unknown),
                          now: _day == 0 ? now : null,
                          height: 20,
                          showHours: false,
                        ),
                      ),
                    ]),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(left: 44, top: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (final h in [0, 6, 12, 18, 24]) Text('$h'.padLeft(2, '0'), style: t.labelSmall)],
                ),
              ),
              const SizedBox(height: 20),
              const Legend(),
              const SizedBox(height: 8),
              Text('Нажмите на строку, чтобы выбрать свою очередь.', style: t.bodySmall),
            ],
          ]),
        ),
      ],
    );
  }
}
