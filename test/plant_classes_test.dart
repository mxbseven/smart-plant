import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smart_plant/data/diseases.dart';
import 'package:smart_plant/data/plant_classes.dart';
import 'package:smart_plant/services/plant_preprocess.dart';
import 'package:smart_plant/services/plant_recognition.dart';

void main() {
  test('список классов совпадает с метками модели', () {
    final labels = File('assets/models/class_names.txt')
        .readAsStringSync()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    expect(kPlantClasses, hasLength(labels.length));
    for (var i = 0; i < labels.length; i++) {
      expect(kPlantClasses[i].className, labels[i], reason: 'класс $i');
    }
  });

  test('ссылки на болезни ведут в базу приложения', () {
    for (final plantClass in kPlantClasses) {
      final id = plantClass.diseaseId;
      if (id == null) continue;
      expect(diseaseById(id), isNotNull, reason: plantClass.className);
    }
  });

  test('здоровые классы помечены отдельно', () {
    final healthy =
        kPlantClasses.where((plantClass) => plantClass.isHealthy).toList();

    expect(healthy, isNotEmpty);
    expect(healthy.every((plantClass) => plantClass.diseaseId == null), isTrue);
    expect(
      kPlantClasses.where((plantClass) => plantClass.isHealthy).map(
            (plantClass) => plantClass.plant,
          ),
      contains('Томат'),
    );
  });

  test('подготовка фото даёт входной тензор модели', () {
    final source = img.Image(width: 300, height: 200);
    img.fill(source, color: img.ColorRgb8(10, 200, 30));
    final png = Uint8List.fromList(img.encodePng(source));

    final input = prepareModelInput(png);

    expect(input.length, kModelInputSize * kModelInputSize * 3 * 4);

    final view = ByteData.view(input.buffer);
    final center = (112 * kModelInputSize + 112) * 3;
    expect(view.getFloat32(center * 4, Endian.little), closeTo(10, 1));
    expect(view.getFloat32((center + 1) * 4, Endian.little), closeTo(200, 1));
    expect(view.getFloat32((center + 2) * 4, Endian.little), closeTo(30, 1));
  });

  test('битые байты дают понятную ошибку', () {
    expect(
      () => prepareModelInput(Uint8List.fromList(<int>[1, 2, 3])),
      throwsFormatException,
    );
  });

  test('список культур модели честный', () {
    final crops = knownCrops();

    expect(crops, hasLength(knownCropCount()));
    expect(crops, contains('томат'));
    expect(crops, isNot(contains('свёкла')));
    expect(crops, equals([...crops]..sort()));
  });

  test('сомнительный ответ не считается надёжным', () {
    final doubtful = PlantPrediction(
      plantClass: kPlantClasses.first,
      confidence: 0.64,
    );
    final solid = PlantPrediction(
      plantClass: kPlantClasses.first,
      confidence: 0.7,
    );

    expect(doubtful.isReliable, isFalse);
    expect(solid.isReliable, isTrue);
    expect(kConfidenceFloor, 0.7);
  });
}
