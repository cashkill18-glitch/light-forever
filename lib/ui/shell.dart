import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import 'now_page.dart';
import 'schedule_page.dart';
import 'settings_page.dart';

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
    (Icons.bolt_outlined, Icons.bolt, 'Сейчас'),
    (Icons.calendar_view_week_outlined, Icons.calendar_view_week, 'Графики'),
    (Icons.tune_outlined, Icons.tune, 'Настройки'),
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
        final body = IndexedStack(index: _index, children: pages);
        final wide = MediaQuery.sizeOf(context).width >= 720;
        if (wide) {
          return Scaffold(
            body: SafeArea(
              child: Row(children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _go,
                  labelType: NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Icon(Icons.lightbulb, size: 32, color: Color(0xFFFFC233)),
                  ),
                  destinations: [
                    for (final d in _dest)
                      NavigationRailDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ]),
            ),
          );
        }
        return Scaffold(
          body: SafeArea(bottom: false, child: body),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _go,
            destinations: [
              for (final d in _dest)
                NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
            ],
          ),
        );
      },
    );
  }
}
