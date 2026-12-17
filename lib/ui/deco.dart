import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Отключает бесконечные анимации (для тестов и режима «уменьшить движение»).
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Психоделический фон: медленно вращающаяся радужная спираль и «дышащие» кольца.
/// Каждый слой рисуется один раз; анимируются только поворот и масштаб (работа компоновщика, 60 кадров/с).
class DecoBackground extends StatefulWidget {
  const DecoBackground({super.key, required this.child});
  final Widget child;

  @override
  State<DecoBackground> createState() => _DecoBackgroundState();
}

class _DecoBackgroundState extends State<DecoBackground> with TickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 70));
  late final _breath = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _spin.stop();
      _breath.stop();
    } else {
      if (!_spin.isAnimating) _spin.repeat();
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(
          child: LayoutBuilder(builder: (context, c) {
            final d = math.sqrt(c.maxWidth * c.maxWidth + c.maxHeight * c.maxHeight) * 1.1;
            Widget layer(Widget child) => OverflowBox(minWidth: d, maxWidth: d, minHeight: d, maxHeight: d, child: child);
            return ClipRect(
              child: Stack(fit: StackFit.expand, children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -.5),
                      radius: 1.3,
                      colors: [Color(0xFF1E0B3A), Deco.black],
                    ),
                  ),
                ),
                layer(RotationTransition(
                  turns: _spin,
                  child: RepaintBoundary(child: CustomPaint(size: Size.square(d), painter: const _SpiralPainter())),
                )),
                layer(ScaleTransition(
                  scale: Tween(begin: .92, end: 1.12).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut)),
                  child: RepaintBoundary(child: CustomPaint(size: Size.square(d), painter: const _RingsPainter())),
                )),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(radius: 1.0, colors: [Color(0x00000000), Color(0x99000000)]),
                  ),
                ),
              ]),
            );
          }),
        ),
        widget.child,
      ]);
}

class _SpiralPainter extends CustomPainter {
  const _SpiralPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [for (final x in Deco.rainbow) x.withValues(alpha: .16)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    // Шесть рукавов логарифмической спирали.
    for (var arm = 0; arm < 6; arm++) {
      final path = Path();
      final base = arm * math.pi / 3;
      const steps = 90;
      final outer = <Offset>[], inner = <Offset>[];
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final rad = r * t;
        final ang = base + t * 4.2;
        final w = .22 * t + .02;
        outer.add(c + Offset(math.cos(ang - w), math.sin(ang - w)) * rad);
        inner.add(c + Offset(math.cos(ang + w), math.sin(ang + w)) * rad);
      }
      path.moveTo(c.dx, c.dy);
      for (final p in outer) {
        path.lineTo(p.dx, p.dy);
      }
      for (final p in inner.reversed) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final colors = [Deco.gold, Deco.cyan, Deco.goldDeep, Deco.lime];
    for (var i = 1; i < 26; i++) {
      canvas.drawCircle(
        c,
        i * size.width / 52,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors[i % colors.length].withValues(alpha: .07),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Вращающиеся лучи солнца за медальоном.
/// Лучи рисуются один раз в отдельный слой, а вращает их компоновщик — без перерисовки каждый кадр.
class Sunburst extends StatefulWidget {
  const Sunburst({super.key, required this.color, this.rays = 36});
  final Color color;
  final int rays;

  @override
  State<Sunburst> createState() => _SunburstState();
}

class _SunburstState extends State<Sunburst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 80));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final d = math.sqrt(c.maxWidth * c.maxWidth + c.maxHeight * c.maxHeight);
        return ClipRect(
          child: OverflowBox(
            minWidth: d,
            maxWidth: d,
            minHeight: d,
            maxHeight: d,
            child: RotationTransition(
              turns: _c,
              child: RepaintBoundary(
                child: CustomPaint(size: Size.square(d), painter: _SunburstPainter(widget.color, widget.rays)),
              ),
            ),
          ),
        );
      });
}

class _SunburstPainter extends CustomPainter {
  _SunburstPainter(this.color, this.rays);
  final Color color;
  final int rays;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final p = Paint()
      ..isAntiAlias = true
      ..shader = SweepGradient(colors: [for (final x in Deco.rainbow) x.withValues(alpha: .5)])
          .createShader(Rect.fromCircle(center: c, radius: r));
    final w = math.pi / rays * .55;
    final path = Path();
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays;
      path
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - w) * r, c.dy + math.sin(a - w) * r)
        ..lineTo(c.dx + math.cos(a + w) * r, c.dy + math.sin(a + w) * r)
        ..close();
    }
    canvas.drawPath(path, p);
    // Затемнение к краям, чтобы лучи «исходили» из центра.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0x00000000), Color(0xCC07030F)], stops: [.1, .8])
            .createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_SunburstPainter old) => old.color != color || old.rays != rays;
}

