import 'package:material_ui/material_ui.dart';

import 'services/app_state.dart';
import 'services/kyiv_time.dart';
import 'ui/shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  KyivTime.init();
  final state = AppState();
  state.init();
  runApp(SvitloApp(state: state));
}

class SvitloApp extends StatelessWidget {
  const SvitloApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFC233), brightness: b),
          visualDensity: VisualDensity.standard,
        );
    return MaterialApp(
      title: 'Свет ДТЭК',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: Shell(state: state),
    );
  }
}
