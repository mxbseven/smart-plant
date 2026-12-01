import '../data/plant_classes.dart';

/// Порог уверенности модели. Ниже него ответ не считается надёжным:
/// на листе растения вне набора модель всё равно выдаёт класс,
/// потому что в её выходе нет варианта «не знаю».
const double kConfidenceFloor = 0.7;

/// Один вариант распознавания: класс модели и уверенность модели.
class PlantPrediction {
  const PlantPrediction({
    required this.plantClass,
    required this.confidence,
  });

  final PlantClass plantClass;

  /// Вероятность от 0 до 1, как её выдала модель.
  final double confidence;

  String get plant => plantClass.plant;

  String get disease => plantClass.disease;

  String? get diseaseId => plantClass.diseaseId;

  bool get isHealthy => plantClass.isHealthy;

  int get percent => (confidence * 100).round();

  bool get isReliable => confidence >= kConfidenceFloor;
}
