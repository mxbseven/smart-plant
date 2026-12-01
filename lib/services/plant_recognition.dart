import '../data/plant_classes.dart';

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
}
