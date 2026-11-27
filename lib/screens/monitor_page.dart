import 'package:material_ui/material_ui.dart';

import '../models/violation.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/camera_view.dart';
import '../widgets/chips.dart';
import '../widgets/range_meter.dart';

class MonitorPage extends StatelessWidget {
  const MonitorPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final items = state.prognosis();
    final top = items.first;
    final hasRisk = top.conditionActive || top.score >= 50;
    final t = state.thresholds;

    return ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text('Smart Plant Node #01', style: AppText.screenTitle),
            ),
          ],
        ),
        const SizedBox(height: Gap.xs),
        _ConnectionLabel(state: state),
        const SizedBox(height: Gap.lg),
        _CameraBlock(state: state),
        const SizedBox(height: Gap.md),
        _AngleCard(state: state),
        const SizedBox(height: Gap.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SensorCard(
                title: 'Почва',
                value: '${state.soil}%',
                color: Palette.soil,
                valueNumber: state.soil.toDouble(),
                meterMin: 0,
                meterMax: 100,
                targetMin: t.soilMin.toDouble(),
                targetMax: t.soilMax.toDouble(),
                norm: 'норма ${t.soilMin}-${t.soilMax}%',
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: _SensorCard(
                title: 'Температура',
                value: '${state.temperature.toStringAsFixed(1)} °C',
                color: Palette.temperature,
                valueNumber: state.temperature,
                meterMin: 0,
                meterMax: 45,
                targetMin: t.tempMin,
                targetMax: t.tempMax,
                norm:
                    'норма ${t.tempMin.toStringAsFixed(0)}-${t.tempMax.toStringAsFixed(0)} °C',
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: _SensorCard(
                title: 'Воздух',
                value: '${state.humidity}%',
                color: Palette.air,
                valueNumber: state.humidity.toDouble(),
                meterMin: 0,
                meterMax: 100,
                targetMin: t.humidityMin.toDouble(),
                targetMax: t.humidityMax.toDouble(),
                norm: 'норма ${t.humidityMin}-${t.humidityMax}%',
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.md),
        _StatusCard(
          hasRisk: hasRisk,
          riskName: top.disease.name,
          riskColor: riskColor(top.disease.risk),
          reason: hasRisk ? top.reasons.first : 'Нет совпадений с условиями болезней',
          violations: state.activeViolations,
        ),
        if (state.demoMode) ...[
          const SizedBox(height: Gap.md),
          _DemoControls(state: state),
        ],
      ],
    );
  }
}

class _ConnectionLabel extends StatelessWidget {
  const _ConnectionLabel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (state.demoMode) {
      return Text(
        'Демо-режим',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Palette.onBgMuted,
          height: 1.4,
        ),
      );
    }

    final online = state.connected;
    return Row(
      children: [
        StatusDot(color: online ? Palette.green : Palette.red),
        const SizedBox(width: Gap.sm),
        Text(
          online ? 'Wi-Fi подключено' : 'Нет связи с ESP32',
          style: AppText.secondary.copyWith(color: Palette.onBgMuted),
        ),
      ],
    );
  }
}

