/// Показания датчиков в момент замера.
class SensorSample {
  const SensorSample({
    required this.time,
    required this.soil,
    required this.temperature,
    required this.humidity,
  });

  final DateTime time;
  final int soil;
  final double temperature;
  final int humidity;
}
