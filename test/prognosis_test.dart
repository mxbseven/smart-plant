import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_plant/data/diseases.dart';
import 'package:smart_plant/models/trigger.dart';
import 'package:smart_plant/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('пороги условий', () {
    test('активны только показания внутри диапазона', () {
      const trigger = Trigger(humidityMin: 70, tempMin: 18, tempMax: 25);

      expect(trigger.isActive(50, 20, 75), isTrue);
      expect(trigger.isActive(50, 20, 69), isFalse);
      expect(trigger.isActive(50, 26, 75), isFalse);
      expect(trigger.isActive(50, 17, 75), isFalse);
    });

    test('оценка совпадения растёт с глубиной внутри диапазона', () {
      const trigger = Trigger(humidityMin: 70);

      final edge = trigger.match(50, 20, 71);
      final deep = trigger.match(50, 20, 95);
      final far = trigger.match(50, 20, 40);

      expect(deep, greaterThan(edge));
      expect(edge, greaterThan(far));
      expect(deep, lessThanOrEqualTo(1));
      expect(far, greaterThanOrEqualTo(0));
    });

    test('показатели вне условия не влияют на оценку', () {
      const soilOnly = Trigger(soilMax: 35);

      expect(soilOnly.match(30, 40, 99), soilOnly.match(30, 5, 5));
      expect(soilOnly.reading(30, 40, 99), 'почва 30%');
    });
  });

  group('прогноз', () {
    test('все болезни базы имеют читаемое условие', () {
      for (final disease in kDiseasesDatabase) {
        expect(disease.triggerSummary, isNotEmpty);
        expect(disease.trigger.reading(50, 20, 50), isNotEmpty);
      }
    });

    test('совпадение условий поднимает болезнь вверх списка', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = await AppState.load();

      state.soil = 90;
      state.temperature = 16;
      state.humidity = 92;

      final items = state.prognosis();
      final top = items.first;

      expect(top.conditionActive, isTrue);
      expect(top.score, greaterThanOrEqualTo(50));
      expect(top.reasons.first, contains('Показания совпадают'));

      state.dispose();
    });
  });
}