class _CameraBlock extends StatelessWidget {
  const _CameraBlock({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final String label;
    if (state.demoMode) {
      label = 'Демо-видео';
    } else {
      label = state.connected ? 'ESP32-CAM' : 'Нет потока';
    }

    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          Positioned.fill(
            child: CameraViewport(
              demoMode: state.demoMode,
              streamUrl: state.camUrl,
              angle: state.cameraAngle,
            ),
          ),
          Positioned(
            top: Gap.md,
            left: Gap.md,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Gap.sm,
                vertical: Gap.xs,
              ),
              decoration: BoxDecoration(
                color: const Color(0x99000000),
                borderRadius: BorderRadius.circular(Corners.chip),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AngleCard extends StatelessWidget {
  const _AngleCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final angle = state.cameraAngle;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Обзор камеры 360°', style: AppText.sectionTitle),
              Text(
                '$angle°',
                style: AppText.sectionTitle.copyWith(color: Palette.accentInk),
              ),
            ],
          ),
          Slider(
            value: angle.toDouble(),
            min: 0,
            max: 360,
            divisions: 72,
            onChanged: (value) => state.setAngle(value.round()),
          ),
          Row(
            children: [
              Expanded(
                child: _AngleButton(
                  label: '-30°',
                  onTap: () => state.setAngle(angle - 30),
                ),
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: _AngleButton(
                  label: '0°',
                  onTap: () => state.setAngle(0),
                ),
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: _AngleButton(
                  label: '180°',
                  onTap: () => state.setAngle(180),
                ),
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: _AngleButton(
                  label: '+30°',
                  onTap: () => state.setAngle(angle + 30),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AngleButton extends StatelessWidget {
  const _AngleButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: secondaryButtonStyle().copyWith(
        padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
          EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.sm),
        ),
      ),
      child: Text(label),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({
    required this.title,
    required this.value,
    required this.color,
    required this.valueNumber,
    required this.meterMin,
    required this.meterMax,
    required this.targetMin,
    required this.targetMax,
    required this.norm,
  });

  final String title;
  final String value;
  final Color color;
  final double valueNumber;
  final double meterMin;
  final double meterMax;
  final double targetMin;
  final double targetMax;
  final String norm;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.caption),
          const SizedBox(height: Gap.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: AppText.figureSm),
          ),
          const SizedBox(height: Gap.sm),
          RangeMeter(
            value: valueNumber,
            min: meterMin,
            max: meterMax,
            targetMin: targetMin,
            targetMax: targetMax,
            color: color,
          ),
          const SizedBox(height: Gap.xs),
          Text(norm, style: AppText.caption),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.hasRisk,
    required this.riskName,
    required this.riskColor,
    required this.reason,
    required this.violations,
  });

  final bool hasRisk;
  final String riskName;
  final Color riskColor;
  final String reason;
  final List<Violation> violations;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Состояние растения', style: AppText.caption),
          const SizedBox(height: Gap.xs),
          Text(
            hasRisk ? 'Риск: $riskName' : 'Показания в норме',
            style: AppText.figureSm.copyWith(
              color: hasRisk ? riskColor : Palette.green,
            ),
          ),
          const SizedBox(height: Gap.sm),
          Text(reason, style: AppText.secondary),
          if (violations.isNotEmpty) ...[
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final violation in violations)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.sm,
                      vertical: Gap.xs,
                    ),
                    decoration: BoxDecoration(
                      color: severitySoft(violation.severity),
                      borderRadius: BorderRadius.circular(Corners.chip),
                    ),
                    child: Text(
                      violation.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: severityColor(violation.severity),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DemoControls extends StatelessWidget {
  const _DemoControls({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Демо-показания', style: AppText.sectionTitle),
          const SizedBox(height: Gap.md),
          _DemoRow(
            label: 'Почва',
            valueText: '${state.soil}%',
            value: state.soil.clamp(10, 100).toDouble(),
            min: 10,
            max: 100,
            divisions: 90,
            onChanged: (v) => state.setDemoValues(
              newSoil: v.round(),
              newTemp: state.temperature,
              newHumidity: state.humidity,
            ),
          ),
          _DemoRow(
            label: 'Температура',
            valueText: '${state.temperature.toStringAsFixed(1)} °C',
            value: state.temperature.clamp(10.0, 40.0).toDouble(),
            min: 10,
            max: 40,
            divisions: 60,
            onChanged: (v) => state.setDemoValues(
              newSoil: state.soil,
              newTemp: v,
              newHumidity: state.humidity,
            ),
          ),
          _DemoRow(
            label: 'Воздух',
            valueText: '${state.humidity}%',
            value: state.humidity.clamp(20, 95).toDouble(),
            min: 20,
            max: 95,
            divisions: 75,
            onChanged: (v) => state.setDemoValues(
              newSoil: state.soil,
              newTemp: state.temperature,
              newHumidity: v.round(),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoRow extends StatelessWidget {
  const _DemoRow({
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
            Text(label, style: AppText.secondary),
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
