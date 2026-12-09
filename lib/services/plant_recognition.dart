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

/// Итог голосования по окну кадров с видео.
///
/// Один кадр с камеры шумный: модель на соседних кадрах может
/// назвать разные классы. Голосование берёт класс, который чаще
/// всего встречался, и среднюю уверенность по нему.
class Consensus {
  const Consensus({
    required this.prediction,
    required this.votes,
    required this.total,
  });

  /// Усреднённый ответ по классу-победителю.
  final PlantPrediction prediction;

  /// Сколько кадров назвали этот класс.
  final int votes;

  /// Сколько кадров было в окне.
  final int total;

  /// Победитель набрал большинство кадров окна.
  bool get isMajority => votes * 2 > total;
}

/// Голосование по окну кадров, пустое окно даёт null.
///
/// При равенстве голосов побеждает класс с большей средней
/// уверенностью модели.
Consensus? consensusOf(List<PlantPrediction> window) {
  if (window.isEmpty) return null;

  final byClass = <String, List<PlantPrediction>>{};
  for (final prediction in window) {
    byClass
        .putIfAbsent(prediction.plantClass.className, () => <PlantPrediction>[])
        .add(prediction);
  }

  String? bestKey;
  var bestVotes = 0;
  var bestAverage = -1.0;

  byClass.forEach((key, predictions) {
    var sum = 0.0;
    for (final prediction in predictions) {
      sum += prediction.confidence;
    }
    final average = sum / predictions.length;
    if (predictions.length > bestVotes ||
        (predictions.length == bestVotes && average > bestAverage)) {
      bestKey = key;
      bestVotes = predictions.length;
      bestAverage = average;
    }
  });

  final winners = byClass[bestKey]!;
  return Consensus(
    prediction: PlantPrediction(
      plantClass: winners.first.plantClass,
      confidence: bestAverage.clamp(0.0, 1.0),
    ),
    votes: bestVotes,
    total: window.length,
  );
}
