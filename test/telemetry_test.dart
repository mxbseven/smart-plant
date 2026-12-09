import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_plant/main.dart';
import 'package:smart_plant/models/sensor_sample.dart';
import 'package:smart_plant/models/trigger.dart';
import 'package:smart_plant/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('тренд показаний', () {
    test('считает изменение за доступное окно', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = await AppState.load();

      state.samples.clear();
      final base = DateTime(2026, 1, 1, 12);
      for (var i = 0; i <= 40; i++) {
        state.samples.add(SensorSample(
          time: base.add(Duration(seconds: i * 3)),
          soil: 60,
          temperature: 20 + i * 0.1,
          humidity: 50,
        ));
      }

      final trend = state.trend((sample) => sample.temperature);
      expect(trend, isNotNull);
      expect(trend!.$2, 120);
      expect(trend.$1, closeTo(4.0, 0.001));

      state.dispose();
    });

    test('возвращает null, когда окно слишком короткое', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = await AppState.load();

      state.samples.clear();
      final base = DateTime(2026, 1, 1, 12);
      state.samples.add(SensorSample(
        time: base,
        soil: 60,
        temperature: 20,
        humidity: 50,
      ));
      state.samples.add(SensorSample(
        time: base.add(const Duration(seconds: 3)),
        soil: 60,
        temperature: 21,
        humidity: 50,
      ));

      expect(state.trend((sample) => sample.temperature), isNull);

      state.dispose();
    });
  });

  group('условия без датчика почвы', () {
    test('неизвестная почва не подтверждает почвенное условие', () {
      const soilOnly = Trigger(soilMax: 35);
      const airOnly = Trigger(humidityMin: 70);
      const mixed = Trigger(soilMax: 35, humidityMin: 70);

      expect(soilOnly.isActive(null, 20, 50), isFalse);
      expect(airOnly.isActive(null, 20, 75), isTrue);
      expect(mixed.isActive(null, 20, 80), isFalse);

      expect(soilOnly.match(null, 20, 50), 0);
      expect(mixed.match(null, 20, 80), greaterThan(0));

      expect(soilOnly.reading(null, 20, 50), '');
      expect(mixed.reading(null, 20, 80), 'влажность воздуха 80%');
    });
  });

  group('ответ устройства', () {
    late HttpServer server;
    late String body;
    HttpOverrides? previousOverrides;

    setUp(() async {
      // Биндинг подменяет HttpClient на заглушку с кодом 400,
      // а здесь нужен настоящий запрос к локальному серверу.
      previousOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    });

    tearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = previousOverrides;
    });

    Future<AppState> connect() async {
      server.listen((request) {
        request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(body);
        request.response.close();
      });
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = await AppState.load();
      await state.updateConnection(
        ip: '127.0.0.1:${server.port}',
        streamUrl: '',
      );
      return state;
    }

    test('без поля soil почва помечается отсутствующей', () async {
      body = '{"temp":26.5,"humidity":61,"source":"usb"}';
      final state = await connect();

      expect(state.connected, isTrue);
      expect(state.soilAvailable, isFalse);
      expect(state.temperature, 26.5);
      expect(state.humidity, 61);
      expect(state.deviceSource, 'usb');
      expect(state.lastUpdate, isNotNull);

      state.dispose();
    });

    test('с полем soil значение почвы обновляется', () async {
      body = '{"soil":45,"temp":21.0,"humidity":55}';
      final state = await connect();

      expect(state.connected, isTrue);
      expect(state.soilAvailable, isTrue);
      expect(state.soil, 45);
      expect(state.deviceSource, '');

      state.dispose();
    });
  });

  testWidgets('монитор показывает изменение показаний за окно',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    // Первый опрос к плате завершается отдельно: даём ему отработать,
    // иначе он допишет своё показание в уже заполненный график.
    await tester.pump();
    state.samples.clear();
    final base = DateTime.now().subtract(const Duration(minutes: 10));
    for (var i = 0; i <= 200; i++) {
      state.samples.add(SensorSample(
        time: base.add(Duration(seconds: i * 3)),
        soil: 60,
        temperature: 20 + i * 0.05,
        humidity: 50 + i ~/ 10,
      ));
    }

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();

    expect(find.text('за 10 мин: +10.0 °C'), findsOneWidget);
    expect(find.text('за 10 мин: +20%'), findsOneWidget);

    state.dispose();
  });

  testWidgets('монитор показывает плашку камеры без демо-режима',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();

    expect(find.text('Камера'), findsOneWidget);
    expect(find.textContaining('Демо'), findsNothing);

    state.dispose();
  });

  testWidgets('монитор честно показывает отсутствие датчика почвы',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();
    state.soilAvailable = false;

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();

    expect(find.text('нет датчика почвы'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);

    state.dispose();
  });

  testWidgets('подпись связи показывает USB-мост и время обновления',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    // Первый опрос завершается после установки значений иначе
    // он перепишет подпись связи на «Нет связи».
    await tester.pump();

    state.connected = true;
    state.deviceSource = 'usb';
    state.espIp = '192.168.1.5';
    state.lastUpdate = DateTime.now();

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Подключено: USB-мост'), findsOneWidget);
    expect(find.textContaining('обновлено'), findsOneWidget);

    state.dispose();
  });
}
