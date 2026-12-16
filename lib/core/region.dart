/// Регионы ДТЭК, у которых графики публикуются на страницах `/ua/shutdowns`.
class Region {
  const Region(this.code, this.name, {this.hasCities = true});

  /// Код поддомена: dtek-<code>.com.ua
  final String code;
  final String name;

  /// В Киеве адрес вводится без населённого пункта.
  final bool hasCities;

  Uri get baseUri => Uri.parse('https://www.dtek-$code.com.ua');
  Uri get shutdownsUri => baseUri.replace(path: '/ua/shutdowns');
  Uri get ajaxUri => baseUri.replace(path: '/ua/ajax');

  static const all = <Region>[
    Region('kem', 'Киев', hasCities: false),
    Region('krem', 'Киевская область'),
    Region('dnem', 'Днепропетровская область'),
    Region('oem', 'Одесская область'),
    Region('dem', 'Донецкая область'),
  ];

  static Region byCode(String? code) =>
      all.firstWhere((r) => r.code == code, orElse: () => all.first);
}