/// Рамка со ступенчатыми углами и двойной линией.
class DecoFrame extends StatelessWidget {
  const DecoFrame({
    super.key,
    required this.child,
    this.color = Deco.gold,
    this.fill,
    this.padding = const EdgeInsets.all(20),
    this.step = 10,
  });

  final Widget child;
  final Color color;
  final Color? fill;
  final EdgeInsets padding;
  final double step;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _FramePainter(color, fill, step),
        child: Padding(padding: padding, child: child),
      );
}

Path steppedRect(Rect r, double s) => Path()
  ..moveTo(r.left + s, r.top)
  ..lineTo(r.right - s, r.top)
  ..lineTo(r.right - s, r.top + s)
  ..lineTo(r.right, r.top + s)
  ..lineTo(r.right, r.bottom - s)
  ..lineTo(r.right - s, r.bottom - s)
  ..lineTo(r.right - s, r.bottom)
  ..lineTo(r.left + s, r.bottom)
  ..lineTo(r.left + s, r.bottom - s)
  ..lineTo(r.left, r.bottom - s)
  ..lineTo(r.left, r.top + s)
  ..lineTo(r.left + s, r.top + s)
  ..close();

class _FramePainter extends CustomPainter {
  _FramePainter(this.color, this.fill, this.step);
  final Color color;
  final Color? fill;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Offset.zero & size;
    if (fill != null) canvas.drawPath(steppedRect(outer, step), Paint()..color = fill!);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = 1.6;
    canvas.drawPath(steppedRect(outer.deflate(1), step), line);
    canvas.drawPath(steppedRect(outer.deflate(5), step), line..strokeWidth = .8);
    // Ромбы в серединах сторон.
    final d = Paint()..color = color;
    for (final o in [
      Offset(size.width / 2, 1),
      Offset(size.width / 2, size.height - 1),
    ]) {
      canvas.drawPath(diamond(o, 5), d);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color || old.fill != fill;
}

Path diamond(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy - r)
  ..lineTo(c.dx + r, c.dy)
  ..lineTo(c.dx, c.dy + r)
  ..lineTo(c.dx - r, c.dy)
  ..close();

/// Заголовок раздела: линия — ромб — ТЕКСТ — ромб — линия.
class DecoHeading extends StatelessWidget {
  const DecoHeading(this.text, {super.key, this.size = 20});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget line(bool right) => Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: right ? [Deco.gold, Colors.transparent] : [Colors.transparent, Deco.gold]),
            ),
          ),
        );
    Widget dia() => const SizedBox(width: 10, height: 10, child: CustomPaint(painter: _DiamondPainter()));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        line(false),
        const SizedBox(width: 8),
        dia(),
        const SizedBox(width: 12),
        Flexible(
          flex: 12,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text.toUpperCase(), maxLines: 1, style: Deco.psy(size * 1.15, spacing: 2)),
          ),
        ),
        const SizedBox(width: 12),
        dia(),
        const SizedBox(width: 8),
        line(true),
      ]),
    );
  }
}

class _DiamondPainter extends CustomPainter {
  const _DiamondPainter();
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(diamond(size.center(Offset.zero), size.width / 2), Paint()..color = Deco.gold);
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Появление снизу с задержкой — для каскадных анимаций.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.delay = 0, this.offset = 24});
  final Widget child;

  /// Задержка в долях общей длительности (0…1).
  final double delay;
  final double offset;

  @override
  Widget build(BuildContext context) {
    final d = delay.clamp(0.0, .8);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: (700 / (1 - d)).round()),
      curve: Interval(d, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * offset), child: child),
      ),
      child: child,
    );
  }
}

/// Золотой «блик», пробегающий по тексту.
class GoldShimmer extends StatefulWidget {
  const GoldShimmer({super.key, required this.child});
  final Widget child;

  @override
  State<GoldShimmer> createState() => _GoldShimmerState();
}

class _GoldShimmerState extends State<GoldShimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = .5;
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final x = -1.5 + _c.value * 4;
          return ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => LinearGradient(
              begin: Alignment(x - 1, -.3),
              end: Alignment(x + 1, .3),
              colors: const [Deco.gold, Deco.goldDeep, Deco.cyan, Deco.lime, Deco.gold],
              stops: const [0, .3, .5, .7, 1],
            ).createShader(r),
            child: child,
          );
        },
        child: widget.child,
      ));
}

/// Узкая колонка по центру, чтобы на широком экране не растягивать контент.
class Narrow extends StatelessWidget {
  const Narrow({super.key, required this.child, this.maxWidth = 760});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}
