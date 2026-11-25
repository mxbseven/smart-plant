import 'dart:convert';

/// Пороги, при нарушении которых пишется событие в журнал.
class Thresholds {
  const Thresholds({
    this.soilMin = 35,
    this.soilMax = 85,
    this.tempMin = 12,
    this.tempMax = 30,
    this.humidityMin = 30,
    this.humidityMax = 80,
  });

  final int soilMin;
  final int soilMax;
  final double tempMin;
  final double tempMax;
  final int humidityMin;
  final int humidityMax;

  Thresholds copyWith({
    int? soilMin,
    int? soilMax,
    double? tempMin,
    double? tempMax,
    int? humidityMin,
    int? humidityMax,
  }) {
    return Thresholds(
      soilMin: soilMin ?? this.soilMin,
      soilMax: soilMax ?? this.soilMax,
      tempMin: tempMin ?? this.tempMin,
      tempMax: tempMax ?? this.tempMax,
      humidityMin: humidityMin ?? this.humidityMin,
      humidityMax: humidityMax ?? this.humidityMax,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'soilMin': soilMin,
        'soilMax': soilMax,
        'tempMin': tempMin,
        'tempMax': tempMax,
        'humidityMin': humidityMin,
        'humidityMax': humidityMax,
      };

  static Thresholds decode(String? raw) {
    if (raw == null || raw.isEmpty) return const Thresholds();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const Thresholds();
      return Thresholds(
        soilMin: (decoded['soilMin'] as num?)?.toInt() ?? 35,
        soilMax: (decoded['soilMax'] as num?)?.toInt() ?? 85,
        tempMin: (decoded['tempMin'] as num?)?.toDouble() ?? 12,
        tempMax: (decoded['tempMax'] as num?)?.toDouble() ?? 30,
        humidityMin: (decoded['humidityMin'] as num?)?.toInt() ?? 30,
        humidityMax: (decoded['humidityMax'] as num?)?.toInt() ?? 80,
      );
    } catch (_) {
      return const Thresholds();
    }
  }
}
