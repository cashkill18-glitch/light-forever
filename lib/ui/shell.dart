import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import 'deco.dart';
import 'now_page.dart';
import 'schedule_page.dart';
import 'settings_page.dart';
import 'theme.dart';

/// Навигация: нижняя панель на телефоне, боковая — на широком экране (Windows, планшет).
class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});
  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: widget.state.onResume);
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _go(int i) => setState(() => _index = i);

  static const _dest = [
    (Icons.lightbulb_outline, Icons.lightbulb, 'Зараз'),
    (Icons.grid_view, Icons.grid_view_rounded, 'Графіки'),
    (Icons.tune, Icons.tune, 'Налаштування'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final pages = [
          NowPage(state: widget.state, openSettings: () => _go(2)),
          SchedulePage(state: widget.state),
          SettingsPage(state: widget.state),
        ];
        // Все страницы живут в стеке (сохраняют состояние), активная плавно проявляется.
        final body = Stack(children: [
          for (var i = 0; i < pages.length; i++)
            Offstage(
              offstage: i != _index,
              child: TickerMode(
                enabled: i == _index,
                child: _PageFade(active: i == _index, child: pages[i]),
              ),
            ),
        ]);
        final wide = MediaQuery.sizeOf(context).width >= 760;
        return Scaffold(
          backgroundColor: Deco.black,
          body: DecoBackground(
            child: SafeArea(
              bottom: wide,
              child: wide
                  ? Row(children: [
                      _Rail(index: _index, onTap: _go),
                      Expanded(child: body),
                    ])
                  : body,
            ),
          ),
          bottomNavigationBar: wide ? null : _BottomBar(index: _index, onTap: _go),
        );
      },
    );
  }
}

class _PageFade extends StatefulWidget {
  const _PageFade({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_PageFade> createState() => _PageFadeState();
}

class _PageFadeState extends State<_PageFade> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380), value: 1);

  @override
  void didUpdateWidget(_PageFade old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: .97, end: 1.0).animate(a), child: widget.child),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Deco.ink,
        border: Border(top: BorderSide(color: Deco.gold, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / _ShellState._dest.length;
            return Stack(children: [
              // Золотой «клин» над активной вкладкой.
              AnimatedPositioned(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutBack,
                left: w * index + w / 2 - 22,
                top: 0,
                child: CustomPaint(size: const Size(44, 8), painter: _WedgePainter()),
              ),
              Row(children: [
                for (var i = 0; i < _ShellState._dest.length; i++)
                  Expanded(child: _NavItem(dest: _ShellState._dest[i], selected: i == index, onTap: () => onTap(i))),
              ]),
            ]);
          }),
        ),
      ),
    );
  }
}

class _WedgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width - 8, size.height)
        ..lineTo(8, size.height)
        ..close(),
      Paint()..color = Deco.gold);

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.dest, required this.selected, required this.onTap});
  final (IconData, IconData, String) dest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: dest.$3,
        child: InkWell(
          onTap: onTap,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedScale(
              scale: selected ? 1.18 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(selected ? dest.$2 : dest.$1, color: selected ? Deco.gold : Deco.muted),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 300),
              style: Deco.display(12,
                  weight: selected ? 600 : 400, color: selected ? Deco.gold : Deco.muted, spacing: 1.5),
              child: Text(dest.$3.toUpperCase()),
            ),
          ]),
        ),
      );
}

class _Rail extends StatelessWidget {
  const _Rail({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      decoration: const BoxDecoration(
        color: Deco.ink,
        border: Border(right: BorderSide(color: Deco.gold, width: 1.5)),
      ),
      child: Column(children: [
        const SizedBox(height: 26),
        GoldShimmer(
          child: Column(children: [
            Text('LIGHT', style: Deco.logo(24)),
            const SizedBox(height: 4),
            Text('FOREVER', style: Deco.logo(15)),
          ]),
        ),
        const SizedBox(height: 14),
        const SizedBox(width: 60, child: Divider(color: Deco.goldDim, thickness: 1)),
        const SizedBox(height: 18),
        for (var i = 0; i < _ShellState._dest.length; i++)
          SizedBox(
            height: 86,
            child: Stack(children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                left: 0,
                top: 14,
                bottom: 14,
                width: i == index ? 5 : 0,
                child: Container(color: Deco.gold),
              ),
              Positioned.fill(
                child: _NavItem(dest: _ShellState._dest[i], selected: i == index, onTap: () => onTap(i)),
              ),
            ]),
          ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final d in [6.0, 9.0, 6.0])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Transform.rotate(angle: .785, child: Container(width: d, height: d, color: Deco.goldDim)),
              ),
          ]),
        ),
      ]),
    );
  }
}
