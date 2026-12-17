import 'package:material_ui/material_ui.dart';

import '../core/parser.dart';
import '../core/region.dart';
import '../core/schedule.dart';
import '../services/app_state.dart';
import 'deco.dart';
import 'now_page.dart';
import 'theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state});
  final AppState state;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late String _city = widget.state.settings.city;
  late String _street = widget.state.settings.street;
  Map<String, HouseInfo>? _houses;
  bool _busy = false;
  String? _msg;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => state.loadDirectory());
  }

  Future<void> _pickCity() async {
    final v = await showPicker(context, title: 'Населений пункт', options: DtekParser.cities(state.streets), selected: _city);
    if (v == null || v == _city) return;
    setState(() {
      _city = v;
      _street = '';
      _houses = null;
      _msg = null;
    });
  }

  Future<void> _pickStreet() async {
    final opts = DtekParser.streetsFor(state.streets, state.region.hasCities ? _city : null);
    final v = await showPicker(context, title: 'Вулиця', options: opts, selected: _street);
    if (v == null) return;
    setState(() {
      _street = v;
      _houses = null;
      _busy = true;
      _msg = null;
    });
    final (houses, err) = await state.housesFor(state.region.hasCities ? _city : '', v);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _houses = houses;
      _msg = err;
    });
    if (err == null) await _pickHouse();
  }

  Future<void> _pickHouse() async {
    if (_houses == null && _street.isNotEmpty) {
      setState(() => _busy = true);
      final (houses, err) = await state.housesFor(state.region.hasCities ? _city : '', _street);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _houses = houses;
        _msg = err;
      });
    }
    final h = _houses;
    if (h == null || h.isEmpty || !mounted) return;
    final v = await showPicker(
      context,
      title: 'Будинок',
      options: h.keys.toList(),
      selected: state.settings.house,
      grid: true,
      subtitle: (k) => h[k]?.group == null ? null : Schedule.label(h[k]!.group!),
    );
    if (v == null) return;
    final info = h[v]!;
    await state.chooseHouse(state.region.hasCities ? _city : '', _street, v, info);
    if (!mounted) return;
    setState(() => _msg = info.group == null
        ? 'Для цього будинку ДТЕК не вказав черги. Оберіть її вручну нижче.'
        : 'Готово: будинок $v, черга ${Schedule.label(info.group!)}.');
  }

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final t = Theme.of(context).textTheme;
    // Очереди, которые есть в фактическом графике (в недельном плане бывают лишние).
    final all = state.schedule?.groups ?? const <String>[];
    final inFact = <String>{for (final d in state.schedule?.days ?? const <DaySchedule>[]) ...d.groups.keys};
    final groups = inFact.isEmpty ? all : all.where(inFact.contains).toList();
    final region = state.region;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 4),
          child: DecoHeading(title, size: 16),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Narrow(
          maxWidth: 560,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PageHeader(state: state, title: 'Налаштування'),
            section('Регіон'),
            DropdownMenu<String>(
              key: ValueKey('region-${s.region}'),
              initialSelection: s.region,
              expandedInsets: EdgeInsets.zero,
              onSelected: (v) {
                if (v == null) return;
                setState(() {
                  _city = '';
                  _street = '';
                  _houses = null;
                  _msg = null;
                });
                state.setRegion(v);
              },
              dropdownMenuEntries: [
                for (final r in Region.all) DropdownMenuEntry(value: r.code, label: r.name),
              ],
            ),
            section('Адреса'),
            if (state.directoryLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (state.directoryError != null && state.streets == null) ...[
              Notice(text: state.directoryError!, icon: Icons.shield_outlined),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: state.directoryLoading ? null : state.loadDirectory,
                icon: const Icon(Icons.autorenew),
                label: const Text('Спробувати ще'),
              ),
            ] else ...[
              if (region.hasCities) ...[
                PickerField(
                  label: 'Населений пункт',
                  value: _city,
                  enabled: state.streets != null,
                  onTap: _pickCity,
                ),
                const SizedBox(height: 12),
              ],
              PickerField(
                label: 'Вулиця',
                value: _street,
                enabled: state.streets != null && (!region.hasCities || _city.isNotEmpty),
                onTap: _pickStreet,
              ),
              const SizedBox(height: 12),
              PickerField(
                label: 'Будинок',
                value: _street == s.street && _city == s.city ? s.house : '',
                enabled: !_busy && ((_houses?.isNotEmpty ?? false) || _street.isNotEmpty),
                busy: _busy,
                onTap: _pickHouse,
              ),
            ],
            if (_msg != null) Notice(text: _msg!, icon: Icons.info_outline),
            section('Черга'),
            if (groups.isEmpty)
              const Text('Список черг з’явиться після завантаження графіка.', style: TextStyle(color: Deco.muted))
            else ...[
              _CurrentQueue(group: s.group),
              const SizedBox(height: 14),
              QueuePicker(groups: groups, selected: s.group, onSelected: state.setGroup),
            ],
            section('Сповіщення'),
            Text('Нагадувати до відключення та ввімкнення', style: t.bodyMedium),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Вимк')),
                ButtonSegment(value: 5, label: Text('5 хв')),
                ButtonSegment(value: 15, label: Text('15')),
                ButtonSegment(value: 30, label: Text('30')),
                ButtonSegment(value: 60, label: Text('60')),
              ],
              selected: {s.notifyBefore},
              showSelectedIcon: false,
              onSelectionChanged: (v) => state.update((x) => x.notifyBefore = v.first),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Повідомляти про зміну графіка'),
              value: s.notifyOnUpdate,
              onChanged: (v) => state.update((x) => x.notifyOnUpdate = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Голос баби, коли зникає світло'),
              subtitle: const Text('«Зараз баба включе резервне живлення» — поки застосунок відкритий',
                  style: TextStyle(color: Deco.muted, fontSize: 12)),
              value: s.outageVoice,
              onChanged: (v) => state.update((x) => x.outageVoice = v),
            ),
            section('Перевіряти сайт ДТЕК'),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 5, label: Text('5 хв')),
                ButtonSegment(value: 15, label: Text('15 хв')),
                ButtonSegment(value: 30, label: Text('30 хв')),
                ButtonSegment(value: 60, label: Text('1 год')),
              ],
              selected: {s.refreshMinutes},
              showSelectedIcon: false,
              onSelectionChanged: (v) => state.update((x) => x.refreshMinutes = v.first),
            ),
            const SizedBox(height: 28),
            Text(
              'Графіки ДТЕК беруться з відкритого дзеркала github.com/Baskerville42/outage-data-ua '
              '(воно оновлюється кожні кілька хвилин), а якщо воно недоступне — із сайту ${region.shutdownsUri.host}. '
              'Час — київський. Light Forever не пов’язаний з ДТЕК.',
              style: const TextStyle(fontSize: 12, color: Deco.goldDim, height: 1.4),
            ),
          ]),
        ),
      ],
    );
  }
}

