import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';
import '../services/app_state.dart';
import 'blackout_scene.dart';
import 'deco.dart';
import 'hour_grid.dart';
import 'interior.dart';
import 'theme.dart';

class NowPage extends StatefulWidget {
  const NowPage({super.key, required this.state, required this.openSettings});
  final AppState state;
  final VoidCallback openSettings;

  @override
  State<NowPage> createState() => _NowPageState();
}

class _NowPageState extends State<NowPage> {
  int _day = 0;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final group = state.settings.group;
    final schedule = state.schedule;
    final now = state.now;

    final children = <Widget>[
      PageHeader(state: state),
      if (state.error != null) Notice(text: state.error!, icon: Icons.shield_outlined),
    ];

    if (group == null) {
      children.add(Reveal(
        child: Padding(
          padding: const EdgeInsets.only(top: 36),
          child: DecoFrame(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 32),
            child: Column(children: [
              const Icon(Icons.lightbulb_outline, size: 64, color: Deco.gold),
              const SizedBox(height: 18),
              Text('ОБЕРІТЬ ЧЕРГУ', style: Deco.psy(30), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              const Text('Вкажіть адресу або номер черги, щоб бачити, коли буде світло.',
                  textAlign: TextAlign.center, style: TextStyle(color: Deco.muted)),
              const SizedBox(height: 26),
              FilledButton(onPressed: widget.openSettings, child: const Text('ОБРАТИ')),
            ]),
          ),
        ),
      ));
    } else if (schedule == null) {
      children.add(const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Center(child: CircularProgressIndicator()),
      ));
    } else {
      children.addAll(_content(schedule, group, now));
    }

    return RefreshIndicator(
      color: Deco.black,
      backgroundColor: Deco.gold,
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [Narrow(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))],
      ),
    );
  }

  List<Widget> _content(Schedule s, String group, DateTime now) {
    final dates = [now, now.add(const Duration(days: 1))];
    final day = s.dayFor(dates[_day]);
    return [
      const SizedBox(height: 12),
      Reveal(child: StatusMedallion(schedule: s, group: group, now: now, voice: state.settings.outageVoice)),
      if (s.attention != null) Reveal(delay: .2, child: Notice(text: s.attention!, icon: Icons.campaign_outlined)),
      if (state.house case final h? when h.hasOutage)
        Notice(
          icon: Icons.warning_amber,
          text: '${h.outageType ?? 'Відключення'} по вашему адресу: с ${h.outageStart}'
              '${h.outageEnd != null ? ' до ${h.outageEnd}' : ''}',
        ),
      const SizedBox(height: 18),
      const Reveal(delay: .3, child: DecoHeading('Графік відключень')),
      Reveal(
        delay: .35,
        child: DayTabs(index: _day, dates: dates, onChanged: (i) => setState(() => _day = i)),
      ),
      const SizedBox(height: 14),
      Row(children: [
        const Icon(Icons.info_outline, size: 16, color: Deco.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            [
              if (day != null) dateLong(day.date),
              if (day?.isPlan ?? false) 'попередній план',
              if (s.updated != null) 'оновлено ${s.updated}',
            ].join(' · '),
            style: const TextStyle(fontSize: 13, color: Deco.muted),
          ),
        ),
      ]),
      const SizedBox(height: 16),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: day == null
            ? const Padding(
                key: ValueKey('none'),
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text('ДТЕК ще не опублікував графік на цей день',
                      textAlign: TextAlign.center, style: TextStyle(color: Deco.muted)),
                ),
              )
            : Column(
                key: ValueKey('$_day-${day.date}-${s.updated}'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HourGrid(
                    slots: day.groups[group] ?? List.filled(48, Slot.unknown),
                    now: _day == 0 ? now : null,
                  ),
                  const SizedBox(height: 22),
                  ..._spans(day, group),
                ],
              ),
      ),
      const SizedBox(height: 22),
      const Legend(),
      const SizedBox(height: 18),
      if (state.lastFetch != null)
        Text(
          'Перевірено о ${hm(state.lastFetch!)}'
          '${s.source == 'mirror' ? ' · дані ДТЕК через відкрите дзеркало' : ' · сайт ДТЕК'}',
          style: const TextStyle(fontSize: 12, color: Deco.muted),
        ),
    ];
  }

  List<Widget> _spans(DaySchedule d, String group) {
    final off = d.spans(group).where((s) => s.slot == Slot.off || s.slot == Slot.maybe).toList();
    if (off.isEmpty) {
      return [
        Center(
          child: Text(d.groups.containsKey(group) ? 'ВІДКЛЮЧЕНЬ НЕМАЄ' : 'НЕМАЄ ДАНИХ',
              style: Deco.display(18, weight: 400, spacing: 4)),
        ),
      ];
    }
    return [
      for (final (i, s) in off.indexed)
        Reveal(
          delay: .4 + i * .06,
          offset: 12,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Deco.ink,
              border: Border(left: BorderSide(color: s.slot == Slot.off ? Deco.gold : Deco.goldDim, width: 4)),
            ),
            child: Row(children: [
              Icon(s.slot == Slot.off ? Icons.flash_off : Icons.help_outline, color: Deco.gold, size: 20),
              const SizedBox(width: 14),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('${hm(s.start)} — ${endHm(s.end)}',
                      style: Deco.display(22, weight: 500, color: Deco.cream, spacing: 1.5)),
                ),
              ),
              const SizedBox(width: 8),
              Text(_duration(s.end.difference(s.start)),
                  style: const TextStyle(color: Deco.muted, fontSize: 13)),
            ]),
          ),
        ),
    ];
  }

  static String _duration(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60;
    return [if (h > 0) '$h год', if (m > 0) '$m хв'].join(' ');
  }
}

