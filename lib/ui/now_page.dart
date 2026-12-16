import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';
import '../services/app_state.dart';
import 'widgets.dart';

class NowPage extends StatelessWidget {
  const NowPage({super.key, required this.state, required this.openSettings});
  final AppState state;
  final VoidCallback openSettings;

  @override
  Widget build(BuildContext context) {
    final group = state.settings.group;
    final schedule = state.schedule;
    final now = state.now;
    final t = Theme.of(context).textTheme;

    final children = <Widget>[
      Row(children: [
        Expanded(child: Text(state.region.name, style: t.titleMedium)),
        if (state.loading)
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        else
          IconButton(onPressed: state.refresh, icon: const Icon(Icons.refresh), tooltip: 'Обновить'),
      ]),
      if (state.error != null) _Notice(text: state.error!, icon: Icons.wifi_off),
    ];

    if (group == null) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Column(children: [
          const Icon(Icons.lightbulb_outline, size: 64),
          const SizedBox(height: 16),
          Text('Выберите свою очередь', style: t.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('Укажите адрес или номер очереди, чтобы видеть, когда будет свет.',
              style: t.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(onPressed: openSettings, child: const Text('Выбрать')),
        ]),
      ));
    } else if (schedule == null) {
      children.add(const Padding(
        padding: EdgeInsets.only(top: 64),
        child: Center(child: CircularProgressIndicator()),
      ));
    } else {
      children.addAll(_content(context, schedule, group, now));
    }

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [Narrow(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))],
      ),
    );
  }

  List<Widget> _content(BuildContext context, Schedule s, String group, DateTime now) {
    final t = Theme.of(context).textTheme;
    final slot = s.slotAt(group, now);
    final changes = s.changes(group, now);
    final next = changes.isEmpty ? null : changes.first;
    final color = SlotColors.of(context, slot);
    final onColor = slot == Slot.on || slot == Slot.maybe ? Colors.black : Colors.white;

    String sub;
    if (next == null) {
      sub = slot == Slot.unknown ? 'График ещё не опубликован' : 'Без изменений в ближайшие 48 часов';
    } else {
      final left = next.at.difference(now);
      final dur = left.inHours > 0 ? '${left.inHours} ч ${left.inMinutes % 60} мин' : '${left.inMinutes} мин';
      final when = next.at.day == now.day ? hm(next.at) : 'завтра в ${hm(next.at)}';
      sub = switch (next.to) {
        Slot.on => 'Включат $when · через $dur',
        Slot.off => 'Отключат $when · через $dur',
        Slot.maybe => 'Возможно отключение $when · через $dur',
        Slot.unknown => '',
      };
    }

    final house = state.house;
    final days = [now, now.add(const Duration(days: 1))]
        .map(s.dayFor)
        .whereType<DaySchedule>()
        .toList();

    return [
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(slot == Slot.off ? Icons.power_off : Icons.bolt, color: onColor),
            const SizedBox(width: 8),
            Text('Очередь ${Schedule.label(group)}', style: t.labelLarge?.copyWith(color: onColor)),
          ]),
          const SizedBox(height: 16),
          Text(SlotColors.text(slot), style: t.headlineMedium?.copyWith(color: onColor, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(sub, style: t.bodyLarge?.copyWith(color: onColor)),
        ]),
      ),
      if (house != null && house.hasOutage)
        _Notice(
          icon: Icons.warning_amber,
          text: '${house.outageType ?? 'Отключение'} по вашему адресу: с ${house.outageStart}'
              '${house.outageEnd != null ? ' до ${house.outageEnd}' : ''}',
        ),
      for (final d in days) ...[
        const SizedBox(height: 28),
        Row(children: [
          Expanded(child: Text(dayTitle(d.date, now), style: t.titleSmall)),
          if (d.isPlan) Text('план', style: t.labelSmall),
        ]),
        const SizedBox(height: 10),
        DayBar(slots: d.groups[group] ?? List.filled(48, Slot.unknown), now: d.date.day == now.day ? now : null),
        const SizedBox(height: 10),
        ..._spans(context, d, group),
      ],
      const SizedBox(height: 24),
      const Legend(),
      const SizedBox(height: 12),
      Text(
        [
          if (s.updated != null) 'ДТЭК обновил: ${s.updated}',
          if (state.lastFetch != null) 'Проверено: ${hm(state.lastFetch!)}',
        ].join(' · '),
        style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ];
  }

  List<Widget> _spans(BuildContext context, DaySchedule d, String group) {
    final off = d.spans(group).where((s) => s.slot == Slot.off || s.slot == Slot.maybe).toList();
    final t = Theme.of(context).textTheme;
    if (off.isEmpty) {
      return [Text(d.groups.containsKey(group) ? 'Отключений нет' : 'Нет данных', style: t.bodyMedium)];
    }
    return [
      for (final s in off)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: SlotColors.of(context, s.slot), shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Text('${hm(s.start)} – ${endHm(s.end)}', style: t.bodyLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(width: 8),
            Flexible(child: Text(s.slot == Slot.off ? 'нет света' : 'возможно', style: t.bodyMedium, overflow: TextOverflow.ellipsis)),
          ]),
        ),
    ];
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.icon});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(icon, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ]),
    );
  }
}
