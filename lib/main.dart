import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SmartPlantApp());
}

class SmartPlantApp extends StatelessWidget {
  const SmartPlantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Plant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00A878),
          primary: const Color(0xFF00A878),
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1A202C),
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const MainShell(),
    );
  }
}

class PlantDisease {
  final String id;
  final String name;
  final String region;
  final String riskLevel;
  final String triggerSummary;
  final String symptoms;
  final String treatment;
  final List<String> oftenFollows;
  final bool Function(int soil, double temp, int humidity) isConditionActive;

  const PlantDisease({
    required this.id,
    required this.name,
    required this.region,
    required this.riskLevel,
    required this.triggerSummary,
    required this.symptoms,
    required this.treatment,
    required this.oftenFollows,
    required this.isConditionActive,
  });
}

final List<PlantDisease> kDiseasesDatabase = [
  PlantDisease(
    id: 'spider_mite',
    name: 'Паутинный клещ',
    region: 'Западно-Казахстанская обл. (сухой климат)',
    riskLevel: 'Высокий',
    triggerSummary: 'Температура > 26°C и влажность воздуха < 45%',
    symptoms: 'Мелкие светлые точки на листьях, тонкая паутина с нижней стороны листа.',
    treatment: 'Опрыскивание акарицидом (Фитоверм), повышение влажности воздуха до 60%.',
    oftenFollows: ['powdery_mildew', 'chlorosis'],
    isConditionActive: (soil, temp, humidity) => temp > 26.0 && humidity < 45,
  ),
  PlantDisease(
    id: 'powdery_mildew',
    name: 'Мучнистая роса',
    region: 'Западно-Казахстанская обл.',
    riskLevel: 'Средний',
    triggerSummary: 'Перепады температур и влажность воздуха > 70%',
    symptoms: 'Белый мучнистый налёт на верхней стороне листьев и побегах.',
    treatment: 'Удаление поражённых листьев, обработка фунгицидом (Топаз или Скор).',
    oftenFollows: ['root_rot'],
    isConditionActive: (soil, temp, humidity) => humidity > 70 && temp >= 18.0 && temp <= 25.0,
  ),
  PlantDisease(
    id: 'root_rot',
    name: 'Корневая гниль',
    region: 'Все регионы',
    riskLevel: 'Критический',
    triggerSummary: 'Влажность почвы > 82% и температура < 20°C',
    symptoms: 'Пожелтение нижних листьев, увядание при влажной почве, потемнение основания стебля.',
    treatment: 'Прекратить полив, просушить грунт, пролить раствором Фитоспорина или Превикура.',
    oftenFollows: ['late_blight'],
    isConditionActive: (soil, temp, humidity) => soil > 82 && temp < 20.0,
  ),
  PlantDisease(
    id: 'late_blight',
    name: 'Фитофтороз',
    region: 'Центральный и Северный Казахстан',
    riskLevel: 'Высокий',
    triggerSummary: 'Влажность воздуха > 80% и температура < 19°C',
    symptoms: 'Бурые расплывчатые пятна на краях листьев с беловатым налётом снизу.',
    treatment: 'Снизить влажность, обеспечить проветривание, обработать медьсодержащим препаратом.',
    oftenFollows: ['powdery_mildew', 'root_rot'],
    isConditionActive: (soil, temp, humidity) => humidity > 80 && temp < 19.0,
  ),
  PlantDisease(
    id: 'chlorosis',
    name: 'Хлороз (дефицит железа/азота)',
    region: 'Западно-Казахстанская обл. (щелочные почвы)',
    riskLevel: 'Низкий',
    triggerSummary: 'Влажность почвы < 35% или жёсткая вода',
    symptoms: 'Пожелтение листовой пластины при сохранении зелёных прожилок.',
    treatment: 'Внекорневая подкормка хелатом железа, нормализация режима полива (55–70%).',
    oftenFollows: ['root_rot', 'spider_mite'],
    isConditionActive: (soil, temp, humidity) => soil < 35,
  ),
];

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  String _espDevKitIp = '192.168.4.1';
  String _espCamStreamUrl = 'http://192.168.4.1:81/stream';
  bool _demoMode = true;

  bool _isConnected = false;
  int _cameraAngle = 0;
  int _soilMoisture = 68;
  double _temperature = 24.0;
  int _airHumidity = 57;

  final List<String> _pastDiseaseIds = ['powdery_mildew'];

  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _startTelemetryPolling();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _espDevKitIp = prefs.getString('esp_ip') ?? '192.168.4.1';
      _espCamStreamUrl = prefs.getString('cam_url') ?? 'http://192.168.4.1:81/stream';
      _demoMode = prefs.getBool('demo_mode') ?? true;
    });
  }

  Future<void> _saveSettings(String ip, String camUrl, bool demo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('esp_ip', ip);
    await prefs.setString('cam_url', camUrl);
    await prefs.setBool('demo_mode', demo);
    setState(() {
      _espDevKitIp = ip;
      _espCamStreamUrl = camUrl;
      _demoMode = demo;
    });
    _fetchSensors();
  }

  void _startTelemetryPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchSensors();
    });
  }

  Future<void> _fetchSensors() async {
    if (_demoMode) {
      if (mounted) {
        setState(() => _isConnected = true);
      }
      return;
    }

    try {
      final uri = Uri.parse('http://$_espDevKitIp/api/sensors');
      final response = await http.get(uri).timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _soilMoisture = (data['soil'] as num?)?.toInt() ?? _soilMoisture;
            _temperature = (data['temp'] as num?)?.toDouble() ?? _temperature;
            _airHumidity = (data['humidity'] as num?)?.toInt() ?? _airHumidity;
            _isConnected = true;
          });
        }
      } else {
        if (mounted) setState(() => _isConnected = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isConnected = false);
    }
  }

  Future<void> _setCameraAngle(int newAngle) async {
    final clamped = newAngle.clamp(0, 360);
    setState(() => _cameraAngle = clamped);

    if (_demoMode) return;
    try {
      final uri = Uri.parse('http://$_espDevKitIp/api/servo?angle=$clamped');
      await http.get(uri).timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  void _togglePastDisease(String id) {
    setState(() {
      if (_pastDiseaseIds.contains(id)) {
        _pastDiseaseIds.remove(id);
      } else {
        _pastDiseaseIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DeviceMonitorPage(
        isConnected: _isConnected,
        demoMode: _demoMode,
        streamUrl: _espCamStreamUrl,
        cameraAngle: _cameraAngle,
        soilMoisture: _soilMoisture,
        temperature: _temperature,
        airHumidity: _airHumidity,
        onAngleChanged: _setCameraAngle,
        onDemoTelemetryChanged: (soil, temp, hum) {
          setState(() {
            _soilMoisture = soil;
            _temperature = temp;
            _airHumidity = hum;
          });
        },
      ),
      DiseaseDatabasePage(
        pastDiseaseIds: _pastDiseaseIds,
        onToggleHistory: _togglePastDisease,
      ),
      PrognosisPage(
        soilMoisture: _soilMoisture,
        temperature: _temperature,
        airHumidity: _airHumidity,
        pastDiseaseIds: _pastDiseaseIds,
      ),
      ConnectionSettingsPage(
        currentIp: _espDevKitIp,
        currentCamUrl: _espCamStreamUrl,
        demoMode: _demoMode,
        isConnected: _isConnected,
        onSave: _saveSettings,
      ),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF00A878).withOpacity(0.15),
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.videocam_outlined),
            selectedIcon: Icon(Icons.videocam, color: Color(0xFF00A878)),
            label: 'Устройство',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: Color(0xFF00A878)),
            label: 'База болезней',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics, color: Color(0xFF00A878)),
            label: 'Прогноз',
          ),
          NavigationDestination(
            icon: Icon(Icons.wifi_tethering),
            selectedIcon: Icon(Icons.wifi_tethering, color: Color(0xFF00A878)),
            label: 'Подключение',
          ),
        ],
      ),
    );
  }
}

