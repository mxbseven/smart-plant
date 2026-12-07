import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_plant/main.dart';
import 'package:smart_plant/state/app_state.dart';
import 'package:smart_plant/state/esp_ble.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('пакет Bluetooth', () {
    test('разбирает показания воздуха', () {
      final reading =
          parseBleReading('{"temp":24.5,"humidity":57}'.codeUnits);

      expect(reading, isNotNull);
      expect(reading!.temperature, 24.5);
      expect(reading.humidity, 57);
      expect(reading.soil, isNull);
    });

    test('поле soil подхватывается, если плата его шлёт', () {
      final reading =
          parseBleReading('{"temp":21.0,"humidity":50,"soil":63}'.codeUnits);

      expect(reading!.soil, 63);
    });

    test('битая строка и чужой JSON отбрасываются', () {
      expect(parseBleReading('oops'.codeUnits), isNull);
      expect(parseBleReading('[1,2,3]'.codeUnits), isNull);
      expect(parseBleReading('{"humidity":57}'.codeUnits), isNull);
      expect(parseBleReading('{"temp":"hot","humidity":57}'.codeUnits), isNull);
    });
  });

  testWidgets('монитор показывает подключение по Bluetooth',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    state.demoMode = false;
    state.connected = true;
    state.btState = EspBleState.connected;
    state.deviceSource = 'bluetooth';
    state.lastUpdate = DateTime.now();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Подключено: Bluetooth'), findsOneWidget);

    state.dispose();
  });

  testWidgets('монитор предупреждает об устаревших показаниях по Bluetooth',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    state.demoMode = false;
    state.connected = false;
    state.btState = EspBleState.connected;
    state.deviceSource = 'bluetooth';
    state.lastUpdate =
        DateTime.now().subtract(const Duration(minutes: 2));

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Подключено: Bluetooth'), findsOneWidget);
    expect(find.textContaining('обновлено'), findsOneWidget);

    state.dispose();
  });

  testWidgets('настройки дают подключить плату по Bluetooth',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Bluetooth'), findsOneWidget);
    expect(find.text('Не подключено'), findsOneWidget);
    expect(find.text('Подключить'), findsOneWidget);

    state.dispose();
  });
}
