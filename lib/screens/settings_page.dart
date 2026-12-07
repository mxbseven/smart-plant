import 'package:material_ui/material_ui.dart';

import '../data/regions.dart';
import '../state/app_state.dart';
import '../state/esp_ble.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/chips.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _ipController;
  late final TextEditingController _camController;
  late bool _demo;
  bool _testing = false;
  String _testResult = '';

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController(text: widget.state.espIp);
    _camController = TextEditingController(text: widget.state.camUrl);
    _demo = widget.state.demoMode;
  }

  @override
  void dispose() {
    _ipController.dispose();
    _camController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final t = state.thresholds;
    final btConnected = state.btState == EspBleState.connected;
    final btBusy = state.btState == EspBleState.searching ||
        state.btState == EspBleState.connecting;
    final btStatus = _bluetoothStatus(state);

    return ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        ScreenHeader('Настройки'),
        SectionHeader('Связь'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Демо-режим',
                          style: AppText.body
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: Gap.xs),
                        Text(
                          'Показания имитируются, запросы к плате отключены',
                          style: AppText.secondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Switch(
                    value: _demo,
                    onChanged: (value) => setState(() => _demo = value),
                  ),
                ],
              ),
              const Divider(height: Gap.xxxl),
              TextField(
                controller: _ipController,
                decoration: _fieldDecoration('IP-адрес устройства'),
              ),
              const SizedBox(height: Gap.xs),
              Text(
                'IP компьютера с USB-мостом или Wi-Fi модуля',
                style: AppText.caption,
              ),
              const SizedBox(height: Gap.lg),
              TextField(
                controller: _camController,
                decoration: _fieldDecoration('URL видеопотока ESP32-CAM'),
              ),
              const SizedBox(height: Gap.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: secondaryButtonStyle(),
                  onPressed: _testing ? null : _runTest,
                  child: Text(
                    _testing ? 'Проверяем связь' : 'Проверить связь',
                  ),
                ),
              ),
              if (_testResult.isNotEmpty) ...[
                const SizedBox(height: Gap.sm),
                Text(_testResult, style: AppText.secondary),
              ],
              const SizedBox(height: Gap.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: primaryButtonStyle(),
                  onPressed: _save,
                  child: const Text('Сохранить'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Gap.md),
        AppCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bluetooth',
                      style: AppText.body
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: Gap.xs),
                    Row(
                      children: [
                        StatusDot(color: btStatus.$2),
                        const SizedBox(width: Gap.sm),
                        Expanded(
                          child: Text(btStatus.$1, style: AppText.secondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              OutlinedButton(
                style: secondaryButtonStyle(),
                onPressed: btBusy ? null : _toggleBluetooth,
                child: Text(btConnected ? 'Отключить' : 'Подключить'),
              ),
            ],
          ),
        ),
        const SizedBox(height: Gap.xl),
        SectionHeader('Оформление'),
        AppCard(
          child: Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              SelectableChip(
                label: 'Светлая',
                selected: state.themeStyle == AppThemeStyle.light,
                onSelected: (_) => state.setTheme(AppThemeStyle.light),
              ),
              SelectableChip(
                label: 'Полностью чёрная',
                selected: state.themeStyle == AppThemeStyle.black,
                onSelected: (_) => state.setTheme(AppThemeStyle.black),
              ),
            ],
          ),
        ),
        const SizedBox(height: Gap.xl),
        SectionHeader('Регион'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (final region in topLevelRegions())
                    SelectableChip(
                      label: region.name,
                      selected: countryIdOf(state.regionId) == region.id,
                      onSelected: (_) => state.setRegion(region.id),
                    ),
                ],
              ),
              if (childRegions(countryIdOf(state.regionId)).isNotEmpty) ...[
                const SizedBox(height: Gap.md),
                const Divider(),
                const SizedBox(height: Gap.md),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  children: [
                    for (final area
                        in childRegions(countryIdOf(state.regionId)))
                      SelectableChip(
                        label: area.name,
                        selected: state.regionId == area.id,
                        onSelected: (_) => state.setRegion(area.id),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Gap.xl),
        SectionHeader('Пороги'),
        AppCard(
          child: Column(
            children: [
              _ThresholdRow(
                label: 'Влажность почвы ниже',
                valueText: '${t.soilMin}%',
                value: t.soilMin.toDouble(),
                min: 5,
                max: 50,
                divisions: 45,
                onChanged: (v) =>
                    state.setThresholds(t.copyWith(soilMin: v.round())),
              ),
              _ThresholdRow(
                label: 'Влажность почвы выше',
                valueText: '${t.soilMax}%',
                value: t.soilMax.toDouble(),
                min: 60,
                max: 95,
                divisions: 35,
                onChanged: (v) =>
                    state.setThresholds(t.copyWith(soilMax: v.round())),
              ),
              _ThresholdRow(
                label: 'Температура ниже',
                valueText: '${t.tempMin.toStringAsFixed(0)} °C',
                value: t.tempMin,
                min: 0,
                max: 20,
                divisions: 20,
                onChanged: (v) =>
                    state.setThresholds(t.copyWith(tempMin: v)),
              ),
              _ThresholdRow(
                label: 'Температура выше',
                valueText: '${t.tempMax.toStringAsFixed(0)} °C',
                value: t.tempMax,
                min: 20,
                max: 45,
                divisions: 25,
                onChanged: (v) =>
                    state.setThresholds(t.copyWith(tempMax: v)),
              ),
              _ThresholdRow(
                label: 'Влажность воздуха ниже',
                valueText: '${t.humidityMin}%',
                value: t.humidityMin.toDouble(),
                min: 10,
                max: 50,
                divisions: 40,
                onChanged: (v) => state
                    .setThresholds(t.copyWith(humidityMin: v.round())),
              ),
              _ThresholdRow(
                label: 'Влажность воздуха выше',
                valueText: '${t.humidityMax}%',
                value: t.humidityMax.toDouble(),
                min: 50,
                max: 95,
                divisions: 45,
                onChanged: (v) => state
                    .setThresholds(t.copyWith(humidityMax: v.round())),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppText.secondary,
      floatingLabelStyle: AppText.caption.copyWith(color: Palette.accentInk),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Gap.md,
        vertical: Gap.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide(color: Palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide(color: Palette.accent),
      ),
    );
  }

  Future<void> _runTest() async {
    setState(() {
      _testing = true;
      _testResult = '';
    });
    final result = await widget.state.testConnection();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = result;
    });
  }

  Future<void> _save() async {
    await widget.state.updateConnection(
      ip: _ipController.text.trim(),
      streamUrl: _camController.text.trim(),
      demo: _demo,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Настройки сохранены')),
    );
  }

  Future<void> _toggleBluetooth() async {
    final state = widget.state;
    if (state.btState == EspBleState.connected) {
      await state.disconnectBluetooth();
      return;
    }
    await state.connectBluetooth();
    if (!mounted) return;
    // Подключение выключает демо-режим, переключатель повторяет состояние.
    setState(() => _demo = state.demoMode);
  }
}

/// Точка и текст статуса Bluetooth: цвет повторяет реальное состояние.
(String, Color) _bluetoothStatus(AppState state) => switch (state.btState) {
      EspBleState.idle => ('Не подключено', Palette.inkMuted),
      EspBleState.searching => (state.btMessage, Palette.amber),
      EspBleState.connecting => (state.btMessage, Palette.amber),
      EspBleState.connected => ('ESP32 отправляет показания', Palette.green),
      EspBleState.failed => (state.btMessage, Palette.red),
    };

class _ThresholdRow extends StatelessWidget {
  const _ThresholdRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(label, style: AppText.secondary),
            ),
            const SizedBox(width: Gap.sm),
            Text(
              valueText,
              style: AppText.caption.copyWith(
                color: Palette.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
