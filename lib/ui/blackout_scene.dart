import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'deco.dart';
import 'theme.dart';

/// Тёмная сцена «света нет»: человечек бежит с фонариком и пауэрбанком.
/// Всё рисуется векторно одним CustomPainter в собственном слое — дёшево для 60 кадров/с.
class BlackoutScene extends StatefulWidget {
  const BlackoutScene({super.key, this.height = 170});
  final double height;

  @override
  State<BlackoutScene> createState() => _BlackoutSceneState();
}

class _BlackoutSceneState extends State<BlackoutScene> with SingleTickerProviderStateMixin {
  // Один «тик» = 4 шага; остальные ритмы (мигание, звёзды) выводятся из него.
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = .1;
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
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(painter: _ScenePainter(_c)),
        ),
      );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  static final _stars = List.generate(26, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble() * .55, r.nextDouble(), 0.8 + r.nextDouble() * 1.6);
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final w = size.width, h = size.height;
    final ground = h - 18;

    // Звёзды мерцают.
    final star = Paint();
    for (final (x, y, ph, r) in _stars) {
      final a = .25 + .75 * (.5 + .5 * math.sin((t * 2 + ph) * 2 * math.pi));
      star.color = Deco.cream.withValues(alpha: a * .8);
      canvas.drawCircle(Offset(x * w, 6 + y * (ground - 40)), r * .8, star);
    }

    // Земля и бегущие штрихи (движутся влево — фигура «бежит» вправо).
    final line = Paint()
      ..color = Deco.goldDim
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, ground), Offset(w, ground), line);
    final dash = Paint()
      ..color = Deco.goldDim.withValues(alpha: .7)
      ..strokeWidth = 2;
    const gap = 46.0;
    final shift = (t * 4 * gap * 2) % gap;
    for (var x = -shift; x < w; x += gap) {
      canvas.drawLine(Offset(x, ground + 7), Offset(x + 16, ground + 7), dash);
    }

    // Фаза шага: 4 полных цикла за тик.
    final a = t * 4 * 2 * math.pi;
    final s = h / 170; // масштаб фигуры
    final cx = w * .42;
    final bob = -math.cos(2 * a).abs() * 4 * s;
    final hip = Offset(cx, ground - 46 * s + bob);
    const lean = .22;
    final neck = hip + Offset(math.sin(lean), -math.cos(lean)) * 36 * s;
    final head = neck + Offset(math.sin(lean), -math.cos(lean)) * 11 * s;

    Offset limb(Offset from, double ang, double len) => from + Offset(math.sin(ang), math.cos(ang)) * len;

    // Луч фонарика — рисуется до фигуры, чтобы рука была поверх.
    final arm1Upper = .95 + .12 * math.sin(a);
    final elbow1 = limb(neck + Offset(0, 4 * s), arm1Upper, 16 * s);
    final hand1 = limb(elbow1, 1.62 + .05 * math.sin(a), 15 * s);
    final tip = hand1 + Offset(10 * s, 0);
    final flicker = .85 + .15 * math.sin(t * 2 * math.pi * 9);
    final beamLen = w - tip.dx;
    final beam = Path()
      ..moveTo(tip.dx, tip.dy - 3 * s)
      ..lineTo(tip.dx + beamLen, tip.dy - 38 * s)
      ..lineTo(tip.dx + beamLen, ground + 6)
      ..lineTo(tip.dx, tip.dy + 3 * s)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(colors: [
          Deco.gold.withValues(alpha: .55 * flicker),
          Deco.gold.withValues(alpha: 0),
        ]).createShader(Rect.fromLTWH(tip.dx, 0, beamLen, h)),
    );
    // Пятно света на земле.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(tip.dx + beamLen * .55, ground), width: beamLen * .5, height: 10 * s),
      Paint()..color = Deco.gold.withValues(alpha: .18 * flicker),
    );

    final body = Paint()
      ..color = Deco.cream
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final far = Paint()
      ..color = Deco.muted
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Ноги: дальняя — приглушённая.
    void leg(double phase, Paint p) {
      final thigh = .7 * math.sin(phase);
      final knee = limb(hip, thigh, 23 * s);
      final bend = .15 + 1.1 * math.max(0, -math.cos(phase - .6));
      final foot = limb(knee, thigh - bend, 23 * s);
      canvas.drawPath(Path()
        ..moveTo(hip.dx, hip.dy)
        ..lineTo(knee.dx, knee.dy)
        ..lineTo(foot.dx, foot.dy), p..style = PaintingStyle.stroke);
      canvas.drawLine(foot, foot + Offset(6 * s, 0), p);
    }

    leg(a + math.pi, far);

    // Дальняя рука с пауэрбанком.
    final arm2Upper = -.45 - .5 * math.sin(a); // рука с пауэрбанком качается сзади
    final elbow2 = limb(neck + Offset(0, 4 * s), arm2Upper, 16 * s);
    final hand2 = limb(elbow2, arm2Upper + .9, 14 * s);
    canvas.drawPath(Path()
      ..moveTo(neck.dx, neck.dy + 4 * s)
      ..lineTo(elbow2.dx, elbow2.dy)
      ..lineTo(hand2.dx, hand2.dy), far);

    // Пауэрбанк: корпус и заряжающиеся деления.
    final bank = Rect.fromCenter(center: hand2 + Offset(0, 6 * s), width: 13 * s, height: 22 * s);
    canvas.drawRRect(RRect.fromRectAndRadius(bank, Radius.circular(2.5 * s)), Paint()..color = Deco.ink);
    canvas.drawRRect(
        RRect.fromRectAndRadius(bank, Radius.circular(2.5 * s)),
        Paint()
          ..color = Deco.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * s);
    final lit = (t * 8).floor() % 5; // 0..4 делений
    for (var i = 0; i < 4; i++) {
      final r = Rect.fromLTWH(bank.left + 3 * s, bank.bottom - (5 + i * 4.3) * s, bank.width - 6 * s, 3 * s);
      canvas.drawRect(r, Paint()..color = i < lit ? const Color(0xFF6CFF8A) : const Color(0xFF2A2A2A));
    }
    // Провод к фонарику.
    final cable = Path()
      ..moveTo(bank.topCenter.dx, bank.top)
      ..quadraticBezierTo(hip.dx, hip.dy + 10 * s, hand1.dx - 2 * s, hand1.dy + 3 * s);
    canvas.drawPath(
        cable,
        Paint()
          ..color = Deco.goldDim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3 * s);

    // Туловище и голова.
    canvas.drawLine(hip, neck, body);
    leg(a, body);
    canvas.drawCircle(head, 9.5 * s, Paint()..color = Deco.cream);
    // Козырёк кепки.
    canvas.drawLine(head + Offset(-7 * s, -6 * s), head + Offset(11 * s, -5 * s),
        Paint()
          ..color = Deco.gold
          ..strokeWidth = 3 * s
          ..strokeCap = StrokeCap.round);

    // Ближняя рука с фонариком.
    canvas.drawPath(Path()
      ..moveTo(neck.dx, neck.dy + 4 * s)
      ..lineTo(elbow1.dx, elbow1.dy)
      ..lineTo(hand1.dx, hand1.dy), body);
    final torch = Rect.fromCenter(center: hand1 + Offset(5 * s, 0), width: 14 * s, height: 6 * s);
    canvas.drawRect(torch, Paint()..color = Deco.gold);
    canvas.drawCircle(tip, 3 * s, Paint()..color = Colors.white.withValues(alpha: flicker));
  }

  @override
  bool shouldRepaint(_ScenePainter old) => false;
}
