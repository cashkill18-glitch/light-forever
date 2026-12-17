import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'deco.dart';
import 'theme.dart';

/// Голос из видео «зараз баба включе резервне живлення».
/// Плеер создаётся один раз и держит звук загруженным, поэтому повтор начинается без задержки.
class BabaVoice {
  static AudioPlayer? _player;
  static Future<void>? _ready;

  static bool get _disabled => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  /// Заранее загружает звук (вызывается при старте приложения).
  static Future<void> warmUp() {
    if (_disabled) return Future.value();
    return _ready ??= () async {
      try {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(AssetSource('blackout/voice.mp3'));
        _player = p;
      } catch (_) {
        _ready = null; // попробуем ещё раз при следующем запуске
      }
    }();
  }

  static Future<void> play() async {
    if (_disabled) return;
    try {
      await warmUp();
      final p = _player;
      if (p == null) return;
      await p.stop();
      await p.seek(Duration.zero);
      await p.resume();
    } catch (_) {
      // Нет звука на платформе — молча пропускаем.
    }
  }

  static Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }
}

/// Само видео (без звука, звук идёт отдельно) в круглой рамке с вращающимся радужным кольцом.
///
/// Видео — анимированный WebP 320×320, 30 кадров/с, ~0,6 МБ: его умеет любой Flutter без плагинов
/// (на Windows у video_player нет официальной реализации). Кадры декодируются сразу в нужном
/// размере экрана, а сам клип прогревается при запуске — без подтормаживаний и «чёрных» кадров.
class BabaClip extends StatelessWidget {
  const BabaClip({super.key, required this.epoch, required this.onTap, this.size = 200});

  /// Меняется при каждом новом запуске — видео начинается сначала.
  final int epoch;
  final VoidCallback onTap;
  final double size;

  static const _asset = AssetImage('assets/blackout/clip.webp');
  static const defaultSize = 200.0;

  /// Провайдер, декодирующий кадры прямо в размер на экране (меньше памяти и работы на кадр).
  static ImageProvider provider(BuildContext context, {double size = defaultSize}) {
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final px = ((size - 16) * dpr).round().clamp(64, 320);
    return ResizeImage(_asset, width: px, height: px, allowUpscaling: false);
  }

  /// Прогрев: первый кадр готов до того, как понадобится.
  static Future<void> warmUp(BuildContext context) => precacheImage(provider(context), context);

  /// Сбрасывает кэш, чтобы следующий показ начался с первого кадра.
  static void rewind(BuildContext context) => provider(context).evict();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Відео: баба вмикає резервне живлення. Натисніть, щоб повторити зі звуком.',
      child: GestureDetector(
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: SizedBox.square(
            dimension: size,
            child: Stack(alignment: Alignment.center, children: [
              const _SpinningRing(),
              ClipOval(
                child: SizedBox.square(
                  dimension: size - 16,
                  child: RepaintBoundary(
                    child: Image(
                      key: ValueKey(epoch),
                      image: provider(context, size: size),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.low,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(color: Deco.black, shape: BoxShape.circle),
                  child: const Icon(Icons.volume_up, size: 18, color: Deco.cyan),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SpinningRing extends StatefulWidget {
  const _SpinningRing();

  @override
  State<_SpinningRing> createState() => _SpinningRingState();
}

class _SpinningRingState extends State<_SpinningRing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 4));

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
  Widget build(BuildContext context) => Positioned.fill(
        child: RotationTransition(
          turns: _c,
          child: const RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: Deco.rainbow),
                boxShadow: [BoxShadow(color: Color(0x88FF35D8), blurRadius: 24, spreadRadius: 2)],
              ),
            ),
          ),
        ),
      );
}

/// Анимация: бабушка в платке неспешно идёт с фонариком сквозь психоделическую ночь.
/// Векторная, в собственном слое — дёшево для 60 кадров/с.
class BlackoutScene extends StatefulWidget {
  const BlackoutScene({super.key, this.height = 150});
  final double height;

  @override
  State<BlackoutScene> createState() => _BlackoutSceneState();
}

class _BlackoutSceneState extends State<BlackoutScene> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4800));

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
          child: CustomPaint(painter: _GrannyPainter(_c)),
        ),
      );
}