/// Логотип, регион и кнопка обновления.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.state, this.title});
  final AppState state;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!wide) GoldShimmer(child: Text('LIGHT FOREVER', style: Deco.logo(24))),
            if (title != null && wide) Text(title!.toUpperCase(), style: Deco.psy(30, spacing: 2)),
            const SizedBox(height: 2),
            Text((title != null && !wide ? title! : state.region.name).toUpperCase(),
                style: Deco.ornament(14, color: Deco.muted)),
          ]),
        ),
        RefreshButton(loading: state.loading, onPressed: state.refresh),
      ]),
    );
  }
}

class RefreshButton extends StatefulWidget {
  const RefreshButton({super.key, required this.loading, required this.onPressed});
  final bool loading;
  final VoidCallback onPressed;

  @override
  State<RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<RefreshButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didUpdateWidget(RefreshButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    if (widget.loading && !reduceMotion(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Оновити',
        child: InkWell(
          onTap: widget.loading ? null : widget.onPressed,
          customBorder: const BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
          child: Container(
            width: 46,
            height: 46,
            decoration: const ShapeDecoration(
              shape: BeveledRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
                side: BorderSide(color: Deco.goldDim),
              ),
            ),
            child: RotationTransition(turns: _c, child: const Icon(Icons.autorenew, color: Deco.gold)),
          ),
        ),
      );
}

/// Главный медальон: состояние прямо сейчас и обратный отсчёт.
class StatusMedallion extends StatefulWidget {
  const StatusMedallion({
    super.key,
    required this.schedule,
    required this.group,
    required this.now,
    this.voice = true,
  });
  final Schedule schedule;
  final String group;
  final DateTime now;

  /// Включать голос «зараз баба включе резервне живлення», когда свет пропадает.
  final bool voice;

