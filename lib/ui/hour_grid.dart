import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';
import 'deco.dart';
import 'theme.dart';

/// Переключатель «Сегодня / Завтра» со скользящей золотой плашкой.
class DayTabs extends StatelessWidget {
  const DayTabs({super.key, required this.index, required this.dates, required this.onChanged});
  final int index;
  final List<DateTime> dates;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['Сьогодні', 'Завтра'];
    return SizedBox(
      height: 54,
      child: CustomPaint(
        painter: const _TabsFramePainter(),
        child: Stack(children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            alignment: index == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: .5,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    gradient: Deco.goldGradient,
                    shape: const BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                    shadows: [BoxShadow(color: Deco.gold.withValues(alpha: .35), blurRadius: 18)],
                  ),
                ),
              ),
            ),
          ),
          Row(children: [
            for (var i = 0; i < 2; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: Deco.display(16, weight: 600, color: i == index ? Deco.black : Deco.gold, spacing: 2),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.flash_off, size: 17, color: i == index ? Deco.black : Deco.gold),
                              const SizedBox(width: 8),
                              Text('${labels[i].toUpperCase()}  ${dateShort(dates[i])}'),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _TabsFramePainter extends CustomPainter {
  const _TabsFramePainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(steppedRect(Offset.zero & size, 8), Paint()..color = Deco.ink);
    canvas.drawPath(
        steppedRect((Offset.zero & size).deflate(.75), 8),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Deco.goldDim
          ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Почасовая сетка: 24 ячейки, каждая делится на две половины по 30 минут.
class HourGrid extends StatefulWidget {
  const HourGrid({super.key, required this.slots, this.now});

  /// 48 получасовых слотов.
  final List<Slot> slots;

  /// Если задано — подсвечивается текущий час.
  final DateTime? now;

  @override
  State<HourGrid> createState() => _HourGridState();
}

class _HourGridState extends State<HourGrid> with TickerProviderStateMixin {
  late final _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _enter.value = 1;
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth < 520 ? 6 : (c.maxWidth < 1000 ? 12 : 24);
      const gap = 6.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      final current = widget.now?.hour;
      return Wrap(
        spacing: gap,
        runSpacing: 10,
        children: [
          for (var h = 0; h < 24; h++)
            AnimatedBuilder(
              animation: _enter,
              builder: (context, _) {
                final start = h / 24 * .55;
                final t = Curves.easeOutBack.transform(
                    ((_enter.value - start) / .45).clamp(0.0, 1.0));
                return Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform(
                    alignment: Alignment.topCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .002)
                      ..rotateX((1 - t) * math.pi / 2),
                    child: _HourCell(
                      width: w,
                      hour: h,
                      a: widget.slots[h * 2],
                      b: widget.slots[h * 2 + 1],
                      pulse: h == current ? _pulse : null,
                    ),
                  ),
                );
              },
            ),
        ],
      );
    });
  }
}

class _HourCell extends StatelessWidget {
  const _HourCell({required this.width, required this.hour, required this.a, required this.b, this.pulse});
  final double width;
  final int hour;
  final Slot a, b;
  final Animation<double>? pulse;

  @override
  Widget build(BuildContext context) {
    final label = '${hour.toString().padLeft(2, '0')}–${(hour + 1).toString().padLeft(2, '0')}';
    final narrow = width < 44;
    final now = pulse != null;
    return Semantics(
      label: '$label: ${_describe()}',
      child: SizedBox(
        width: width,
        child: Column(children: [
          FittedBox(
            child: Text(label,
                style: Deco.display(12, weight: now ? 700 : 400, color: now ? Deco.gold : Deco.muted, spacing: .5)),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: narrow ? 40 : 52,
            child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
              if (now)
                FadeTransition(
                  opacity: pulse!,
                  child: DecoratedBox(
                    decoration: BoxDecoration(boxShadow: [
                      BoxShadow(color: Colors.white.withValues(alpha: .55), blurRadius: 14, spreadRadius: 1),
                    ]),
                  ),
                ),
              CustomPaint(
                painter: _CellPainter(a, b, now ? Colors.white : Deco.goldDim, now),
                child: Center(child: _icon(narrow ? 15 : 20)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  String _describe() {
    if (a == b) return SlotStyle.text(a).toLowerCase();
    return 'перші 30 хв — ${SlotStyle.text(a).toLowerCase()}, другі — ${SlotStyle.text(b).toLowerCase()}';
  }

  Widget? _icon(double size) {
    bool dark(Slot s) => s == Slot.off;
    if (a == Slot.off && b == Slot.off) return Icon(Icons.flash_off, size: size, color: Deco.black);
    if (a == Slot.maybe && b == Slot.maybe) return Icon(Icons.question_mark, size: size * .8, color: Deco.black);
    if (dark(a) || dark(b)) {
      return Align(
        alignment: dark(a) ? Alignment.centerLeft : Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: .5,
          child: Icon(Icons.flash_off, size: size * .75, color: Deco.black),
        ),
      );
    }
    return null;
  }
}

class _CellPainter extends CustomPainter {
  _CellPainter(this.a, this.b, this.border, this.current);
  final Slot a, b;
  final Color border;
  final bool current;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final shape = steppedRect(r, 4);
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawRect(r, Paint()..color = const Color(0xFF241A15));
    paintSlot(canvas, Rect.fromLTWH(0, 0, size.width / 2, size.height), a, r);
    paintSlot(canvas, Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height), b, r);
    if (a != b) {
      canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height),
          Paint()..color = Deco.black.withValues(alpha: .6));
    }
    canvas.restore();
    canvas.drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = border
          ..strokeWidth = current ? 2.4 : 1);
  }

  @override
  bool shouldRepaint(_CellPainter old) => old.a != a || old.b != b || old.border != border;
}

/// Заливка половины ячейки по состоянию: золото — нет света, штриховка — возможно.
void paintSlot(Canvas canvas, Rect r, Slot s, [Rect? gradientArea]) {
  switch (s) {
    case Slot.off:
      canvas.drawRect(r, Paint()..color = Deco.gold);
    case Slot.maybe:
      canvas.drawRect(r, Paint()..color = Deco.gold.withValues(alpha: .35));
      final hatch = Paint()
        ..color = Deco.gold
        ..strokeWidth = 2;
      canvas.save();
      canvas.clipRect(r);
      for (var x = r.left - r.height; x < r.right; x += 7) {
        canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
      }
      canvas.restore();
    case Slot.on:
      break;
    case Slot.unknown:
      canvas.drawRect(r, Paint()..color = const Color(0xFF2E241D));
  }
}

/// Компактная полоса из 48 слотов (для списка всех очередей).
class DayStrip extends StatelessWidget {
  const DayStrip({super.key, required this.slots, this.now, this.height = 22, this.highlight = false});
  final List<Slot> slots;
  final DateTime? now;
  final double height;
  final bool highlight;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: CustomPaint(painter: _StripPainter(slots, now, highlight)),
      );
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.slots, this.now, this.highlight);
  final List<Slot> slots;
  final DateTime? now;
  final bool highlight;

