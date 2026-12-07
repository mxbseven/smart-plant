import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/diseases.dart';
import '../data/regions.dart';
import '../models/disease.dart';
import '../models/journal_event.dart';
import '../models/prognosis_item.dart';
import '../models/sensor_sample.dart';
import '../models/thresholds.dart';
import '../models/trigger.dart';
import '../models/violation.dart';
import '../theme/app_theme.dart';
import 'esp_ble.dart';

/// Состояние приложения: настройки связи, показания датчиков,
/// история растения, график и журнал событий.
class AppState extends ChangeNotifier {
  AppState._();

  static const Duration pollInterval = Duration(seconds: 3);

  /// Показания старше этого срока считаются устаревшими.
  static const Duration readingStaleAfter = Duration(seconds: 10);
  static const int maxSamples = 400;
  static const int maxEvents = 150;

  late final SharedPreferences _prefs;
  final Random _random = Random();

  String espIp = '192.168.4.1';
  String camUrl = 'http://192.168.4.1:81/stream';
  bool demoMode = true;
  String regionId = kWorldId;
  Thresholds thresholds = const Thresholds();
  AppThemeStyle themeStyle = AppThemeStyle.light;

  bool connected = false;
  int cameraAngle = 0;
  int soil = 68;
  double temperature = 24.0;
  int humidity = 57;

  /// Датчик почвы присутствует: устройство шлёт значение или нет.
  bool soilAvailable = true;

  /// Источник показаний из ответа устройства: 'usb', 'wifi' или
  /// пустая строка, если устройство не называет себя.
  String deviceSource = '';

  /// Время последнего ответа устройства.
  DateTime? lastUpdate;

  /// Фаза Bluetooth-подключения к ESP32.
  EspBleState btState = EspBleState.idle;

  /// Ход или ошибка последней попытки Bluetooth-подключения.
  String btMessage = '';

  final Set<String> historyIds = <String>{'powdery_mildew'};
  final List<SensorSample> samples = <SensorSample>[];
  final List<JournalEvent> events = <JournalEvent>[];

  final Map<String, Violation> _active = <String, Violation>{};
  final EspBleLink _ble = EspBleLink();
  Timer? _timer;

  static Future<AppState> load() async {
    final state = AppState._();
    final prefs = await SharedPreferences.getInstance();
    state._prefs = prefs;

    state.espIp = prefs.getString('esp_ip') ?? state.espIp;
    state.camUrl = prefs.getString('cam_url') ?? state.camUrl;
    state.demoMode = prefs.getBool('demo_mode') ?? state.demoMode;
    state.regionId = prefs.getString('region_id') ?? state.regionId;
    state.thresholds = Thresholds.decode(prefs.getString('thresholds'));

    final savedStyle =
        AppThemeStyle.values.asNameMap()[prefs.getString('theme_style')];
    state.themeStyle = savedStyle ?? AppThemeStyle.light;
    Palette.apply(state.themeStyle);

    final savedHistory = prefs.getStringList('history_ids');
    state.historyIds
      ..clear()
      ..addAll(savedHistory ?? <String>['powdery_mildew']);

    state.events.addAll(_decodeEvents(prefs.getString('events')));
    state.samples.add(state._sample());
    state._timer = Timer.periodic(pollInterval, (_) => state._poll());
    state._poll();
    return state;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ble.dispose();
    super.dispose();
  }

  SensorSample _sample() => SensorSample(
        time: DateTime.now(),
        soil: soil,
        temperature: temperature,
        humidity: humidity,
      );

  List<Violation> get activeViolations =>
      List<Violation>.unmodifiable(_active.values);

  /// Изменение показателя за окно не длиннее 10 минут.
  ///
  /// Возвращает изменение и длительность окна в секундах.
  /// null, когда замеров слишком мало для сравнения.
  (double, int)? trend(double Function(SensorSample sample) read) {
    if (samples.length < 2) return null;
    final last = samples.last;
    var past = samples.first;
    for (var i = samples.length - 2; i >= 0; i--) {
      past = samples[i];
      if (last.time.difference(past.time).inSeconds >= 600) break;
    }
    final seconds = last.time.difference(past.time).inSeconds;
    if (seconds < 30) return null;
    return (read(last) - read(past), seconds);
  }

  // ---------------------------------------------------------------- опрос

  Future<void> _poll() async {
    if (demoMode) {
      _simulate();
      connected = true;
    } else if (btState == EspBleState.connected) {
      // Показания приходят сами по Bluetooth, опрос по HTTP не нужен.
      connected = lastUpdate != null &&
          DateTime.now().difference(lastUpdate!) < readingStaleAfter;
    } else {
      connected = await _fetchSensors();
    }
    samples.add(_sample());
    if (samples.length > maxSamples) {
      samples.removeRange(0, samples.length - maxSamples);
    }
    _checkThresholds();
    notifyListeners();
  }