class DeviceMonitorPage extends StatelessWidget {
  final bool isConnected;
  final bool demoMode;
  final String streamUrl;
  final int cameraAngle;
  final int soilMoisture;
  final double temperature;
  final int airHumidity;
  final ValueChanged<int> onAngleChanged;
  final void Function(int soil, double temp, int hum) onDemoTelemetryChanged;

  const DeviceMonitorPage({
    super.key,
    required this.isConnected,
    required this.demoMode,
    required this.streamUrl,
    required this.cameraAngle,
    required this.soilMoisture,
    required this.temperature,
    required this.airHumidity,
    required this.onAngleChanged,
    required this.onDemoTelemetryChanged,
  });

  String get _plantStatus {
    for (final d in kDiseasesDatabase) {
      if (d.isConditionActive(soilMoisture, temperature, airHumidity)) {
        return 'Риск: ${d.name}';
      }
    }
    return 'Здоровое растение';
  }

  bool get _hasRisk => _plantStatus != 'Здоровое растение';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Smart Plant Node #01',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isConnected ? const Color(0xFF00A878) : Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      demoMode
                          ? 'Демо-режим (симуляция)'
                          : (isConnected ? 'Wi-Fi подключено' : 'Нет связи с ESP32'),
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _hasRisk
                    ? Colors.orange.withOpacity(0.15)
                    : const Color(0xFF00A878).withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _plantStatus,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _hasRisk ? Colors.deepOrange : const Color(0xFF00875A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: const Color(0xFF11161D),
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: demoMode
                    ? _DemoCameraViewport(angle: cameraAngle)
                    : Esp32MjpegView(streamUrl: streamUrl),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 12),
                      const SizedBox(width: 6),
                      Text(
                        'LIVE • Угол $cameraAngle°',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Обзор камеры 360°',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '$cameraAngle° / 360°',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF00A878),
                    ),
                  ),
                ],
              ),
              Slider(
                value: cameraAngle.toDouble(),
                min: 0,
                max: 360,
                divisions: 72,
                activeColor: const Color(0xFF00A878),
                onChanged: (val) => onAngleChanged(val.round()),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _AngleButton(label: '-30°', onTap: () => onAngleChanged(cameraAngle - 30)),
                  _AngleButton(label: '0°', onTap: () => onAngleChanged(0)),
                  _AngleButton(label: '180°', onTap: () => onAngleChanged(180)),
                  _AngleButton(label: '+30°', onTap: () => onAngleChanged(cameraAngle + 30)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SensorGaugeCard(
                title: 'Почва',
                valueText: '$soilMoisture%',
                progress: (soilMoisture / 100).clamp(0.0, 1.0),
                color: const Color(0xFF0EA5E9),
                icon: Icons.water_drop_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SensorGaugeCard(
                title: 'Температура',
                valueText: '${temperature.toStringAsFixed(1)}°C',
                progress: ((temperature - 5) / 40).clamp(0.0, 1.0),
                color: const Color(0xFFF59E0B),
                icon: Icons.thermostat_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SensorGaugeCard(
                title: 'Воздух',
                valueText: '$airHumidity%',
                progress: (airHumidity / 100).clamp(0.0, 1.0),
                color: const Color(0xFF00A878),
                icon: Icons.air,
              ),
            ),
          ],
        ),
        if (demoMode) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Тест показаний датчиков (Демо)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54),
                ),
                Slider(
                  value: soilMoisture.toDouble(),
                  min: 10,
                  max: 100,
                  label: 'Почва: $soilMoisture%',
                  onChanged: (v) => onDemoTelemetryChanged(v.round(), temperature, airHumidity),
                ),
                Slider(
                  value: temperature,
                  min: 10,
                  max: 40,
                  label: 'Темп: ${temperature.toStringAsFixed(1)}°C',
                  onChanged: (v) => onDemoTelemetryChanged(soilMoisture, v, airHumidity),
                ),
                Slider(
                  value: airHumidity.toDouble(),
                  min: 20,
                  max: 95,
                  label: 'Воздух: $airHumidity%',
                  onChanged: (v) => onDemoTelemetryChanged(soilMoisture, temperature, v.round()),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _AngleButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _AngleButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _SensorGaugeCard extends StatelessWidget {
  final String title;
  final String valueText;
  final double progress;
  final Color color;
  final IconData icon;

  const _SensorGaugeCard({
    required this.title,
    required this.valueText,
    required this.progress,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 58,
                height: 58,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 5,
                  backgroundColor: color.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Icon(icon, color: color, size: 22),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            valueText,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class Esp32MjpegView extends StatefulWidget {
  final String streamUrl;
  const Esp32MjpegView({super.key, required this.streamUrl});

  @override
  State<Esp32MjpegView> createState() => _Esp32MjpegViewState();
}

class _Esp32MjpegViewState extends State<Esp32MjpegView> {
  Uint8List? _frameBytes;
  String? _error;
  HttpClient? _client;
  StreamSubscription<List<int>>? _subscription;

  @override
  void initState() {
    super.initState();
    _connectStream();
  }

  @override
  void didUpdateWidget(covariant Esp32MjpegView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streamUrl != widget.streamUrl) {
      _disconnect();
      _connectStream();
    }
  }

  @override
  void dispose() {
    _disconnect();
    super.dispose();
  }

  void _disconnect() {
    _subscription?.cancel();
    _client?.close(force: true);
  }

  Future<void> _connectStream() async {
    setState(() => _error = null);
    try {
      _client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final request = await _client!.getUrl(Uri.parse(widget.streamUrl));
      final response = await request.close();

      final List<int> buffer = [];
      _subscription = response.listen(
        (chunk) {
          buffer.addAll(chunk);
          if (buffer.length > 600000) {
            buffer.clear();
            return;
          }

          int soi = -1;
          for (int i = 0; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD8) {
              soi = i;
              break;
            }
          }
          if (soi == -1) return;

          int eoi = -1;
          for (int i = soi + 2; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD9) {
              eoi = i;
              break;
            }
          }

          if (eoi != -1) {
            final jpeg = Uint8List.fromList(buffer.sublist(soi, eoi + 2));
            buffer.removeRange(0, eoi + 2);
            if (mounted) {
              setState(() => _frameBytes = jpeg);
            }
          }
        },
        onError: (_) {
          if (mounted) setState(() => _error = 'Поток ESP32-CAM прерван');
        },
        onDone: () {
          if (mounted) setState(() => _error = 'Камера завершила передачу');
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Не удалось подключиться к ${widget.streamUrl}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off, color: Colors.white54, size: 36),
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            TextButton(
              onPressed: _connectStream,
              child: const Text('Переподключить'),
            ),
          ],
        ),
      );
    }

    if (_frameBytes == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00A878)),
      );
    }

    return Image.memory(
      _frameBytes!,
      gaplessPlayback: true,
      fit: BoxFit.cover,
    );
  }
}

