import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/parser.dart';
import '../core/region.dart';
import '../core/schedule.dart';
import 'dtek_client.dart';
import 'kyiv_time.dart';
import 'notifications.dart';

class Settings {
  Settings({
    this.region = 'kem',
    this.group,
    this.city = '',
    this.street = '',
    this.house = '',
    this.notifyBefore = 15,
    this.notifyOnUpdate = true,
    this.refreshMinutes = 15,
  });

  String region;
  String? group;
  String city;
  String street;
  String house;
  int notifyBefore;
  bool notifyOnUpdate;
  int refreshMinutes;

  Map<String, Object?> toJson() => {
        'region': region,
        'group': group,
        'city': city,
        'street': street,
        'house': house,
        'notifyBefore': notifyBefore,
        'notifyOnUpdate': notifyOnUpdate,
        'refreshMinutes': refreshMinutes,
      };

  factory Settings.fromJson(Map j) => Settings(
        region: j['region'] as String? ?? 'kem',
        group: j['group'] as String?,
        city: j['city'] as String? ?? '',
        street: j['street'] as String? ?? '',
        house: j['house'] as String? ?? '',
        notifyBefore: j['notifyBefore'] as int? ?? 15,
        notifyOnUpdate: j['notifyOnUpdate'] as bool? ?? true,
        refreshMinutes: j['refreshMinutes'] as int? ?? 15,
      );
}

/// Состояние приложения: настройки, график, периодическое обновление.
class AppState extends ChangeNotifier {
  AppState({DtekClient? client, Notifier? notifier})
      : _client = client ?? DtekClient(),
        _notifier = notifier ?? Notifier();

  final DtekClient _client;
  final Notifier _notifier;
  SharedPreferences? _prefs;
  Timer? _refreshTimer;
  Timer? _clock;

  Settings settings = Settings();
  Schedule? schedule;
  Object? _streets;

  /// Справочник улиц (для подсказок адреса), если сайт ДТЭК его отдал.
  Object? get streets => _client.streets(region) ?? _streets;
  HouseInfo? house;
  DateTime? lastFetch;
  String? error;
  bool loading = false;

  Region get region => Region.byCode(settings.region);
  DateTime get now => KyivTime.now();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final s = _prefs!.getString('settings');
    if (s != null) settings = Settings.fromJson(jsonDecode(s) as Map);
    final c = _prefs!.getString('cache_${settings.region}');
    if (c != null) {
      try {
        schedule = ScheduleCodec.decode(jsonDecode(c) as Map);
      } catch (_) {}
    }
    final h = _prefs!.getString('house');
    if (h != null) house = HouseInfo.fromJson(jsonDecode(h) as Map);
    final lf = _prefs!.getString('lastFetch_${settings.region}');
    if (lf != null) lastFetch = DateTime.tryParse(lf);
    notifyListeners();

    await _notifier.init();
    await _notifier.requestPermission();
    _restartTimers();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => notifyListeners());
    await refresh();
  }

  void _restartTimers() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
        Duration(minutes: settings.refreshMinutes), (_) => refresh(silent: true));
  }

  /// Обновить при возврате в приложение, если данные старше минуты.
  void onResume() {
    final lf = lastFetch;
    if (lf == null || DateTime.now().difference(lf).inMinutes >= 1) refresh(silent: true);
  }

  Future<void> refresh({bool silent = false}) async {
    if (loading) return;
    loading = true;
    if (!silent) error = null;
    notifyListeners();
    final r = region;
    try {
      final fresh = await _client.fetchSchedule(r);
      if (r.code != settings.region) return; // регион сменили во время загрузки
      final group = settings.group;
      final old = schedule;
      schedule = fresh;
      _streets = _client.streets(r) ?? _streets;
      lastFetch = DateTime.now();
      error = null;
      if (group != null &&
          old != null &&
          settings.notifyOnUpdate &&
          ScheduleCodec.fingerprint(old, group) != ScheduleCodec.fingerprint(fresh, group)) {
        await _notifier.showNow('График отключений изменился',
            'Очередь ${Schedule.label(group)}: проверьте новое расписание');
      }
      await _prefs?.setString('cache_${r.code}', jsonEncode(ScheduleCodec.encode(fresh)));
      await _prefs?.setString('lastFetch_${r.code}', lastFetch!.toIso8601String());
      await _reschedule();
      if (settings.street.isNotEmpty && settings.house.isNotEmpty) {
        unawaited(_refreshHouse());
      }
    } catch (e) {
      error = e is ParseException
          ? e.message
          : 'Нет связи с источником графиков. ${schedule != null ? 'Показан сохранённый график.' : ''}';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshHouse() async {
    try {
      final info = await _client.lookupHouse(region,
          city: settings.city, street: settings.street, house: settings.house);
      if (info != null) {
        house = info;
        await _prefs?.setString('house', jsonEncode(info.toJson()));
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Определяет очередь по адресу и сохраняет её. Возвращает текст ошибки или null.
  Future<String?> lookupAddress(String city, String street, String houseNum) async {
    try {
      final info = await _client.lookupHouse(region, city: city, street: street, house: houseNum);
      if (info == null || info.group == null) {
        return 'Дом не найден. Проверьте улицу и номер дома (как на сайте ДТЭК).';
      }
      settings
        ..city = city
        ..street = street
        ..house = houseNum
        ..group = info.group;
      house = info;
      await _prefs?.setString('house', jsonEncode(info.toJson()));
      await _save();
      return null;
    } catch (e) {
      return e is ParseException ? e.message : 'Не удалось связаться с сайтом ДТЭК.';
    }
  }

  Future<void> setRegion(String code) async {
    if (code == settings.region) return;
    settings
      ..region = code
      ..group = null
      ..city = ''
      ..street = ''
      ..house = '';
    house = null;
    _streets = null;
    schedule = null;
    final c = _prefs?.getString('cache_$code');
    if (c != null) schedule = ScheduleCodec.decode(jsonDecode(c) as Map);
    await _prefs?.remove('house');
    await _save();
    await refresh();
  }

  Future<void> setGroup(String? g) async {
    settings.group = g;
    await _save();
  }

  Future<void> update(void Function(Settings s) change) async {
    final oldRefresh = settings.refreshMinutes;
    change(settings);
    if (oldRefresh != settings.refreshMinutes) _restartTimers();
    await _save();
  }

  Future<void> _save() async {
    await _prefs?.setString('settings', jsonEncode(settings.toJson()));
    await _reschedule();
    notifyListeners();
  }

  Future<void> _reschedule() async {
    final s = schedule, g = settings.group;
    if (s == null || g == null) return;
    await _notifier.schedule(s.changes(g, now), g, settings.notifyBefore);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _clock?.cancel();
    _client.close();
    super.dispose();
  }
}
