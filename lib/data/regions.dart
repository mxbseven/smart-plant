/// География базы болезней.
///
/// Три уровня: мир, страна и область. У области указан [parent] —
/// страна, в которую она входит, поэтому болезнь, привязанная к стране,
/// видна и при выборе её области.
class Region {
  const Region({required this.id, required this.name, this.parent});

  final String id;
  final String name;

  /// Идентификатор страны для областей. null у мира и стран.
  final String? parent;
}

const String kWorldId = 'world';

const List<Region> kRegions = <Region>[
  // Мир и страны.
  Region(id: kWorldId, name: 'Весь мир'),
  Region(id: 'kz', name: 'Казахстан'),
  Region(id: 'uz', name: 'Узбекистан'),
  Region(id: 'kg', name: 'Кыргызстан'),
  Region(id: 'tj', name: 'Таджикистан'),
  Region(id: 'tm', name: 'Туркменистан'),
  Region(id: 'ru', name: 'Россия'),
  Region(id: 'ua', name: 'Украина'),
  Region(id: 'by', name: 'Беларусь'),
  Region(id: 'ge', name: 'Грузия'),
  Region(id: 'am', name: 'Армения'),
  Region(id: 'az', name: 'Азербайджан'),
  Region(id: 'tr', name: 'Турция'),

  // Области Казахстана.
  Region(id: 'abai', name: 'Абайская область', parent: 'kz'),
  Region(id: 'akmola', name: 'Акмолинская область', parent: 'kz'),
  Region(id: 'aktobe', name: 'Актюбинская область', parent: 'kz'),
  Region(id: 'almaty', name: 'Алматинская область', parent: 'kz'),
  Region(id: 'atyrau', name: 'Атырауская область', parent: 'kz'),
  Region(id: 'east_kz', name: 'Восточно-Казахстанская область', parent: 'kz'),
  Region(id: 'zhambyl', name: 'Жамбылская область', parent: 'kz'),
  Region(id: 'zhetysu', name: 'Жетысу область', parent: 'kz'),
  Region(id: 'wko', name: 'Западно-Казахстанская область', parent: 'kz'),
  Region(id: 'karaganda', name: 'Карагандинская область', parent: 'kz'),
  Region(id: 'kostanay', name: 'Костанайская область', parent: 'kz'),
  Region(id: 'kyzylorda', name: 'Кызылординская область', parent: 'kz'),
  Region(id: 'mangystau', name: 'Мангистауская область', parent: 'kz'),
  Region(id: 'pavlodar', name: 'Павлодарская область', parent: 'kz'),
  Region(id: 'north_kz', name: 'Северо-Казахстанская область', parent: 'kz'),
  Region(id: 'turkistan', name: 'Туркестанская область', parent: 'kz'),
  Region(id: 'ulytau', name: 'Улытауская область', parent: 'kz'),
];

Region regionById(String id) {
  for (final region in kRegions) {
    if (region.id == id) return region;
  }
  return kRegions.first;
}

/// Верхний уровень выбора: мир и страны.
List<Region> topLevelRegions() =>
    kRegions.where((region) => region.parent == null).toList();

/// Области, входящие в страну. Пусто, если у страны нет областей.
List<Region> childRegions(String countryId) =>
    kRegions.where((region) => region.parent == countryId).toList();

/// Страна выбранной области. Для стран и мира возвращает саму себя.
String countryIdOf(String regionId) {
  final region = regionById(regionId);
  return region.parent ?? region.id;
}
