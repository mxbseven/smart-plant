import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// UUID сервиса и характеристики из прошивки arduino/esp32_ble.
const String kEspBleServiceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
const String kEspBleCharUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';

/// Имя ESP32 из прошивки: запасной признак при поиске.
const String kEspBleDeviceName = 'ESP32-Plant';

/// Фаза Bluetooth-подключения: состояние для честных подписей.
enum EspBleState { idle, searching, connecting, connected, failed }

/// Показания из BLE-пакета: воздух обязателен, почва не шлётся.
class BleReading {
  const BleReading({
    required this.temperature,
    required this.humidity,
    this.soil,
  });

  final double temperature;
  final int humidity;
  final int? soil;
}

/// Разбор JSON-пакета с характеристики.
///
/// Возвращает null для битой строки или пакета без temp и humidity.
BleReading? parseBleReading(List<int> data) {
  try {
    final decoded = jsonDecode(utf8.decode(data));
    if (decoded is! Map<String, dynamic>) return null;
    final temperature = decoded['temp'];
    final humidity = decoded['humidity'];
    if (temperature is! num || humidity is! num) return null;
    final soil = decoded['soil'];
    return BleReading(
      temperature: temperature.toDouble(),
      humidity: humidity.round(),
      soil: soil is num ? soil.round() : null,
    );
  } catch (_) {
    return null;
  }
}

/// Подключение к ESP32 по BLE: поиск сервиса показаний и подписка.
///
/// Ошибки возвращаются текстом, успех — null: интерфейс показывает
/// их как есть, без ложного «подключено».
class EspBleLink {
  StreamSubscription<BluetoothConnectionState>? _stateSub;
  StreamSubscription<List<int>>? _dataSub;
  BluetoothDevice? _device;
  bool _closing = false;

  Future<String?> connectAndListen({
    required void Function(EspBleState phase, String message) onProgress,
    required void Function(BleReading reading) onReading,
    required void Function(String reason) onLost,
  }) async {
    await disconnect();

    if (kIsWeb) {
      return 'Bluetooth работает в установленном приложении, не в браузере';
    }

    onProgress(EspBleState.searching, 'Ищем ESP32 поблизости');
    final BluetoothDevice device;
    try {
      device = await _findDevice();
    } on TimeoutException {
      return 'ESP32 не найден, проверьте, что плата включена';
    } catch (_) {
      return 'Не удалось начать поиск, включите Bluetooth на телефоне';
    }

    try {
      onProgress(EspBleState.connecting, 'Подключаемся к ESP32');
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 15),
      );
      final characteristic = await _findCharacteristic(device);
      if (characteristic == null) {
        await device.disconnect();
        return 'ESP32 найден, но показания не отвечают, перезагрузите плату';
      }

      await characteristic.setNotifyValue(true);
      _device = device;
      _dataSub = characteristic.onValueReceived.listen((data) {
        final reading = parseBleReading(data);
        if (reading != null) onReading(reading);
      });
      _stateSub = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected && !_closing) {
          onLost('Связь с ESP32 прервалась');
        }
      });
      return null;
    } catch (_) {
      await disconnect();
      return 'Не удалось подключиться к ESP32, проверьте, что плата включена';
    }
  }

  /// Поиск устройства с сервисом показаний. Бросает TimeoutException,
  /// если плата не появилась за отведённое время.
  Future<BluetoothDevice> _findDevice() async {
    const scanWindow = Duration(seconds: 8);
    final found = Completer<BluetoothDevice>();
    var accepting = false;

    final subscription = FlutterBluePlus.scanResults.listen((results) {
      if (!accepting || found.isCompleted) return;
      for (final result in results) {
        final uuids = result.advertisementData.serviceUuids;
        final byUuid = uuids.contains(Guid(kEspBleServiceUuid));
        final byName =
            result.advertisementData.advName == kEspBleDeviceName;
        if (byUuid || byName) {
          found.complete(result.device);
          return;
        }
      }
    });

    try {
      await FlutterBluePlus.startScan(
        withServices: [Guid(kEspBleServiceUuid)],
        timeout: scanWindow,
        // Разрешения запрашивает плагин, а геолокация для
        // neverForLocation-скана не нужна.
        androidCheckLocationServices: false,
      );
      accepting = true;
      final device =
          await found.future.timeout(scanWindow + const Duration(seconds: 2));
      return device;
    } finally {
      await subscription.cancel();
      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
      }
    }
  }

  Future<BluetoothCharacteristic?> _findCharacteristic(
    BluetoothDevice device,
  ) async {
    final services = await device.discoverServices();
    for (final service in services) {
      for (final characteristic in service.characteristics) {
        if (characteristic.uuid == Guid(kEspBleCharUuid)) {
          return characteristic;
        }
      }
    }
    return null;
  }

  /// Отключение без уведомления об ошибке: это намеренное действие.
  Future<void> disconnect() async {
    _closing = true;
    final stateSub = _stateSub;
    final dataSub = _dataSub;
    final device = _device;
    _stateSub = null;
    _dataSub = null;
    _device = null;
    await stateSub?.cancel();
    await dataSub?.cancel();
    if (device != null) {
      try {
        await device.disconnect();
      } catch (_) {}
    }
    _closing = false;
  }

  void dispose() {
    _stateSub?.cancel();
    _dataSub?.cancel();
  }
}
