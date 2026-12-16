import 'dart:async';

import 'package:http/http.dart' as http;

import '../core/parser.dart';
import '../core/region.dart';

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
      throw ParseException('Сайт ДТЭК ответил кодом ${res.statusCode}.');
    }
    final page = DtekParser.parsePage(res.body);
    _pages[region.code] = page;
    return page;
  }

  /// Определяет очередь и текущее отключение по адресу.
  Future<HouseInfo?> lookupHouse(Region region,
      {String city = '', required String street, required String house}) async {
    final page = _pages[region.code] ?? await fetchPage(region);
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
      throw ParseException('Сайт ДТЭК ответил кодом ${res.statusCode}.');
    }
    if (DtekParser.isBlocked(res.body)) {
      throw ParseException('Сайт ДТЭК временно не пустил запрос (антибот-защита).');
    }
    return DtekParser.parseHome(res.body, house);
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
