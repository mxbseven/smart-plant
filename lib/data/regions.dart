/// Регионы, для которых ведётся своя база болезней.
class Region {
  const Region({required this.id, required this.name});

  final String id;
  final String name;
}

const List<Region> kRegions = <Region>[
  Region(id: 'kz_all', name: 'Весь Казахстан'),
  Region(id: 'wko', name: 'Западно-Казахстанская область'),
  Region(id: 'atyrau', name: 'Атырауская область'),
  Region(id: 'mangystau', name: 'Мангистауская область'),
  Region(id: 'akmola', name: 'Акмолинская область'),
  Region(id: 'north_kz', name: 'Северо-Казахстанская область'),
  Region(id: 'kostanay', name: 'Костанайская область'),
  Region(id: 'karaganda', name: 'Карагандинская область'),
  Region(id: 'zhambyl', name: 'Жамбылская область'),
  Region(id: 'turkistan', name: 'Туркестанская область'),
  Region(id: 'almaty', name: 'Алматинская область'),
  Region(id: 'east_kz', name: 'Восточно-Казахстанская область'),
];

Region regionById(String id) {
  for (final region in kRegions) {
    if (region.id == id) return region;
  }
  return kRegions.first;
}
