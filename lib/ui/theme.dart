import 'package:material_ui/material_ui.dart';

import '../core/schedule.dart';

/// Палитра ар-деко: жёлтое золото на чёрном.
class Deco {
  static const gold = Color(0xFFFFD21F);
  static const goldDeep = Color(0xFFE0A800);
  static const goldDim = Color(0xFF8C6B12);
  static const goldFaint = Color(0x33FFD21F);
  static const black = Color(0xFF0A0A0A);
  static const ink = Color(0xFF141311);
  static const panel = Color(0xFF1B1915);
  static const cream = Color(0xFFF6EBC8);
  static const muted = Color(0xFFB9A979);

  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE98A), gold, goldDeep, Color(0xFFFFE066)],
    stops: [0, .35, .7, 1],
  );

  /// Заголовки и цифры: узкий гротеск Oswald (вариативный — вес задаётся осью wght).
  static TextStyle display(double size, {double weight = 600, Color color = gold, double spacing = 2}) => TextStyle(
        fontFamily: 'Oswald',
        fontSize: size,
        fontVariations: [FontVariation.weight(weight)],
        letterSpacing: spacing,
        color: color,
        height: 1.05,
      );

  /// Декоративные подписи: тонкий Poiret One.
  static TextStyle ornament(double size, {Color color = gold, double spacing = 3}) => TextStyle(
        fontFamily: 'PoiretOne',
        fontSize: size,
        letterSpacing: spacing,
        color: color,
        fontWeight: FontWeight.w700,
      );

  static TextStyle logo(double size, {Color color = gold}) =>
      TextStyle(fontFamily: 'Limelight', fontSize: size, color: color, letterSpacing: 3, height: 1);

  static ThemeData theme() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: gold,
      onPrimary: black,
      secondary: goldDeep,
      onSecondary: black,
      error: Color(0xFFFF6B5A),
      onError: black,
      surface: black,
      onSurface: cream,
      surfaceContainerHighest: panel,
      surfaceContainerHigh: panel,
      surfaceContainer: ink,
      onSurfaceVariant: muted,
      outline: goldDim,
      outlineVariant: Color(0xFF3A3324),
    );
    final base = ThemeData(colorScheme: scheme, fontFamily: 'TenorSans', scaffoldBackgroundColor: black);
    const sharp = BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(6)));
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: cream, displayColor: cream, fontFamily: 'TenorSans'),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: black,
          shape: sharp,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          textStyle: display(16, weight: 600, color: black, spacing: 2.5),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: goldDim)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: goldDim)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: gold, width: 2)),
        labelStyle: TextStyle(color: muted),
        floatingLabelStyle: TextStyle(color: gold),
        filled: true,
        fillColor: ink,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(4)))),
          side: const WidgetStatePropertyAll(BorderSide(color: goldDim)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? gold : ink),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? black : cream),
          textStyle: WidgetStatePropertyAll(display(14, weight: 500, spacing: 1)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(5)), side: BorderSide(color: goldDim)),
        selectedColor: gold,
        backgroundColor: ink,
        labelStyle: display(15, weight: 500, color: cream, spacing: 1),
        secondaryLabelStyle: display(15, weight: 600, color: black, spacing: 1),
        checkmarkColor: black,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? black : goldDim),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? gold : ink),
        trackOutlineColor: const WidgetStatePropertyAll(goldDim),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: gold),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: display(17, weight: 400, color: cream, spacing: 1),
        menuStyle: const MenuStyle(backgroundColor: WidgetStatePropertyAll(ink)),
      ),
    );
  }
}

class SlotStyle {
  static String text(Slot s) => switch (s) {
        Slot.on => 'Свет есть',
        Slot.off => 'Света нет',
        Slot.maybe => 'Возможно отключение',
        Slot.unknown => 'Нет данных',
      };
}

String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String endHm(DateTime t) => t.hour == 0 && t.minute == 0 ? '24:00' : hm(t);

const _weekdays = ['понедельник', 'вторник', 'среда', 'четверг', 'пятница', 'суббота', 'воскресенье'];
const _months = ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'];

String dateLong(DateTime d) => '${d.day} ${_months[d.month - 1]}, ${_weekdays[d.weekday - 1]}';

String dateShort(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