/// Поле выбора из списка (вместо ввода с клавиатуры).
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.enabled = true,
    this.busy = false,
  });
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool enabled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final empty = value.isEmpty;
    return Opacity(
      opacity: enabled || busy ? 1 : .45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: InputDecorator(
          isEmpty: empty,
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: busy
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : const Icon(Icons.expand_more, color: Deco.gold),
          ),
          child: Text(empty ? '' : value, style: Deco.display(18, weight: 400, color: Deco.cream, spacing: .5)),
        ),
      ),
    );
  }
}

/// Диалог выбора со строкой поиска.
Future<String?> showPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
  bool grid = false,
  String? Function(String)? subtitle,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Закрити',
    barrierColor: Colors.black.withValues(alpha: .75),
    transitionDuration: const Duration(milliseconds: 260),
    transitionBuilder: (context, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: c,
        child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(c), child: child),
      );
    },
    pageBuilder: (context, _, _) => _PickerDialog(
      title: title,
      options: options,
      selected: selected,
      grid: grid,
      subtitle: subtitle,
    ),
  );
}

class _PickerDialog extends StatefulWidget {
  const _PickerDialog({required this.title, required this.options, this.selected, this.grid = false, this.subtitle});
  final String title;
  final List<String> options;
  final String? selected;
  final bool grid;
  final String? Function(String)? subtitle;

  @override
  State<_PickerDialog> createState() => _PickerDialogState();
}

class _PickerDialogState extends State<_PickerDialog> {
  String _q = '';

  /// Сравнение без префиксов «вул.», «м.», «с.» и регистра.
  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[.,]'), ' ');

