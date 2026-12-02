/// Пороговые условия болезни по показаниям датчиков.
///
/// Пустое поле означает, что показатель не участвует в условии.
/// Пороги заданы так, как их читает база болезней:
/// почва (0-100%), температура (°C), влажность воздуха (0-100%).
class Trigger {
  const Trigger({
    this.soilMin,
    this.soilMax,
    this.tempMin,
    this.tempMax,
    this.humidityMin,
    this.humidityMax,
  });

  /// Нижняя граница влажности почвы, %.
  final double? soilMin;

  /// Верхняя граница влажности почвы, %.
  final double? soilMax;

  /// Нижняя граница температуры, °C.
  final double? tempMin;

  /// Верхняя граница температуры, °C.
  final double? tempMax;

  /// Нижняя граница влажности воздуха, %.
  final double? humidityMin;

  /// Верхняя граница влажности воздуха, %.
  final double? humidityMax;

  /// Ширина шкалы, в которой измеряется расстояние до порога.
  static const double soilSpan = 30;
  static const double tempSpan = 8;
  static const double humiditySpan = 30;

  /// Условие выполняется: каждый показатель внутри своего диапазона.
  ///
  /// Показатель без датчика (null) условие не подтверждает:
  /// неизвестное значение не считается нормой.
  bool isActive(int? soil, double temp, int humidity) =>
      _inside(soil?.toDouble(), soilMin, soilMax) &&
      _inside(temp, tempMin, tempMax) &&
      _inside(humidity.toDouble(), humidityMin, humidityMax);

  /// Насколько показания совпадают с условием, от 0 до 1.
  ///
  /// Внутри диапазона оценка растёт с расстоянием до ближайшего
  /// порога, снаружи падает по мере удаления от него. Среднее
  /// берётся только по показателям, участвующим в условии
  /// и имеющим датчик. Если измеренного ничего нет, совпадение 0.
  double match(int? soil, double temp, int humidity) {
    var sum = 0.0;
    var count = 0;

    void add(double? value, double? min, double? max, double span) {
      if (min == null && max == null) return;
      if (value == null) return;
      sum += _score(value, min, max, span);
      count++;
    }

    add(soil?.toDouble(), soilMin, soilMax, soilSpan);
    add(temp, tempMin, tempMax, tempSpan);
    add(humidity.toDouble(), humidityMin, humidityMax, humiditySpan);

    return count == 0 ? 0 : sum / count;
  }

  /// Текущие показатели, участвующие в условии.
  ///
  /// Показатель без датчика не попадает в список.
  String reading(int? soil, double temp, int humidity) {
    final parts = <String>[];
    if ((soilMin != null || soilMax != null) && soil != null) {
      parts.add('почва ${_fmt(soil.toDouble())}%');
    }
    if (tempMin != null || tempMax != null) {
      parts.add('температура ${_fmt(temp)} °C');
    }
    if (humidityMin != null || humidityMax != null) {
      parts.add('влажность воздуха ${_fmt(humidity.toDouble())}%');
    }
    return parts.join(', ');
  }

  /// Пустой диапазон показателя условие не ограничивает,
  /// неизвестное значение (null) условие не подтверждает.
  static bool _inside(double? value, double? min, double? max) {
    if (min == null && max == null) return true;
    if (value == null) return false;
    if (min != null && value < min) return false;
    if (max != null && value > max) return false;
    return true;
  }

  static double _score(double value, double? min, double? max, double span) {
    if (_inside(value, min, max)) {
      var depth = span;
      if (min != null) depth = _min(depth, value - min);
      if (max != null) depth = _min(depth, max - value);
      return 0.5 + 0.5 * _clamp(depth / span);
    }

    var gap = span;
    if (min != null && value < min) gap = _min(gap, min - value);
    if (max != null && value > max) gap = _min(gap, value - max);
    return 0.5 * (1 - _clamp(gap / span));
  }

  static double _min(double a, double b) => a < b ? a : b;

  static double _clamp(double value) =>
      value < 0 ? 0 : (value > 1 ? 1 : value);

  static String _fmt(double value) => value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}