  static final _icons = <double, TextPainter>{};

  static TextPainter _icon(double size) => _icons.putIfAbsent(size, () {
        final tp = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(Icons.flash_off.codePoint),
            style: TextStyle(fontFamily: Icons.flash_off.fontFamily, fontSize: size, color: Deco.black),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        return tp;
      });

  @override
  void paint(Canvas canvas, Size size) {
    // 24 отдельные ячейки-часа с зазорами, каждая делится на две половины по 30 минут.
    const gap = 3.0;
    final hours = slots.length ~/ 2;
    final cw = (size.width - gap * (hours - 1)) / hours;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = highlight ? Deco.gold : const Color(0xFF5A4A3C)
      ..strokeWidth = highlight ? 1.4 : 1;
    final iconSize = math.min(size.height * .72, cw * .5);
    for (var hr = 0; hr < hours; hr++) {
      final cell = Rect.fromLTWH(hr * (cw + gap), 0, cw, size.height);
      final a = slots[hr * 2], b = slots[hr * 2 + 1];
      canvas.drawRect(cell, Paint()..color = const Color(0xFF241A15));
      paintSlot(canvas, Rect.fromLTWH(cell.left, 0, cw / 2, size.height), a);
      paintSlot(canvas, Rect.fromLTWH(cell.left + cw / 2, 0, cw / 2, size.height), b);
      if (a != b) {
        canvas.drawLine(Offset(cell.center.dx, 0), Offset(cell.center.dx, size.height), Paint()..color = Deco.black);
      }
      canvas.drawRect(cell.deflate(.5), border);
      if (cw >= 22 && (a == Slot.off || b == Slot.off)) {
        final tp = _icon(iconSize);
        final cx = a == Slot.off && b == Slot.off
            ? cell.center.dx
            : (a == Slot.off ? cell.left + cw / 4 : cell.left + cw * 3 / 4);
        tp.paint(canvas, Offset(cx - tp.width / 2, (size.height - tp.height) / 2));
      }
    }
    final n = now;
    if (n != null) {
      final m = n.hour * 60 + n.minute;
      final x = (m ~/ 60) * (cw + gap) + (m % 60) / 60 * cw;
      canvas.drawLine(Offset(x, -4), Offset(x, size.height + 4), Paint()
        ..color = const Color(0xFFFF5A4E)
        ..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.slots != slots || old.now != now || old.highlight != highlight;
}

class Legend extends StatelessWidget {
  const Legend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(Slot a, Slot b, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 22, height: 22, child: CustomPaint(painter: _CellPainter(a, b, Deco.goldDim, false))),
          const SizedBox(width: 8),
          Text(t, style: const TextStyle(fontSize: 13, color: Deco.muted)),
        ]);
    return Wrap(spacing: 18, runSpacing: 10, children: [
      item(Slot.on, Slot.on, 'Світло є'),
      item(Slot.off, Slot.off, 'Світла немає'),
      item(Slot.off, Slot.on, 'Немає перші 30 хв'),
      item(Slot.on, Slot.off, 'Немає другі 30 хв'),
      item(Slot.maybe, Slot.maybe, 'Можливо'),
    ]);
  }
}
