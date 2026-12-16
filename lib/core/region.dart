/// Регионы ДТЭК, у которых графики публикуются на страницах `/ua/shutdowns`.
class Region {
  const Region(this.code, this.name, {this.hasCities = true, this.mirror});

  /// Код поддомена: dtek-<code>.com.ua
  final String code;
  final String name;

  /// В Киеве адрес вводится без населённого пункта.
  final bool hasCities;

  /// Файл региона в открытом зеркале графиков ДТЭК (github.com/Baskerville42/outage-data-ua).
  /// Зеркало обновляется каждые несколько минут и не блокируется антибот-защитой.
  final String? mirror;

  Uri? get mirrorUri => mirror == null
      ? null
      : Uri.parse('https://raw.githubusercontent.com/Baskerville42/outage-data-ua/main/data/$mirror.json');

  Uri get baseUri => Uri.parse('https://www.dtek-$code.com.ua');
  Uri get shutdownsUri => baseUri.replace(path: '/ua/shutdowns');
  Uri get ajaxUri => baseUri.replace(path: '/ua/ajax');

  static const all = <Region>[
    Region('kem', 'Киев', hasCities: false, mirror: 'kyiv'),
    Region('krem', 'Киевская область', mirror: 'kyiv-region'),
    Region('dnem', 'Днепропетровская область', mirror: 'dnipro'),
    Region('oem', 'Одесская область', mirror: 'odesa'),
    Region('dem', 'Донецкая область'),
  ];

  static Region byCode(String? code) =>
      all.firstWhere((r) => r.code == code, orElse: () => all.first);
}