  @override
  State<StatusMedallion> createState() => _StatusMedallionState();
}

class _StatusMedallionState extends State<StatusMedallion> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _glow.value = .5;
      _glow.stop();
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  int _clipEpoch = 0;
  DateTime? _announcedUntil;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Прогрев заранее, чтобы при отключении видео и звук пошли без задержки.
      BabaClip.warmUp(context).catchError((_) {});
      BabaVoice.warmUp();
      _maybeAnnounce();
    });
  }

  @override
  void didUpdateWidget(StatusMedallion old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAnnounce());
  }

  /// Один раз на каждое отключение: видео с начала и голос.
  void _maybeAnnounce() {
    if (!mounted) return;
    final s = widget.schedule;
    if (s.slotAt(widget.group, widget.now) != Slot.off) {
      _announcedUntil = null;
      return;
    }
    final ch = s.changes(widget.group, widget.now);
    final until = ch.isEmpty ? DateTime(9999) : ch.first.at;
    if (_announcedUntil == until) return;
    _announcedUntil = until;
    _replay(voice: widget.voice);
  }

  /// Видео и голос стартуют вместе с начала.
  void _replay({bool voice = true}) {
    // Первый показ берёт прогретый клип (он и так на первом кадре); повторы — с начала.
    if (_clipEpoch > 0) BabaClip.rewind(context);
    setState(() => _clipEpoch++);
    if (voice) BabaVoice.play();
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.schedule, now = widget.now, group = widget.group;
    final slot = s.slotAt(group, now);
    final changes = s.changes(group, now);
    final next = changes.isEmpty ? null : changes.first;
    final dark = slot == Slot.off; // при отключении — тёмная ночная сцена
    const fg = Deco.gold;

    String sub;
    String? count;
    if (next == null) {
      sub = slot == Slot.unknown ? 'Графік ще не опубліковано' : 'Без змін найближчі 48 годин';
    } else {
      final left = next.at.difference(now);
      count = left.inHours > 0
          ? '${left.inHours}:${(left.inMinutes % 60).toString().padLeft(2, '0')}'
          : '${left.inMinutes} хв';
      final when = next.at.day == now.day ? 'о ${hm(next.at)}' : 'завтра о ${hm(next.at)}';
      sub = switch (next.to) {
        Slot.on => 'Увімкнуть $when',
        Slot.off => 'Вимкнуть $when',
        Slot.maybe => 'Можливе відключення $when',
        Slot.unknown => '',
      };
    }

    final glowColor = slot == Slot.maybe ? Deco.goldDeep : Deco.gold;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      decoration: ShapeDecoration(
        color: dark ? const Color(0xFF050507) : Deco.ink,
        shape: const BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
        shadows: [BoxShadow(color: Deco.gold.withValues(alpha: dark ? .06 : .18), blurRadius: 40, spreadRadius: -6)],
      ),
      child: ClipPath(
        clipper: const ShapeBorderClipper(
            shape: BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22)))),
        child: Stack(children: [
          // Ковёр на стене; когда света нет — комната погружается в темноту.
          Positioned.fill(
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: dark ? 1 : 0),
                duration: const Duration(milliseconds: 800),
                builder: (context, v, _) => CustomPaint(painter: CarpetPainter(dim: v)),
              ),
            ),
          ),
          if (!dark)
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: Center(child: SizedBox.square(dimension: 250, child: Sunburst(color: glowColor))),
            ),
          DecoFrame(
            color: dark ? Deco.goldDim : Deco.gold,
            step: 14,
            padding: EdgeInsets.fromLTRB(dark ? 10 : 24, 30, dark ? 10 : 24, 30),
            child: Column(children: [
              Text('ЧЕРГА ${Schedule.label(group)}', style: Deco.ornament(18, color: fg, spacing: 6)),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 600),
                transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
                child: dark
                    ? Column(key: const ValueKey('dark'), children: [
                        BabaClip(epoch: _clipEpoch, onTap: _replay),
                        const SizedBox(height: 6),
                        const BlackoutScene(),
                      ])
                    : _Lamp(key: ValueKey(slot), slot: slot, glow: _glow),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: GoldShimmer(
                  key: ValueKey(slot),
                  child: Text(
                    SlotStyle.text(slot).toUpperCase(),
                    textAlign: TextAlign.center,
                    style: Deco.psy(46, color: fg, spacing: 2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _Rule(color: fg),
              const SizedBox(height: 14),
              Text(sub.toUpperCase(),
                  textAlign: TextAlign.center, style: Deco.display(16, weight: 400, color: fg, spacing: 2.5)),
              if (count != null) ...[
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (c, a) => SlideTransition(
                    position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(a),
                    child: FadeTransition(opacity: a, child: c),
                  ),
                  child: Text('через $count',
                      key: ValueKey(count), style: Deco.display(30, weight: 300, color: fg, spacing: 2)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Лампа со свечением: свечение — статичный слой, анимируются только прозрачность и масштаб.
class _Lamp extends StatelessWidget {
  const _Lamp({super.key, required this.slot, required this.glow});
  final Slot slot;
  final Animation<double> glow;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: glow, curve: Curves.easeInOut);
    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(alignment: Alignment.center, children: [
        FadeTransition(
          opacity: Tween(begin: .35, end: 1.0).animate(curved),
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Deco.gold.withValues(alpha: .7), blurRadius: 40, spreadRadius: 8)],
            ),
          ),
        ),
        ScaleTransition(
          scale: Tween(begin: .95, end: 1.03).animate(curved),
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Deco.black,
              border: Border.all(color: Deco.gold, width: 2),
            ),
            child: Icon(
              switch (slot) {
                Slot.on => Icons.lightbulb,
                Slot.maybe => Icons.flash_auto,
                _ => Icons.help_outline,
              },
              size: 58,
              color: Deco.gold,
            ),
          ),
        ),
      ]),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 60, height: 1, color: color),
        const SizedBox(width: 8),
        Transform.rotate(angle: .785, child: Container(width: 7, height: 7, color: color)),
        const SizedBox(width: 6),
        Transform.rotate(angle: .785, child: Container(width: 9, height: 9, color: color)),
        const SizedBox(width: 6),
        Transform.rotate(angle: .785, child: Container(width: 7, height: 7, color: color)),
        const SizedBox(width: 8),
        Container(width: 60, height: 1, color: color),
      ]);
}

class Notice extends StatelessWidget {
  const Notice({super.key, required this.text, required this.icon});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Deco.ink,
          border: Border.all(color: Deco.goldDim),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: Deco.gold),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(color: Deco.cream, height: 1.35))),
        ]),
      );
}
