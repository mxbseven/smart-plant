import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant/data/diseases.dart';
import 'package:smart_plant/data/plant_classes.dart';

void main() {
  test('база болезней содержит 25 записей без повторов', () {
    expect(kDiseasesDatabase, hasLength(25));

    final ids = kDiseasesDatabase.map((disease) => disease.id).toSet();
    expect(ids, hasLength(kDiseasesDatabase.length));
  });

  test('ссылки oftenFollows ведут в базу приложения', () {
    for (final disease in kDiseasesDatabase) {
      for (final followsId in disease.oftenFollows) {
        expect(
          diseaseById(followsId),
          isNotNull,
          reason: '${disease.id} ссылается на $followsId',
        );
      }
    }
  });

  test('условия болезней заданы осмысленными порогами', () {
    for (final disease in kDiseasesDatabase) {
      final trigger = disease.trigger;
      final hasBounds = trigger.soilMin != null ||
          trigger.soilMax != null ||
          trigger.tempMin != null ||
          trigger.tempMax != null ||
          trigger.humidityMin != null ||
          trigger.humidityMax != null;
      expect(hasBounds, isTrue, reason: '${disease.id} без порогов');
      expect(disease.seasons, isNotEmpty, reason: '${disease.id} без сезона');
      expect(disease.regions, isNotEmpty, reason: '${disease.id} без региона');
    }
  });

  test('классы модели ссылаются только на существующие болезни', () {
    final linked = kPlantClasses
        .where((plantClass) => plantClass.diseaseId != null)
        .toList();

    // Распознавание по видео ведёт к карточке болезни в базе.
    expect(linked.length, greaterThanOrEqualTo(10));
    for (final plantClass in linked) {
      expect(
        diseaseById(plantClass.diseaseId!),
        isNotNull,
        reason: plantClass.className,
      );
    }
  });
}
