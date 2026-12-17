import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'interior.dart';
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
                const RepaintBoundary(child: CustomPaint(painter: WallpaperPainter())),
                // Огромная ковровая розетка медленно вращается и «дышит» — психоделика на стене.
                layer(ScaleTransition(
                  scale: Tween(begin: .95, end: 1.08).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut)),
                  child: RotationTransition(
                    turns: _spin,
                    child: RepaintBoundary(
                      child: CustomPaint(size: Size.square(d), painter: const RosettePainter(opacity: .16)),
                    ),
                  ),
                )),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -.4),
                      radius: 1.1,
                      colors: [Color(0x00000000), Color(0xC0000000)],
                    ),
                  ),
                ),
              ]),
            );
          }),
        ),
        widget.child,
      ]);
}

/// Вращающаяся ковровая розетка за медальоном.
/// Розетка рисуется один раз в отдельный слой, а вращает их компоновщик — без перерисовки каждый кадр.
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
        final d = math.min(c.maxWidth, c.maxHeight);
        return ClipRect(
          child: OverflowBox(
            minWidth: d,
            maxWidth: d,
            minHeight: d,
            maxHeight: d,
            child: RotationTransition(
              turns: _c,
              child: RepaintBoundary(
                child: CustomPaint(size: Size.square(d), painter: const RosettePainter(opacity: .55)),
              ),
            ),
          ),
        );
      });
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
              colors: const [Deco.gold, Deco.lime, Color(0xFFE07A5F), Color(0xFF8FC1AE), Deco.gold],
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