  @override
  Widget build(BuildContext context) {
    final q = _norm(_q).trim();
    final list = q.isEmpty ? widget.options : widget.options.where((o) => _norm(o).contains(q)).toList();
    final size = MediaQuery.sizeOf(context);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: size.height * .85),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DecoFrame(
                fill: Deco.ink,
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text(widget.title.toUpperCase(), style: Deco.display(22, spacing: 4))),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Deco.gold),
                      tooltip: 'Закрити',
                    ),
                  ]),
                  const SizedBox(height: 10),
                  if (widget.options.length > 8)
                    TextField(
                      autofocus: !widget.grid,
                      onChanged: (v) => setState(() => _q = v),
                      decoration: const InputDecoration(
                        hintText: 'Пошук',
                        prefixIcon: Icon(Icons.search, color: Deco.gold),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: list.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Нічого не знайдено', textAlign: TextAlign.center, style: TextStyle(color: Deco.muted)),
                          )
                        : widget.grid
                            ? GridView.extent(
                                shrinkWrap: true,
                                maxCrossAxisExtent: 96,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 1.25,
                                children: [for (final o in list) _gridItem(o)],
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: list.length,
                                itemExtent: 48,
                                itemBuilder: (context, i) => _listItem(list[i]),
                              ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _listItem(String o) {
    final sel = o == widget.selected;
    return InkWell(
      onTap: () => Navigator.pop(context, o),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: sel ? Deco.gold : null,
          border: const Border(bottom: BorderSide(color: Color(0xFF2E241D))),
        ),
        child: Text(o,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 16, color: sel ? Deco.black : Deco.cream)),
      ),
    );
  }

  Widget _gridItem(String o) {
    final sel = o == widget.selected;
    final sub = widget.subtitle?.call(o);
    return InkWell(
      onTap: () => Navigator.pop(context, o),
      child: Container(
        decoration: ShapeDecoration(
          color: sel ? Deco.gold : Deco.black,
          shape: BeveledRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            side: BorderSide(color: sel ? Deco.gold : Deco.goldDim),
          ),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(o, style: Deco.display(20, weight: 600, color: sel ? Deco.black : Deco.cream, spacing: .5)),
          ),
          if (sub != null)
            Text('черга $sub', style: TextStyle(fontSize: 11, color: sel ? Deco.black : Deco.muted)),
        ]),
      ),
    );
  }
}

/// Крупная плашка с выбранной очередью.
class _CurrentQueue extends StatelessWidget {
  const _CurrentQueue({required this.group});
  final String? group;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: .85, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: c)),
      child: Container(
        key: ValueKey(group),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: ShapeDecoration(
          gradient: group == null ? null : Deco.goldGradient,
          color: group == null ? Deco.ink : null,
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            side: BorderSide(color: Deco.gold),
          ),
        ),
        child: Row(children: [
          Icon(group == null ? Icons.help_outline : Icons.check_circle, color: group == null ? Deco.gold : Deco.black),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(group == null ? 'ЧЕРГУ НЕ ОБРАНО' : 'МОЯ ЧЕРГА',
                  style: Deco.display(16, weight: 500, color: group == null ? Deco.gold : Deco.black, spacing: 3)),
            ),
          ),
          if (group != null) Text(Schedule.label(group!), style: Deco.display(30, weight: 700, color: Deco.black, spacing: 1)),
        ]),
      ),
    );
  }
}

/// Сетка очередей: выбранная сразу заливается золотом.
class QueuePicker extends StatelessWidget {
  const QueuePicker({super.key, required this.groups, required this.selected, required this.onSelected});
  final List<String> groups;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final g in groups)
        Semantics(
          button: true,
          selected: g == selected,
          label: 'Черга ${Schedule.label(g)}',
          child: GestureDetector(
            onTap: () => onSelected(g),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                width: 64,
                height: 48,
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(g == selected ? 1.08 : 1, g == selected ? 1.08 : 1, 1),
                transformAlignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: g == selected ? Deco.gold : Deco.black,
                  shape: BeveledRectangleBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(7)),
                    side: BorderSide(color: g == selected ? Colors.white : Deco.goldDim, width: g == selected ? 2 : 1),
                  ),
                  shadows: g == selected ? [BoxShadow(color: Deco.gold.withValues(alpha: .5), blurRadius: 14)] : null,
                ),
                child: Text(Schedule.label(g),
                    style: Deco.display(18, weight: g == selected ? 700 : 400, color: g == selected ? Deco.black : Deco.cream, spacing: .5)),
              ),
            ),
          ),
        ),
    ]);
  }
}
