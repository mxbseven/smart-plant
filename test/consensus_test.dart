import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant/data/plant_classes.dart';
import 'package:smart_plant/services/plant_recognition.dart';

PlantClass classNamed(String className) {
  return kPlantClasses.firstWhere(
    (plantClass) => plantClass.className == className,
  );
}

PlantPrediction vote(String className, double confidence) {
  return PlantPrediction(
    plantClass: classNamed(className),
    confidence: confidence,
  );
}

void main() {
  const tomato = 'Tomato___Late_blight';
  const potato = 'Potato___Early_blight';

  test('голосование выбирает класс с большинством кадров', () {
    final consensus = consensusOf([
      vote(tomato, 0.9),
      vote(potato, 0.5),
      vote(tomato, 0.8),
      vote(tomato, 0.7),
      vote(potato, 0.6),
    ]);

    expect(consensus, isNotNull);
    expect(consensus!.prediction.plantClass.className, tomato);
    // Средняя уверенность победителя: (0.9 + 0.8 + 0.7) / 3.
    expect(consensus.prediction.confidence, closeTo(0.8, 0.001));
    expect(consensus.votes, 3);
    expect(consensus.total, 5);
    expect(consensus.isMajority, isTrue);
  });

  test('при ничьей побеждает класс с большей средней уверенностью', () {
    final consensus = consensusOf([
      vote(tomato, 0.6),
      vote(tomato, 0.5),
      vote(potato, 0.95),
      vote(potato, 0.9),
    ]);

    expect(consensus, isNotNull);
    expect(consensus!.prediction.plantClass.className, potato);
    expect(consensus.prediction.confidence, closeTo(0.925, 0.001));
    expect(consensus.votes, 2);
    expect(consensus.total, 4);
    // Ровно половина кадров: большинства нет, плашка честно сомневается.
    expect(consensus.isMajority, isFalse);
  });

  test('одиночный кадр образует окно из одного голоса', () {
    final consensus = consensusOf([vote(tomato, 0.75)]);

    expect(consensus, isNotNull);
    expect(consensus!.votes, 1);
    expect(consensus.total, 1);
    expect(consensus.isMajority, isTrue);
  });

  test('пустое окно не даёт ответа', () {
    expect(consensusOf([]), isNull);
  });

  test('уверенность победителя не выходит за пределы модели', () {
    final consensus = consensusOf([
      vote(tomato, 1.4),
      vote(tomato, 1.4),
    ]);

    expect(consensus, isNotNull);
    expect(consensus!.prediction.confidence, 1.0);
    expect(consensus.prediction.percent, 100);
  });
}
