import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../core/parser.dart';
import '../core/region.dart';
import '../core/schedule.dart';

/// HTTP-клиент сайта ДТЭК: держит cookies и CSRF-токен между запросами.
class DtekClient {
  DtekClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  final Map<String, Map<String, String>> _cookies = {};
  final Map<String, PageData> _pages = {};

  static const _timeout = Duration(seconds: 25);
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36',
    'Accept-Language': 'uk-UA,uk;q=0.9,ru;q=0.8,en;q=0.7',
  };

  /// Загружает график: сначала из открытого зеркала (не блокируется),
  /// при неудаче — напрямую со страницы ДТЭК.
  Future<Schedule> fetchSchedule(Region region) async {
    Object? mirrorError;
    final uri = region.mirrorUri;
    if (uri != null) {
      try {
        final res = await _http.get(uri, headers: {'Accept': 'application/json'}).timeout(_timeout);
        if (res.statusCode == 200) {
          final s = DtekParser.parseMirror(utf8.decode(res.bodyBytes));
          // Справочник улиц для поиска по адресу пробуем взять с сайта ДТЭК, не мешая основному графику.
          // В браузере (и в Telegram) сайт ДТЭК закрыт для чужих страниц (CORS) — не пробуем.
          if (!kIsWeb) unawaited(fetchPage(region).then((_) {}, onError: (_) {}));
          return s;
        }
        mirrorError = ParseException('Дзеркало графіків відповіло кодом ${res.statusCode}.');
      } catch (e) {
        mirrorError = e;
      }
    }
    try {
      return (await fetchPage(region)).schedule;
    } catch (e) {
      throw mirrorError ?? e;
    }
  }

  /// Справочник улиц, если страница ДТЭК уже загружалась.
  Object? streets(Region region) => _pages[region.code]?.streets;

  /// Загружает страницу отключений региона и разбирает график.
  Future<PageData> fetchPage(Region region) async {
    final res = await _http
        .get(region.shutdownsUri, headers: {
          ..._headers,
          'Accept': 'text/html,application/xhtml+xml',
          ..._cookieHeader(region),
        })
        .timeout(_timeout);
    _storeCookies(region, res);
    if (res.statusCode != 200) {
      throw ParseException('Сайт ДТЕК відповів кодом ${res.statusCode}.');
    }
    final page = DtekParser.parsePage(res.body);
    _pages[region.code] = page;
    return page;
  }

  /// Определяет очередь и текущее отключение по адресу.
  Future<HouseInfo?> lookupHouse(Region region,
      {String city = '', required String street, required String house}) async {
    final all = await houses(region, city: city, street: street);
    final norm = house.trim().toLowerCase();
    for (final e in all.entries) {
      if (e.key.toLowerCase() == norm) return e.value;
    }
    return null;
  }

  /// Загружает справочник улиц (страницу ДТЭК), если его ещё нет.
  Future<Object?> loadStreets(Region region) async =>
      (_pages[region.code] ?? await fetchPage(region)).streets;

  /// Все дома улицы с их очередями.
  Future<Map<String, HouseInfo>> houses(Region region, {String city = '', required String street}) async {
    final PageData page;
    try {
      page = _pages[region.code] ?? await fetchPage(region);
    } on ParseException {
      throw ParseException('Сайт ДТЕК зараз не пускає автоматичні запити, тому адресу не перевірити. '
          'Оберіть чергу вручну нижче: її можна дізнатися на сайті ДТЕК у браузері.');
    }
    final res = await _http
        .post(region.ajaxUri,
            headers: {
              ..._headers,
              'Accept': 'application/json, text/javascript, */*; q=0.01',
              'X-Requested-With': 'XMLHttpRequest',
              'Referer': region.shutdownsUri.toString(),
              if (page.csrf != null) 'X-CSRF-Token': page.csrf!,
              ..._cookieHeader(region),
            },
            body: {
              'method': 'getHomeNum',
              'data[0][name]': 'city',
              'data[0][value]': city,
              'data[1][name]': 'street',
              'data[1][value]': street,
              'data[2][name]': 'updateFact',
              'data[2][value]': page.updateFact ?? '',
            })
        .timeout(_timeout);
    _storeCookies(region, res);
    if (res.statusCode != 200) {
      throw ParseException('Сайт ДТЕК відповів кодом ${res.statusCode}.');
    }
    if (DtekParser.isBlocked(res.body)) {
      throw ParseException('Сайт ДТЕК тимчасово не пустив запит (антибот-захист).');
    }
    return DtekParser.parseHouses(res.body);
  }

  Map<String, String> _cookieHeader(Region r) {
    final c = _cookies[r.code];
    if (c == null || c.isEmpty) return const {};
    return {'Cookie': c.entries.map((e) => '${e.key}=${e.value}').join('; ')};
  }

  void _storeCookies(Region r, http.Response res) {
    final raw = res.headers['set-cookie'];
    if (raw == null) return;
    final jar = _cookies[r.code] ??= {};
    // package:http склеивает несколько Set-Cookie через запятую.
    for (final part in raw.split(RegExp(r',(?=\s*[^;,=\s]+=)'))) {
      final kv = part.split(';').first.trim();
      final i = kv.indexOf('=');
      if (i > 0) jar[kv.substring(0, i)] = kv.substring(i + 1);
    }
  }

  void close() => _http.close();
}
