import 'package:material_ui/material_ui.dart';

import 'services/app_state.dart';
import 'services/kyiv_time.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  KyivTime.init();
  final state = AppState();
  state.init();
  runApp(LightForeverApp(state: state));
}

class LightForeverApp extends StatelessWidget {
  const LightForeverApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Light Forever',
      debugShowCheckedModeBanner: false,
      theme: Deco.theme(),
      themeMode: ThemeMode.dark,
      home: Shell(state: state),
    );
  }
}