  Future<bool> _fetchSensors() async {
    try {
      final uri = Uri.parse('http://$espIp/api/sensors');
      final response = await http.get(uri).timeout(const Duration(seconds: 2));
      if (response.statusCode != 200) return false;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      soilAvailable = data['soil'] is num;
      if (soilAvailable) soil = (data['soil'] as num).toInt();
      temperature = (data['temp'] as num?)?.toDouble() ?? temperature;
      humidity = (data['humidity'] as num?)?.toInt() ?? humidity;
      deviceSource = (data['source'] as String?) ?? '';
      lastUpdate = DateTime.now();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _simulate() {
    soilAvailable = true;
    soil = (soil + _drift(3)).clamp(10, 100).toInt();
    temperature =
        (temperature + _driftDouble(0.4)).clamp(10.0, 40.0).toDouble();
    humidity = (humidity + _drift(3)).clamp(20, 95).toInt();
  }

  int _drift(int amplitude) => _random.nextInt(amplitude * 2 + 1) - amplitude;

  double _driftDouble(double amplitude) =>
      (_random.nextDouble() * 2 - 1) * amplitude;

  // ----------------------------------------------------------- пороги

  List<Violation> _currentViolations() {
    final t = thresholds;
    final list = <Violation>[];

    if (soilAvailable && soil < t.soilMin) {
      list.add(Violation(
        id: 'soil_low',
        title: 'Почва суше нормы',
        detail: '$soil% при нижней границе ${t.soilMin}%',
        resolved: 'Почва в пределах ${t.soilMin}-${t.soilMax}%',
        severity: EventSeverity.warning,
      ));
    }
    if (soilAvailable && soil > t.soilMax) {
      list.add(Violation(
        id: 'soil_high',
        title: 'Почва влажнее нормы',
        detail: '$soil% при верхней границе ${t.soilMax}%',
        resolved: 'Почва в пределах ${t.soilMin}-${t.soilMax}%',
        severity: EventSeverity.warning,
      ));
    }
    if (temperature < t.tempMin) {
      list.add(Violation(
        id: 'temp_low',
        title: 'Температура ниже нормы',
        detail:
            '${temperature.toStringAsFixed(1)} °C при нижней границе ${t.tempMin.toStringAsFixed(0)} °C',
        resolved:
            'Температура в пределах ${t.tempMin.toStringAsFixed(0)}-${t.tempMax.toStringAsFixed(0)} °C',
        severity: EventSeverity.warning,
      ));
    }
    if (temperature > t.tempMax) {
      list.add(Violation(
        id: 'temp_high',
        title: 'Температура выше нормы',
        detail:
            '${temperature.toStringAsFixed(1)} °C при верхней границе ${t.tempMax.toStringAsFixed(0)} °C',
        resolved:
            'Температура в пределах ${t.tempMin.toStringAsFixed(0)}-${t.tempMax.toStringAsFixed(0)} °C',
        severity: EventSeverity.critical,
      ));
    }
    if (humidity < t.humidityMin) {
      list.add(Violation(
        id: 'hum_low',
        title: 'Воздух суше нормы',
        detail: '$humidity% при нижней границе ${t.humidityMin}%',
        resolved: 'Воздух в пределах ${t.humidityMin}-${t.humidityMax}%',
        severity: EventSeverity.warning,
      ));
    }
    if (humidity > t.humidityMax) {
      list.add(Violation(
        id: 'hum_high',
        title: 'Воздух влажнее нормы',
        detail: '$humidity% при верхней границе ${t.humidityMax}%',
        resolved: 'Воздух в пределах ${t.humidityMin}-${t.humidityMax}%',
        severity: EventSeverity.warning,
      ));
    }
    return list;
  }

  void _checkThresholds() {
    final now = DateTime.now();
    final current = <String, Violation>{
      for (final violation in _currentViolations()) violation.id: violation,
    };

    current.forEach((id, violation) {
      if (!_active.containsKey(id)) {
        _addEvent(JournalEvent(
          id: '${now.microsecondsSinceEpoch}:$id',
          time: now,
          severity: violation.severity,
          title: violation.title,
          detail: violation.detail,
        ));
      }
    });

    _active.forEach((id, violation) {
      if (!current.containsKey(id)) {
        _addEvent(JournalEvent(
          id: '${now.microsecondsSinceEpoch}:$id:ok',
          time: now,
          severity: EventSeverity.info,
          title: 'Показатели вернулись в норму',
          detail: violation.resolved,
        ));
      }
    });

    _active
      ..clear()
      ..addAll(current);
  }

  void _addEvent(JournalEvent event) {
    events.insert(0, event);
    if (events.length > maxEvents) {
      events.removeRange(maxEvents, events.length);
    }
    _saveEvents();
  }

  void _saveEvents() {
    final raw = jsonEncode(events.map((e) => e.toJson()).toList());
    _prefs.setString('events', raw);
  }

  static List<JournalEvent> _decodeEvents(String? raw) {
    if (raw == null || raw.isEmpty) return <JournalEvent>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <JournalEvent>[];
      return decoded
          .map((item) =>
              JournalEvent.fromJson((item as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return <JournalEvent>[];
    }
  }

  // -------------------------------------------------------- прогноз

  /// Текущая почва для условий болезней: null, когда датчика нет.
  int? get _soilOrNull => soilAvailable ? soil : null;

  /// Правила расчёта: база, совпадение с порогом, динамика показаний,
  /// история болезни, сезон и регион.
  ///
  /// Вместо бинарного «условие выполняется или нет» показания
  /// оцениваются по степени совпадения с порогом, а история
  /// подсказывает, ухудшаются или улучшаются условия.
  List<PrognosisItem> prognosis() {
    final season = seasonOf(DateTime.now());
    final items = <PrognosisItem>[];

    for (final disease in kDiseasesDatabase) {
      if (!disease.coversRegion(regionId)) continue;

      final trigger = disease.trigger;
      final active = trigger.isActive(_soilOrNull, temperature, humidity);
      final match = trigger.match(_soilOrNull, temperature, humidity);

      var score = 10;
      final reasons = <String>[];

      if (active) {
        score += 45;
        reasons.add('Показания совпадают с условием. ${disease.triggerSummary}');

        final sustained = _sustainedSeconds(trigger);
        if (sustained >= 120) {
          score += 10;
          reasons.add('Условие держится уже ${sustained ~/ 60} мин');
        }
      } else if (match >= 0.45) {
        score += (30 * (match - 0.45) / 0.55).round();
        reasons.add('Показания приближаются к порогу. ${disease.triggerSummary}');
        reasons.add(
          'Сейчас: ${trigger.reading(_soilOrNull, temperature, humidity)}',
        );
      }

      final trend = _matchTrend(trigger);
      if (trend >= 0.1) {
        score += 8;
        reasons.add('Показания ухудшаются');
      } else if (trend <= -0.1) {
        score -= 6;
        reasons.add('Показания идут на поправку');
      }

      final followedBy = <String>[];
      for (final pastId in historyIds) {
        if (disease.oftenFollows.contains(pastId)) {
          final past = diseaseById(pastId);
          if (past != null) followedBy.add(past.name);
        }
      }
      if (followedBy.isNotEmpty) {
        score += 30;
        final names =
            followedBy.map((name) => '«$name»').join(', ');
        reasons.add('Часто бывает после $names');
      }

      if (disease.activeInSeason(season)) {
        score += 14;
        reasons.add('Активна в сезон: ${season.label}');
      }

      final regionSpecific = regionId != kWorldId &&
          !disease.regions.contains(kWorldId) &&
          disease.coversRegion(regionId);
      if (regionSpecific) {
        score += 12;
        reasons.add('Чаще встречается в выбранном регионе');
      }

      if (reasons.isEmpty) {
        reasons.add('Условия не совпадают');
      }

      items.add(PrognosisItem(
        disease: disease,
        score: score.clamp(5, 97).toInt(),
        reasons: reasons,
        conditionActive: active,
      ));
    }

    items.sort((a, b) => b.score.compareTo(a.score));
    return items;
  }

  /// Сколько секунд условие выполняется непрерывно по истории замеров.
  int _sustainedSeconds(Trigger trigger) {
    var count = 0;
    for (var i = samples.length - 1; i >= 0; i--) {
      final sample = samples[i];
      if (!trigger.isActive(_soilOrNull, sample.temperature, sample.humidity)) {
        break;
      }
      count++;
    }
    if (count == 0) return 0;
    // Первый замер из списка не покрывает интервал до предыдущего.
    return (count - 1) * pollInterval.inSeconds;
  }

  /// Насколько совпадение с условием изменилось за последние замеры.
  ///
  /// Отрицательное значение означает, что показания отдаляются
  /// от порога, положительное — что приближаются.
  double _matchTrend(Trigger trigger) {
    if (samples.length < 3) return 0;
    final current = trigger.match(_soilOrNull, temperature, humidity);
    final half = samples.length ~/ 2;
    final past = samples[half];
    final previous = trigger.match(
      _soilOrNull,
      past.temperature,
      past.humidity,
    );
    return current - previous;
  }

  // --------------------------------------------------------- действия

  Future<void> updateConnection({
    required String ip,
    required String streamUrl,
    required bool demo,
  }) async {
    espIp = ip;
    camUrl = streamUrl;
    demoMode = demo;
    // Настройка Wi-Fi: ошибка прошлого поиска Bluetooth неактуальна.
    if (btState == EspBleState.failed) {
      btState = EspBleState.idle;
      btMessage = '';
    }
    await _prefs.setString('esp_ip', espIp);
    await _prefs.setString('cam_url', camUrl);
    await _prefs.setBool('demo_mode', demoMode);
    notifyListeners();
    await _poll();
  }

  Future<String> testConnection() async {
    if (demoMode) return 'Демо-режим, запросы к плате отключены';
    try {
      final uri = Uri.parse('http://$espIp/api/sensors');
      final response = await http.get(uri).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) return 'Связь с устройством установлена';
      return 'Устройство ответило кодом ${response.statusCode}';
    } catch (_) {
      return 'Не удалось подключиться к $espIp';
    }
  }

  /// Поиск ESP32 по сервису показаний и подписка на его пакеты.
  ///
  /// Демо-режим выключается: подключаемся ради настоящих показаний.
  /// Если поиск не удался, демо возвращается, чтобы экран не пустел.
  /// Возвращает пустую строку при успехе и текст ошибки иначе.
  Future<String> connectBluetooth() async {
    final wasDemo = demoMode;
    if (demoMode) {
      demoMode = false;
      await _prefs.setBool('demo_mode', false);
      notifyListeners();
    }

    btState = EspBleState.searching;
    btMessage = 'Ищем ESP32 поблизости';
    notifyListeners();

    final error = await _ble.connectAndListen(
      onProgress: (phase, message) {
        btState = phase;
        btMessage = message;
        notifyListeners();
      },
      onReading: _applyBleReading,
      onLost: _onBluetoothLost,
    );

    if (error == null) {
      btState = EspBleState.connected;
      btMessage = '';
      connected = true;
      notifyListeners();
      return 'Подключено по Bluetooth';
    }

    await _ble.disconnect();
    btState = EspBleState.failed;
    btMessage = error;
    if (wasDemo) {
      demoMode = true;
      await _prefs.setBool('demo_mode', true);
    }
    notifyListeners();
    return error;
  }

  Future<void> disconnectBluetooth() async {
    await _ble.disconnect();
    btState = EspBleState.idle;
    btMessage = '';
    notifyListeners();
  }

  void _onBluetoothLost(String reason) {
    btState = EspBleState.failed;
    btMessage = reason;
    connected = false;
    notifyListeners();
  }

  /// Приём пакета с ESP32: воздух есть всегда, датчика почвы нет.
  void _applyBleReading(BleReading reading) {
    soilAvailable = reading.soil != null;
    if (reading.soil != null) soil = reading.soil!;
    temperature = reading.temperature;
    humidity = reading.humidity;
    deviceSource = 'bluetooth';
    lastUpdate = DateTime.now();
    connected = true;
    notifyListeners();
  }

  Future<void> setAngle(int value) async {
    cameraAngle = value.clamp(0, 360).toInt();
    notifyListeners();
    if (demoMode) return;
    try {
      await http
          .get(Uri.parse('http://$espIp/api/servo?angle=$cameraAngle'))
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  void setTheme(AppThemeStyle value) {
    themeStyle = value;
    Palette.apply(value);
    _prefs.setString('theme_style', value.name);
    notifyListeners();
  }

  void setRegion(String id) {
    regionId = id;
    _prefs.setString('region_id', id);
    notifyListeners();
  }

  void setThresholds(Thresholds value) {
    thresholds = value;
    _prefs.setString('thresholds', jsonEncode(value.toJson()));
    _checkThresholds();
    notifyListeners();
  }

  void toggleHistory(String id) {
    if (historyIds.contains(id)) {
      historyIds.remove(id);
    } else {
      historyIds.add(id);
    }
    _prefs.setStringList('history_ids', historyIds.toList());
    notifyListeners();
  }

  void clearEvents() {
    events.clear();
    _saveEvents();
    notifyListeners();
  }

  void setDemoValues({
    required int newSoil,
    required double newTemp,
    required int newHumidity,
  }) {
    soil = newSoil.clamp(10, 100).toInt();
    temperature = newTemp.clamp(10.0, 40.0).toDouble();
    humidity = newHumidity.clamp(20, 95).toInt();
    _checkThresholds();
    notifyListeners();
  }
}
