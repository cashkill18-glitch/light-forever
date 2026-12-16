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
  late final _city = TextEditingController(text: widget.state.settings.city);
  late final _street = TextEditingController(text: widget.state.settings.street);
  late final _house = TextEditingController(text: widget.state.settings.house);
  bool _busy = false;
  String? _msg;

  AppState get state => widget.state;

  Future<void> _lookup() async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final err = await state.lookupAddress(_city.text.trim(), _street.text.trim(), _house.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = err ?? 'Ваша очередь: ${Schedule.label(state.settings.group!)}';
    });
  }

  @override
  void dispose() {
    _city.dispose();
    _street.dispose();
    _house.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final t = Theme.of(context).textTheme;
    final groups = state.schedule?.groups ?? const <String>[];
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
            PageHeader(state: state, title: 'Настройки'),
            section('Регион'),
            DropdownMenu<String>(
              key: ValueKey('region-${s.region}'),
              initialSelection: s.region,
              expandedInsets: EdgeInsets.zero,
              onSelected: (v) {
                if (v == null) return;
                _city.clear();
                _street.clear();
                _house.clear();
                state.setRegion(v);
              },
              dropdownMenuEntries: [
                for (final r in Region.all) DropdownMenuEntry(value: r.code, label: r.name),
              ],
            ),
            section('Адрес'),
            if (region.hasCities) ...[
              _Suggest(
                controller: _city,
                label: 'Населённый пункт',
                options: () => DtekParser.cities(state.streets),
              ),
              const SizedBox(height: 12),
            ],
            _Suggest(
              controller: _street,
              label: 'Улица',
              options: () => DtekParser.streetsFor(state.streets, region.hasCities ? _city.text.trim() : null),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _house,
              decoration: const InputDecoration(labelText: 'Дом', border: OutlineInputBorder()),
              onSubmitted: (_) => _lookup(),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _lookup,
              icon: _busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.search),
              label: const Text('ОПРЕДЕЛИТЬ ОЧЕРЕДЬ'),
            ),
            if (_msg != null) Notice(text: _msg!, icon: Icons.info_outline),
            section('Очередь'),
            if (groups.isEmpty)
              Text('Список очередей появится после загрузки графика.', style: t.bodySmall)
            else
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final g in groups)
                  ChoiceChip(
                    label: Text(Schedule.label(g)),
                    selected: g == s.group,
                    onSelected: (_) => state.setGroup(g),
                  ),
              ]),
            section('Уведомления'),
            Text('Напоминать до отключения и включения', style: t.bodyMedium),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Выкл')),
                ButtonSegment(value: 5, label: Text('5 мин')),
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
              title: const Text('Сообщать об изменении графика'),
              value: s.notifyOnUpdate,
              onChanged: (v) => state.update((x) => x.notifyOnUpdate = v),
            ),
            section('Проверять сайт ДТЭК'),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 5, label: Text('5 мин')),
                ButtonSegment(value: 15, label: Text('15 мин')),
                ButtonSegment(value: 30, label: Text('30 мин')),
                ButtonSegment(value: 60, label: Text('1 час')),
              ],
              selected: {s.refreshMinutes},
              showSelectedIcon: false,
              onSelectionChanged: (v) => state.update((x) => x.refreshMinutes = v.first),
            ),
            const SizedBox(height: 28),
            Text(
              'Графики ДТЭК берутся из открытого зеркала github.com/Baskerville42/outage-data-ua '
              '(оно обновляется каждые несколько минут), а если оно недоступно — с сайта ${region.shutdownsUri.host}. '
              'Время — киевское. Light Forever не связан с ДТЭК.',
              style: const TextStyle(fontSize: 12, color: Deco.goldDim, height: 1.4),
            ),
          ]),
        ),
      ],
    );
  }
}

/// Поле ввода с подсказками из справочника улиц ДТЭК.
class _Suggest extends StatefulWidget {
  const _Suggest({required this.controller, required this.label, required this.options});
  final TextEditingController controller;
  final String label;
  final List<String> Function() options;

  @override
  State<_Suggest> createState() => _SuggestState();
}

class _SuggestState extends State<_Suggest> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focus,
      optionsBuilder: (v) {
        final q = v.text.trim().toLowerCase();
        if (q.length < 2) return const [];
        return widget.options().where((o) => o.toLowerCase().contains(q)).take(30);
      },
      fieldViewBuilder: (context, c, focus, onSubmit) => TextField(
        controller: c,
        focusNode: focus,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
      optionsViewBuilder: (context, onSelected, opts) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 8,
          color: Deco.ink,
          shape: const Border.fromBorderSide(BorderSide(color: Deco.goldDim)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280, maxWidth: 520),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in opts) ListTile(dense: true, title: Text(o), onTap: () => onSelected(o)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
