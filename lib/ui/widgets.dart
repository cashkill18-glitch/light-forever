import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';

class SlotColors {
  static const on = Color(0xFF34C759);
  static const maybe = Color(0xFFFFB020);

  static Color of(BuildContext context, Slot s) => switch (s) {
        Slot.on => on,
        Slot.off => Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF55565A)
            : const Color(0xFF2C2C2E),
        Slot.maybe => maybe,
        Slot.unknown => Theme.of(context).colorScheme.surfaceContainerHighest,
      };

  static String text(Slot s) => switch (s) {
        Slot.on => 'Свет есть',
        Slot.off => 'Света нет',
        Slot.maybe => 'Возможно отключение',
        Slot.unknown => 'Нет данных',
      };
}

String hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String endHm(DateTime t) => t.hour == 0 && t.minute == 0 ? '24:00' : hm(t);

const _weekdays = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'];
const _months = ['янв', 'фев', 'мар', 'апр', 'мая', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];

String dayTitle(DateTime d, DateTime today) {
  final t = DateTime(today.year, today.month, today.day);
  final diff = DateTime(d.year, d.month, d.day).difference(t).inDays;
  final base = '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
  return switch (diff) {
    0 => 'Сегодня · $base',
    1 => 'Завтра · $base',
    -1 => 'Вчера · $base',
    _ => base,
  };
}

/// Полоса из 48 получасовых ячеек с отметкой текущего времени.
class DayBar extends StatelessWidget {
  const DayBar({super.key, required this.slots, this.now, this.height = 28, this.showHours = true});

  final List<Slot> slots;
  final DateTime? now;
  final double height;
  final bool showHours;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth / slots.length;
          return SizedBox(
            height: height,
            child: Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Row(children: [
                  for (var i = 0; i < slots.length; i++)
                    Container(
                      width: w,
                      decoration: BoxDecoration(
                        color: SlotColors.of(context, slots[i]),
                        border: i.isOdd && i < slots.length - 1
                            ? Border(right: BorderSide(color: Theme.of(context).colorScheme.surface, width: 1))
                            : null,
                      ),
                    ),
                ]),
              ),
              if (now != null)
                Positioned(
                  left: ((now!.hour * 60 + now!.minute) / 1440 * c.maxWidth - 1).clamp(0, c.maxWidth - 2),
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: Theme.of(context).colorScheme.primary),
                ),
            ]),
          );
        }),
        if (showHours) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final h in [0, 6, 12, 18, 24])
                Text('$h'.padLeft(2, '0'), style: TextStyle(fontSize: 11, color: muted)),
            ],
          ),
        ],
      ],
    );
  }
}

class Legend extends StatelessWidget {
  const Legend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(Slot s, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: SlotColors.of(context, s), borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 6),
          Text(t, style: Theme.of(context).textTheme.bodySmall),
        ]);
    return Wrap(spacing: 16, runSpacing: 8, children: [
      item(Slot.on, 'есть свет'),
      item(Slot.off, 'нет света'),
      item(Slot.maybe, 'возможно'),
    ]);
  }
}

/// Узкая колонка по центру, чтобы на широком экране Windows не растягивать контент.
class Narrow extends StatelessWidget {
  const Narrow({super.key, required this.child, this.maxWidth = 720});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}