class _DemoCameraViewport extends StatelessWidget {
  final int angle;
  const _DemoCameraViewport({required this.angle});

  @override
  Widget build(BuildContext context) {
    final sector = (angle ~/ 90) + 1;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF142420), Color(0xFF0E141B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.eco, color: Color(0xFF00A878), size: 54),
            const SizedBox(height: 8),
            Text(
              'Сектор обзора №$sector (Азимут $angle°)',
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            const Text(
              'Переключите на реальную ESP32-CAM во вкладке «Подключение»',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class DiseaseDatabasePage extends StatelessWidget {
  final List<String> pastDiseaseIds;
  final ValueChanged<String> onToggleHistory;

  const DiseaseDatabasePage({
    super.key,
    required this.pastDiseaseIds,
    required this.onToggleHistory,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kDiseasesDatabase.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'База болезней региона',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Отметьте перенесённые болезни растения для точного прогноза',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        final disease = kDiseasesDatabase[index - 1];
        final isInHistory = pastDiseaseIds.contains(disease.id);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      disease.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00A878).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      disease.riskLevel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00875A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                disease.region,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),
              Text(
                'Условия: ${disease.triggerSummary}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              Text(
                'Лечение: ${disease.treatment}',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => onToggleHistory(disease.id),
                  icon: Icon(
                    isInHistory ? Icons.check_circle : Icons.add_circle_outline,
                    size: 18,
                    color: isInHistory ? const Color(0xFF00A878) : Colors.grey.shade700,
                  ),
                  label: Text(
                    isInHistory ? 'В истории растения' : 'Отметить в истории растения',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PrognosisPage extends StatelessWidget {
  final int soilMoisture;
  final double temperature;
  final int airHumidity;
  final List<String> pastDiseaseIds;

  const PrognosisPage({
    super.key,
    required this.soilMoisture,
    required this.temperature,
    required this.airHumidity,
    required this.pastDiseaseIds,
  });

  @override
  Widget build(BuildContext context) {
    final scored = kDiseasesDatabase.map((d) {
      int score = 15;
      final List<String> reasons = [];

      if (d.isConditionActive(soilMoisture, temperature, airHumidity)) {
        score += 45;
        reasons.add('Текущие показания датчиков соответствуют зоне риска (${d.triggerSummary})');
      }

      for (final pastId in pastDiseaseIds) {
        if (d.oftenFollows.contains(pastId)) {
          final pastName = kDiseasesDatabase.firstWhere((e) => e.id == pastId).name;
          score += 30;
          reasons.add('Часто развивается после перенесённого заболевания «$pastName»');
        }
      }

      return (disease: d, score: score.clamp(5, 96), reasons: reasons);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Прогноз рисков',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Расчёт на основе анамнеза растения и текущих данных ESP32',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 16),
        ...scored.map((item) {
          final isHigh = item.score >= 50;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.disease.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${item.score}%',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isHigh ? Colors.deepOrange : const Color(0xFF00A878),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: item.score / 100,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isHigh ? Colors.deepOrange : const Color(0xFF00A878),
                  ),
                ),
                const SizedBox(height: 10),
                if (item.reasons.isEmpty)
                  Text(
                    'Условия в норме, прямых триггеров не зафиксировано.',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  )
                else
                  ...item.reasons.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $r', style: const TextStyle(fontSize: 13)),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class ConnectionSettingsPage extends StatefulWidget {
  final String currentIp;
  final String currentCamUrl;
  final bool demoMode;
  final bool isConnected;
  final Future<void> Function(String ip, String camUrl, bool demo) onSave;

  const ConnectionSettingsPage({
    super.key,
    required this.currentIp,
    required this.currentCamUrl,
    required this.demoMode,
    required this.isConnected,
    required this.onSave,
  });

  @override
  State<ConnectionSettingsPage> createState() => _ConnectionSettingsPageState();
}

class _ConnectionSettingsPageState extends State<ConnectionSettingsPage> {
  late TextEditingController _ipController;
  late TextEditingController _camController;
  late bool _demo;

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController(text: widget.currentIp);
    _camController = TextEditingController(text: widget.currentCamUrl);
    _demo = widget.demoMode;
  }

  @override
  void dispose() {
    _ipController.dispose();
    _camController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Подключение ESP32',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Демо-режим (без платы)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Отключите для работы с реальными ESP32 по Wi-Fi'),
                value: _demo,
                activeColor: const Color(0xFF00A878),
                onChanged: (v) => setState(() => _demo = v),
              ),
              const Divider(height: 24),
              TextField(
                controller: _ipController,
                decoration: const InputDecoration(
                  labelText: 'IP-адрес ESP32 DevKit (датчики и привод)',
                  hintText: '192.168.4.1',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _camController,
                decoration: const InputDecoration(
                  labelText: 'URL видеопотока ESP32-CAM',
                  hintText: 'http://192.168.4.1:81/stream',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00A878),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    await widget.onSave(
                      _ipController.text.trim(),
                      _camController.text.trim(),
                      _demo,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Настройки подключения сохранены')),
                      );
                    }
                  },
                  child: const Text('Сохранить и подключиться', style: TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
