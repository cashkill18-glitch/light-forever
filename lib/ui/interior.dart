import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Старые обои: вертикальные полосы и мелкий цветочный узор выцветшими белёсыми тонами.
/// Рисуются один раз (shouldRepaint = false).
class WallpaperPainter extends CustomPainter {
  const WallpaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1A1310));
    const tile = 64.0;
    final stripe = Paint()..color = const Color(0x0DEADFC8);
    for (var x = 0.0; x < size.width; x += tile) {
      canvas.drawRect(Rect.fromLTWH(x + tile * .38, 0, tile * .24, size.height), stripe);
    }
    final thin = Paint()
      ..color = const Color(0x1AEADFC8)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += tile) {
      canvas.drawLine(Offset(x + tile * .34, 0), Offset(x + tile * .34, size.height), thin);
      canvas.drawLine(Offset(x + tile * .66, 0), Offset(x + tile * .66, size.height), thin);
    }
    final petal = Paint()..color = const Color(0x22EADFC8);
    final leaf = Paint()..color = const Color(0x1A5E8C7C);
    final dot = Paint()..color = const Color(0x2AC9A24A);
    var row = 0;
    for (var y = 0.0; y < size.height + tile; y += tile * .75, row++) {
      for (var x = 0.0; x < size.width + tile; x += tile) {
        final c = Offset(x + (row.isOdd ? tile / 2 : 0), y);
        // Цветок из четырёх лепестков и листики.
        for (var i = 0; i < 4; i++) {
          final a = i * math.pi / 2 + math.pi / 4;
          canvas.drawOval(
            Rect.fromCenter(center: c + Offset(math.cos(a), math.sin(a)) * 6, width: 9, height: 9),
            petal,
          );
        }
        canvas.drawCircle(c, 2.5, dot);
        canvas.save();
        canvas.translate(c.dx, c.dy + 14);
        canvas.rotate(.6);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 4, height: 11), leaf);
        canvas.restore();
        canvas.save();
        canvas.translate(c.dx, c.dy - 14);
        canvas.rotate(-.6);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 4, height: 11), leaf);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ковёр на стене: бордовое поле, орнаментальная кайма, ромбы и бахрома.
class CarpetPainter extends CustomPainter {
  const CarpetPainter({this.dim = 0});

  /// 0 — свет горит, 1 — комната почти в темноте.
  final double dim;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..color = const Color(0xFF5E1B22));

    // Поле: решётка ромбов.
    final field = r.deflate(26);
    canvas.save();
    canvas.clipRect(field);
    const step = 34.0;
    final dia = Paint()..color = const Color(0xFF7A2329);
    final dia2 = Paint()
      ..color = const Color(0x66C9A24A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final dotP = Paint()..color = const Color(0x885E8C7C);
    var row = 0;
    for (var y = field.top; y < field.bottom + step; y += step / 2, row++) {
      for (var x = field.left + (row.isOdd ? step / 2 : 0); x < field.right + step; x += step) {
        final c = Offset(x, y);
        final d = _diamond(c, step / 2 - 2);
        canvas.drawPath(d, dia);
        canvas.drawPath(_diamond(c, step / 2 - 7), dia2);
        canvas.drawCircle(c, 2.2, dotP);
      }
    }
    canvas.restore();

    // Кайма: тёмно-синяя полоса с охристым зигзагом и белыми точками.
    final band = Paint()..color = Deco.navy;
    final outer = r.deflate(6);
    final path = Path()
      ..addRect(outer)
      ..addRect(r.deflate(24))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, band);
    final zig = Paint()
      ..color = Deco.lime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    void zigzag(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      final n = Offset(-dir.dy, dir.dx);
      final p = Path()..moveTo(a.dx, a.dy);
      var k = 0;
      for (var t = 0.0; t <= len; t += 9, k++) {
        final q = a + dir * t + n * (k.isEven ? -4 : 4);
        p.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(p, zig);
    }

    final m = r.deflate(15);
    zigzag(m.topLeft, m.topRight);
    zigzag(m.bottomLeft, m.bottomRight);
    zigzag(m.topLeft, m.bottomLeft);
    zigzag(m.topRight, m.bottomRight);
    final edge = Paint()
      ..color = Deco.gold.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(outer, edge);
    canvas.drawRect(r.deflate(24), edge);

    // Бахрома сверху и снизу.
    final fringe = Paint()
      ..color = Deco.gold.withValues(alpha: .5)
      ..strokeWidth = 1;
    for (var x = r.left + 4; x < r.right - 4; x += 4) {
      canvas.drawLine(Offset(x, r.top), Offset(x, r.top + 6), fringe);
      canvas.drawLine(Offset(x, r.bottom - 6), Offset(x, r.bottom), fringe);
    }

    if (dim > 0) {
      canvas.drawRect(r, Paint()..color = Colors.black.withValues(alpha: .82 * dim));
    }
  }

  static Path _diamond(Offset c, double r) => Path()
    ..moveTo(c.dx, c.dy - r)
    ..lineTo(c.dx + r, c.dy)
    ..lineTo(c.dx, c.dy + r)
    ..lineTo(c.dx - r, c.dy)
    ..close();

  @override
  bool shouldRepaint(CarpetPainter old) => old.dim != dim;
}

/// Ковровый медальон-розетка: кольца лепестков и звёзд. Рисуется один раз, крутится трансформацией.
class RosettePainter extends CustomPainter {
  const RosettePainter({this.opacity = 1});
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.shortestSide / 2;
    Color col(Color x, [double a = 1]) => x.withValues(alpha: a * opacity);
    const rings = 7;
    for (var k = rings; k >= 1; k--) {
      final rad = R * k / rings;
      final n = 8 + k * 4;
      final color = Deco.rainbow[k % Deco.rainbow.length];
      final petal = Paint()..color = col(color, .85);
      final p = Path();
      for (var i = 0; i < n; i++) {
        final a0 = i * 2 * math.pi / n + (k.isOdd ? math.pi / n : 0);
        final a1 = a0 + math.pi / n;
        final a2 = a0 + 2 * math.pi / n;
        final inner = rad * .72;
        p
          ..moveTo(c.dx + math.cos(a0) * inner, c.dy + math.sin(a0) * inner)
          ..lineTo(c.dx + math.cos(a1) * rad, c.dy + math.sin(a1) * rad)
          ..lineTo(c.dx + math.cos(a2) * inner, c.dy + math.sin(a2) * inner);
      }
      canvas.drawCircle(c, rad * .74, Paint()..color = col(const Color(0xFF4A151B)));
      canvas.drawPath(p, petal);
      canvas.drawCircle(
          c,
          rad * .73,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = col(Deco.gold, .6));
      // Точки-бусины по кольцу.
      final bead = Paint()..color = col(Deco.gold, .75);
      for (var i = 0; i < n; i++) {
        final a = i * 2 * math.pi / n;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * rad * .62, 1.6, bead);
      }
    }
  }

  @override
  bool shouldRepaint(RosettePainter old) => old.opacity != opacity;
}
