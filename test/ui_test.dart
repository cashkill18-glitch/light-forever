import 'package:dtek_svitlo/core/schedule.dart';
import 'package:dtek_svitlo/main.dart';
import 'package:dtek_svitlo/services/app_state.dart';
import 'package:dtek_svitlo/services/kyiv_time.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AppState fakeState() {
  KyivTime.init();
  final now = KyivTime.now();
  final d0 = DateTime(now.year, now.month, now.day);
  List<Slot> mk(int offFrom, int offTo) =>
      [for (var i = 0; i < 48; i++) i >= offFrom * 2 && i < offTo * 2 ? Slot.off : Slot.on];
  return AppState()
    ..settings.group = 'GPV1.1'
    ..schedule = Schedule(updated: '16.12.2026 20:15', days: [
      DaySchedule(date: d0, groups: {'GPV1.1': mk(8, 12), 'GPV1.2': mk(12, 16)}),
      DaySchedule(date: d0.add(const Duration(days: 1)), groups: {'GPV1.1': mk(0, 4), 'GPV1.2': mk(4, 8)}),
    ]);
}

void main() {
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('renders all tabs at ${size.width}x${size.height}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final state = fakeState();
      await tester.pumpWidget(LightForeverApp(state: state));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('ОЧЕРЕДЬ 1.1'), findsOneWidget);
      expect(find.text('LIGHT FOREVER'), size.width >= 760 ? findsNothing : findsOneWidget);
      expect(find.textContaining('08–09'), findsOneWidget);

      await tester.tap(find.textContaining('ЗАВТРА').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('ГРАФИКИ'));
      await tester.pumpAndSettle();
      expect(find.text('1.2'), findsOneWidget);
      // Выбор очереди виден сразу, без ожидания сохранения.
      await tester.tap(find.text('1.2'));
      await tester.pump();
      expect(state.settings.group, 'GPV1.2');

      await tester.tap(find.text('НАСТРОЙКИ').last);
      await tester.pumpAndSettle();
      expect(find.text('МОЯ ОЧЕРЕДЬ'), findsOneWidget);
      // В тестах сети нет: показывается либо выбор улицы, либо кнопка повтора.
      expect(find.text('Улица').evaluate().isNotEmpty || find.text('Попробовать снова').evaluate().isNotEmpty, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
