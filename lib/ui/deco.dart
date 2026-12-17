import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Отключает бесконечные анимации (для тестов и режима «уменьшить движение»).
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Фон: веера в углах, лучи и тонкая решётка ромбов — статичный, рисуется один раз.
class DecoBackground extends StatelessWidget {
  const DecoBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _BackgroundPainter()))),
        child,
      ]);
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.6),
          radius: 1.2,
          colors: [Color(0xFF1C1810), Deco.black],
        ).createShader(Offset.zero & size),
    );

    // Решётка ромбов.
    final lattice = Paint()
      ..color = const Color(0x0FFFD21F)
      ..strokeWidth = 1;
    const step = 46.0;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), lattice);
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), lattice);
    }

    // Веера в углах.
    void fan(Offset c, double start, double r) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x40FFD21F)
        ..strokeWidth = 1.2;
      for (var i = 1; i <= 6; i++) {
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * i / 6), start, math.pi / 2, false, arc);
      }
      final ray = Paint()
        ..color = const Color(0x2EFFD21F)
        ..strokeWidth = 1;
      for (var i = 0; i <= 12; i++) {
        final a = start + math.pi / 2 * i / 12;
        canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r, ray);
      }
    }

    final r = math.min(size.shortestSide * .55, 260.0);
    fan(Offset.zero, 0, r);
    fan(Offset(size.width, size.height), math.pi, r);
    fan(Offset(size.width, 0), math.pi / 2, r * .6);
    fan(Offset(0, size.height), -math.pi / 2, r * .6);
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
      ..shader = RadialGradient(colors: [color.withValues(alpha: .55), color.withValues(alpha: .05)])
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
            child: Text(text.toUpperCase(), maxLines: 1, style: Deco.display(size, weight: 500, spacing: 4)),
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
              colors: const [Deco.goldDeep, Deco.gold, Color(0xFFFFF6CC), Deco.gold, Deco.goldDeep],
              stops: const [0, .4, .5, .6, 1],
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
