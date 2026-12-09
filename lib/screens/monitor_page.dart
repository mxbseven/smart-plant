import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/violation.dart';
import '../services/plant_classifier.dart';
import '../services/plant_recognition.dart';
import '../state/app_state.dart';
import '../state/esp_ble.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/camera_view.dart';
import '../widgets/chips.dart';
import '../widgets/range_meter.dart';
import '../widgets/recognition_card.dart';

class MonitorPage extends StatelessWidget {
  const MonitorPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final items = state.prognosis();
    final top = items.first;
    final hasRisk = top.conditionActive || top.score >= 50;
    final t = state.thresholds;
    final soilTrend = state.soilAvailable
        ? _trendText(state.trend((s) => s.soil.toDouble()), 0, '%')
        : null;
    final tempTrend = _trendText(state.trend((s) => s.temperature), 1, ' °C');
    final airTrend =
        _trendText(state.trend((s) => s.humidity.toDouble()), 0, '%');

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
                value: state.soilAvailable ? '${state.soil}%' : '—',
                color: Palette.soil,
                valueNumber: state.soil.toDouble(),
                meterMin: 0,
                meterMax: 100,
                targetMin: t.soilMin.toDouble(),
                targetMax: t.soilMax.toDouble(),
                norm: state.soilAvailable
                    ? 'норма ${t.soilMin}-${t.soilMax}%'
                    : 'нет датчика почвы',
                showMeter: state.soilAvailable,
                trend: soilTrend,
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
                trend: tempTrend,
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
                trend: airTrend,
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
      ],
    );
  }
}

class _ConnectionLabel extends StatelessWidget {
  const _ConnectionLabel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (state.btState == EspBleState.connected) {
      return _bluetoothLabel(state);
    }

    if (!state.connected) {
      if (state.btState == EspBleState.searching ||
          state.btState == EspBleState.connecting) {
        return Row(
          children: [
            StatusDot(color: Palette.amber),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                state.btMessage,
                style: AppText.secondary.copyWith(color: Palette.onBgMuted),
              ),
            ),
          ],
        );
      }
      if (state.btState == EspBleState.failed && state.btMessage.isNotEmpty) {
        return Row(
          children: [
            StatusDot(color: Palette.red),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                'Bluetooth: ${state.btMessage}',
                style: AppText.secondary.copyWith(color: Palette.onBgMuted),
              ),
            ),
          ],
        );
      }
      return Row(
        children: [
          StatusDot(color: Palette.red),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Text(
              'Нет связи с ${state.espIp}',
              style: AppText.secondary.copyWith(color: Palette.onBgMuted),
            ),
          ),
        ],
      );
    }

    final updated = state.lastUpdate == null
        ? ''
        : ', обновлено ${_ago(DateTime.now().difference(state.lastUpdate!))}';
    return Row(
      children: [
        StatusDot(color: Palette.green),
        const SizedBox(width: Gap.sm),
        Expanded(
          child: Text(
            'Подключено: ${_sourceLabel(state.deviceSource)}$updated',
            style: AppText.secondary.copyWith(color: Palette.onBgMuted),
          ),
        ),
      ],
    );
  }
}

/// Название источника показаний из ответа устройства.
String _sourceLabel(String source) => switch (source) {
      'usb' => 'USB-мост',
      'wifi' => 'Wi-Fi модуль',
      'bluetooth' => 'Bluetooth',
      _ => 'Устройство',
    };

/// Подпись Bluetooth: зелёная точка, пока пакеты свежие,
/// жёлтая, когда плата молчит дольше нормы.
Widget _bluetoothLabel(AppState state) {
  final updated = state.lastUpdate == null
      ? ''
      : ', обновлено ${_ago(DateTime.now().difference(state.lastUpdate!))}';
  final stale = state.lastUpdate == null ||
      DateTime.now().difference(state.lastUpdate!) >
          AppState.readingStaleAfter;
  return Row(
    children: [
      StatusDot(color: stale ? Palette.amber : Palette.green),
      const SizedBox(width: Gap.sm),
      Expanded(
        child: Text(
          'Подключено: Bluetooth$updated',
          style: AppText.secondary.copyWith(color: Palette.onBgMuted),
        ),
      ),
    ],
  );
}

/// Сколько времени прошло с последнего ответа устройства.
String _ago(Duration diff) {
  final seconds = diff.inSeconds;
  if (seconds < 60) {
    return '${_plural(seconds, 'секунду', 'секунды', 'секунд')} назад';
  }
  final minutes = diff.inMinutes;
  if (minutes < 60) {
    return '${_plural(minutes, 'минуту', 'минуты', 'минут')} назад';
  }
  return '${_plural(diff.inHours, 'час', 'часа', 'часов')} назад';
}

