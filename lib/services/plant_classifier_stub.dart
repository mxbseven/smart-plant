import 'dart:typed_data';

import 'plant_recognition.dart';

/// Заглушка для платформ без TFLite: модель на вебе не запускается.
class PlantClassifier {
  PlantClassifier._();

  static bool get isSupported => false;

  static Future<List<PlantPrediction>> classify(
    Uint8List photoBytes, {
    int topK = 3,
  }) async {
    throw UnsupportedError('Модель не поддерживается на этой платформе');
  }
}