class _GrannyPainter extends CustomPainter {
  _GrannyPainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  static final _dots = List.generate(22, (i) {
    final r = math.Random(i * 131 + 7);
    return (r.nextDouble(), r.nextDouble() * .7, r.nextDouble(), 1.5 + r.nextDouble() * 3, i % Deco.rainbow.length);
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    final w = size.width, h = size.height;
    final ground = h - 14;
    final s = h / 118;

    // Плывущие неоновые «боке».
    for (final (x, y, ph, r, ci) in _dots) {
      final a = .3 + .7 * (.5 + .5 * math.sin((t * 3 + ph) * 2 * math.pi));
      final dx = ((x - t * .15) % 1.0) * w;
      canvas.drawCircle(Offset(dx, 6 + y * (ground - 30)), r * s,
          Paint()..color = Deco.rainbow[ci].withValues(alpha: a * .55));
    }

    // Земля и медленно уходящие штрихи.
    canvas.drawLine(Offset(0, ground), Offset(w, ground), Paint()
      ..color = Deco.goldDim
      ..strokeWidth = 1.4);
    const gap = 40.0;
    final shift = (t * 6 * gap) % gap;
    final dash = Paint()
      ..color = Deco.goldDeep.withValues(alpha: .8)
      ..strokeWidth = 2;
    for (var x = -shift; x < w; x += gap) {
      canvas.drawLine(Offset(x, ground + 6), Offset(x + 14, ground + 6), dash);
    }

    // Шаг: 6 шагов за цикл, бабушка идёт вразвалочку.
    final a = t * 6 * 2 * math.pi;
    final cx = w * .36;
    final bob = -math.sin(a).abs() * 2.5 * s;
    final sway = math.sin(a) * .05;
    final hip = Offset(cx, ground - 30 * s + bob);

    // Ноги в валенках.
    final leg = Paint()
      ..color = const Color(0xFF3A2E26)
      ..strokeWidth = 6 * s
      ..strokeCap = StrokeCap.round;
    for (final ph in [a, a + math.pi]) {
      final ang = .32 * math.sin(ph);
      final foot = hip + Offset(math.sin(ang), math.cos(ang)) * 28 * s;
      canvas.drawLine(hip, foot, leg);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: foot + Offset(3 * s, 0), width: 13 * s, height: 6 * s),
            Radius.circular(3 * s)),
        Paint()..color = const Color(0xFF1E1714),
      );
    }

    canvas.save();
    canvas.translate(hip.dx, hip.dy);
    canvas.rotate(sway);

    // Пальто-трапеция.
    final coat = Path()
      ..moveTo(-9 * s, -48 * s)
      ..lineTo(9 * s, -48 * s)
      ..lineTo(19 * s, 6 * s)
      ..quadraticBezierTo(0, 10 * s, -19 * s, 6 * s)
      ..close();
    canvas.drawPath(coat, Paint()..color = const Color(0xFF6B5A4A));
    // Пуговицы.
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(1 * s, (-38 + i * 12) * s), 1.8 * s, Paint()..color = Deco.cyan);
    }

    // Голова в платке.
    final head = Offset(2 * s, -58 * s);
    canvas.drawCircle(head, 9 * s, Paint()..color = const Color(0xFFF2D6C4));
    final scarf = Path()
      ..addArc(Rect.fromCircle(center: head, radius: 11.5 * s), math.pi * .85, math.pi * 1.3)
      ..lineTo(head.dx - 6 * s, head.dy + 12 * s)
      ..lineTo(head.dx - 12 * s, head.dy + 6 * s)
      ..close();
    canvas.drawPath(scarf, Paint()..color = const Color(0xFFD6247A));
    // Узелок под подбородком.
    canvas.drawCircle(head + Offset(-2 * s, 11 * s), 3 * s, Paint()..color = const Color(0xFFD6247A));
    // Глаз и улыбка.
    canvas.drawCircle(head + Offset(4 * s, -1 * s), 1.3 * s, Paint()..color = Deco.black);
    canvas.drawArc(Rect.fromCircle(center: head + Offset(3 * s, 3 * s), radius: 3 * s), .3, 1.6, false,
        Paint()
          ..color = Deco.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 * s);

    // Рука с фонариком, слегка покачивается.
    final shoulder = Offset(4 * s, -42 * s);
    final hand = shoulder + Offset(18 * s, 6 * s + math.sin(a) * 1.5 * s);
    canvas.drawLine(shoulder, hand, Paint()
      ..color = const Color(0xFF6B5A4A)
      ..strokeWidth = 6 * s
      ..strokeCap = StrokeCap.round);
    canvas.drawRect(Rect.fromCenter(center: hand + Offset(5 * s, 0), width: 12 * s, height: 5 * s),
        Paint()..color = Deco.lime);
    canvas.restore();

    // Луч и психоделические круги света (в координатах сцены).
    final tipW = hip + Offset(33 * s, -36 * s);
    final flicker = .8 + .2 * math.sin(t * 2 * math.pi * 11);
    final len = w - tipW.dx;
    final beam = Path()
      ..moveTo(tipW.dx, tipW.dy - 2 * s)
      ..lineTo(w, tipW.dy - 34 * s)
      ..lineTo(w, ground + 4)
      ..lineTo(tipW.dx, tipW.dy + 2 * s)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(colors: [
          Colors.white.withValues(alpha: .7 * flicker),
          const Color(0xFFFFE9B0).withValues(alpha: .35 * flicker),
          Deco.gold.withValues(alpha: 0),
        ], stops: const [0, .35, 1]).createShader(Rect.fromLTWH(tipW.dx, 0, len, h)),
    );
    // Концентрические кольца, бегущие по лучу.
    canvas.save();
    canvas.clipPath(beam);
    for (var i = 0; i < 6; i++) {
      final p = ((t * 3 + i / 6) % 1.0);
      canvas.drawCircle(tipW, p * len, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Deco.rainbow[i % Deco.rainbow.length].withValues(alpha: (1 - p) * .6));
    }
    canvas.restore();
    // Блик фонарика.
    canvas.drawCircle(tipW, 6 * s, Paint()..color = Colors.white.withValues(alpha: .5 * flicker));
    canvas.drawCircle(tipW, 3 * s, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GrannyPainter old) => false;
}