String _plural(int n, String one, String few, String many) {
  final mod10 = n % 10;
  final mod100 = n % 100;
  if (mod10 == 1 && mod100 != 11) return '$n $one';
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
    return '$n $few';
  }
  return '$n $many';
}

/// Подпись изменения показателя: «за 10 мин: +2.3 °C».
///
/// Единица идёт вместе с пробелом или без него, как в подписях
/// значений: «+20%», «+2.3 °C».
String? _trendText((double, int)? trend, int decimals, String unit) {
  if (trend == null) return null;
  final (delta, seconds) = trend;
  final window = seconds < 60 ? '$seconds с' : '${seconds ~/ 60} мин';
  final rounded = double.parse(delta.toStringAsFixed(decimals));
  final sign = rounded > 0 ? '+' : rounded < 0 ? '-' : '';
  final value = rounded.abs().toStringAsFixed(decimals);
  return 'за $window: $sign$value$unit';
}

class _CameraBlock extends StatefulWidget {
  const _CameraBlock({required this.state});

  final AppState state;

  @override
  State<_CameraBlock> createState() => _CameraBlockState();
}

class _CameraBlockState extends State<_CameraBlock> {
  /// Период распознавания: модель грузится один раз, кадр берётся
  /// свежий, поэтому опрос не мешает просмотру потока.
  ///
  /// Кадры из видео шумят, поэтому ответ берётся не по одному кадру,
  /// а голосованием по окну [_windowSize] последних распознаваний.
  static const Duration _classifyEvery = Duration(seconds: 3);

  /// Сколько последних кадров участвуют в голосовании.
  static const int _windowSize = 5;

  Timer? _timer;
  Uint8List? _latestFrame;
  final _window = <PlantPrediction>[];
  Consensus? _consensus;
  var _working = false;

  @override
  void initState() {
    super.initState();
    if (PlantClassifier.isSupported) {
      _timer = Timer.periodic(_classifyEvery, (_) => _classify());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Кадр из потока запоминается без перерисовки: он меняется
  /// каждый кадр, а распознавание идёт своим темпом.
  void _onFrame(Uint8List frame) {
    _latestFrame = frame;
  }

  Future<void> _classify() async {
    final frame = _latestFrame;
    if (frame == null || _working) return;
    _working = true;
    try {
      final predictions = await PlantClassifier.classify(frame, topK: 1);
      if (!mounted || predictions.isEmpty) return;
      setState(() {
        _window.add(predictions.first);
        if (_window.length > _windowSize) _window.removeAt(0);
        _consensus = consensusOf(_window);
      });
    } catch (_) {
      // Модель не загрузилась или кадр не разобран: подпись просто
      // не показывается, поток продолжает идти.
      if (mounted) setState(() => _consensus = null);
    } finally {
      _working = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          Positioned.fill(
            child: CameraViewport(
              streamUrl: widget.state.camUrl,
              onFrame: _onFrame,
            ),
          ),
          Positioned(
            top: Gap.md,
            left: Gap.md,
            child: _VideoChip(label: 'Камера'),
          ),
          if (_consensus != null)
            Positioned(
              left: Gap.md,
              right: Gap.md,
              bottom: Gap.md,
              child: _RecognitionChip(consensus: _consensus!),
            ),
        ],
      ),
    );
  }
}

/// Полупрозрачная плашка поверх видео: белый текст на чёрном,
/// как у плеера, поверх светлой и тёмной темы.
class _VideoChip extends StatelessWidget {
  const _VideoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.xs),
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
    );
  }
}

/// Распознанная культура или болезнь поверх видео: ответ голосования
/// по окну кадров, точка повторяет уверенность модели, а кадры в окне
/// показывают, насколько стабильно видео даёт тот же ответ.
class _RecognitionChip extends StatelessWidget {
  const _RecognitionChip({required this.consensus});

  final Consensus consensus;

  @override
  Widget build(BuildContext context) {
    final prediction = consensus.prediction;
    final doubts = !consensus.isMajority || !prediction.isReliable;
    final text = doubts
        ? 'Модель не уверена: ${prediction.plant} · ${prediction.disease}'
        : '${prediction.plant} · ${prediction.disease}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.xs),
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(Corners.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(color: confidenceColor(prediction.confidence)),
          const SizedBox(width: Gap.sm),
          Flexible(
            child: Text(
              '$text · ${prediction.percent}% · ${consensus.votes}/${consensus.total} кадров',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.4,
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
    this.showMeter = true,
    this.trend,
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
  final bool showMeter;
  final String? trend;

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
          if (showMeter) ...[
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
          ] else
            const SizedBox(height: Gap.sm),
          Text(norm, style: AppText.caption),
          if (trend != null) ...[
            const SizedBox(height: Gap.xs),
            Text(
              trend!,
              style: AppText.caption.copyWith(color: Palette.ink),
            ),
          ],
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

