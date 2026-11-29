import '../data/regions.dart';
import 'trigger.dart';

enum RiskLevel { low, medium, high, critical }

extension RiskLevelText on RiskLevel {
  String get label => switch (this) {
        RiskLevel.low => 'Низкий',
        RiskLevel.medium => 'Средний',
        RiskLevel.high => 'Высокий',
        RiskLevel.critical => 'Критический',
      };
}

enum Season { winter, spring, summer, autumn }

extension SeasonText on Season {
  String get label => switch (this) {
        Season.winter => 'зима',
        Season.spring => 'весна',
        Season.summer => 'лето',
        Season.autumn => 'осень',
      };
}

Season seasonOf(DateTime date) {
  switch (date.month) {
    case 12:
    case 1:
    case 2:
      return Season.winter;
    case 3:
    case 4:
    case 5:
      return Season.spring;
    case 6:
    case 7:
    case 8:
      return Season.summer;
    default:
      return Season.autumn;
  }
}

/// Запись базы болезней. Условие считается по показаниям датчиков.
class PlantDisease {
  const PlantDisease({
    required this.id,
    required this.name,
    required this.summary,
    required this.regions,
    required this.risk,
    required this.triggerSummary,
    required this.symptoms,
    required this.treatment,
    required this.prevention,
    required this.oftenFollows,
    required this.seasons,
    required this.trigger,
  });

  final String id;
  final String name;
  final String summary;

  /// Идентификаторы регионов, 'world' означает повсеместное распространение.
  final List<String> regions;

  final RiskLevel risk;
  final String triggerSummary;
  final String symptoms;
  final String treatment;
  final String prevention;

  /// Болезни, которые чаще всего идут следом за этой.
  final List<String> oftenFollows;

  final List<Season> seasons;

  /// Пороги показаний, при которых болезнь считается активной.
  final Trigger trigger;

  /// Болезнь относится к выбранному региону.
  ///
  /// Повсеместная болезнь видна всегда, болезнь страны — во всех её
  /// областях.
  bool coversRegion(String regionId) {
    if (regionId == kWorldId || regions.contains(kWorldId)) return true;
    if (regions.contains(regionId)) return true;
    final parent = regionById(regionId).parent;
    return parent != null && regions.contains(parent);
  }

  bool activeInSeason(Season season) => seasons.contains(season);
}
