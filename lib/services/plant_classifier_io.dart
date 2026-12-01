import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../data/plant_classes.dart';
import 'plant_preprocess.dart';
import 'plant_recognition.dart';

/// Офлайн-классификатор болезней по фото.
///
/// Модель int8 из assets/models загружается один раз и работает
/// на устройстве, фото никуда не отправляется.
class PlantClassifier {
  PlantClassifier._();

  static bool get isSupported => true;

  static const String _modelAsset = 'assets/models/plant_disease_int8.tflite';
  static const String _labelsAsset = 'assets/models/class_names.txt';

  static Interpreter? _interpreter;
  static List<String>? _labels;
  static Future<Interpreter>? _loading;

  /// Возвращает [topK] наиболее вероятных классов для байтов фото.
  static Future<List<PlantPrediction>> classify(
    Uint8List photoBytes, {
    int topK = 3,
  }) async {
    final input = await compute(prepareModelInput, photoBytes);
    final interpreter = await _ensureReady();
    final labels = _labels!;

    final outputSize = interpreter.getOutputTensor(0).shape.fold<int>(
          1,
          (total, dimension) => total * dimension,
        );
    if (outputSize != labels.length) {
      throw StateError(
        'Модель выдаёт $outputSize классов, а меток ${labels.length}',
      );
    }

    final output = <List<double>>[List.filled(outputSize, 0.0)];
    interpreter.run(input, output);

    final scores = output.first;
    final order = List<int>.generate(scores.length, (index) => index)
      ..sort((a, b) => scores[b].compareTo(scores[a]));

    final predictions = <PlantPrediction>[];
    for (final index in order) {
      if (predictions.length >= topK) break;
      final plantClass = plantClassAt(index);
      if (plantClass == null) continue;
      predictions.add(
        PlantPrediction(
          plantClass: plantClass,
          confidence: scores[index].clamp(0.0, 1.0),
        ),
      );
    }
    return predictions;
  }

  static Future<Interpreter> _ensureReady() async {
    if (_interpreter != null) return _interpreter!;
    return _loading ??= _load();
  }

  static Future<Interpreter> _load() async {
    final rawLabels = await rootBundle.loadString(_labelsAsset);
    final labels = rawLabels
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (labels.isEmpty) {
      throw StateError('Список меток пуст');
    }

    final interpreter = await Interpreter.fromAsset(_modelAsset);
    _labels = labels;
    _interpreter = interpreter;
    return interpreter;
  }
}
