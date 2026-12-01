import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/diseases.dart';
import '../data/plant_classes.dart';
import '../services/plant_classifier.dart';
import '../services/plant_recognition.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'chips.dart';

/// Карточка распознавания болезни по фото офлайн-моделью.
class RecognitionCard extends StatefulWidget {
  const RecognitionCard({super.key, required this.state});

  final AppState state;

  @override
  State<RecognitionCard> createState() => _RecognitionCardState();
}

enum _Phase { idle, working, ready, failed }

class _RecognitionCardState extends State<RecognitionCard> {
  final ImagePicker _picker = ImagePicker();

  _Phase _phase = _Phase.idle;
  Uint8List? _photo;
  List<PlantPrediction> _predictions = const <PlantPrediction>[];
  String _error = '';

  Future<void> _recognize(ImageSource source) async {
    if (!PlantClassifier.isSupported) return;
    setState(() {
      _phase = _Phase.working;
      _error = '';
    });

    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 95,
      );
      if (file == null) {
        if (mounted) {
          setState(() {
            _phase = _photo == null ? _Phase.idle : _Phase.ready;
          });
        }
        return;
      }

      final bytes = await file.readAsBytes();
      final predictions = await PlantClassifier.classify(bytes);
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _predictions = predictions;
        _phase = _Phase.ready;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _error = _messageFor(error, source);
      });
    }
  }

  String _messageFor(Object error, ImageSource source) {
    if (error is FormatException) return 'Фото не удалось прочитать';
    if (error is UnsupportedError) {
      return 'Распознавание недоступно на этой платформе';
    }
    if (error is StateError) return 'Модель не загрузилась';
    if (error is PlatformException) {
      return source == ImageSource.camera
          ? 'Не удалось открыть камеру'
          : 'Не удалось открыть галерею';
    }
    return 'Не удалось обработать фото';
  }

  @override
  Widget build(BuildContext context) {
    final supported = PlantClassifier.isSupported;
    final top = _predictions.isEmpty ? null : _predictions.first;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Распознать по фото', style: AppText.sectionTitle),
              ),
              if (_phase == _Phase.ready && top != null)
                StatusDot(color: confidenceColor(top.confidence)),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Text(
            supported
                ? 'Модель работает на устройстве, фото не покидает телефон'
                : 'Распознавание доступно в мобильном приложении',
            style: AppText.secondary,
          ),
          if (supported) ...[
            const SizedBox(height: Gap.md),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: primaryButtonStyle(),
                    onPressed: _phase == _Phase.working
                        ? null
                        : () => _recognize(ImageSource.camera),
                    child: const Text('Камера'),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: OutlinedButton(
                    style: secondaryButtonStyle(),
                    onPressed: _phase == _Phase.working
                        ? null
                        : () => _recognize(ImageSource.gallery),
                    child: const Text('Галерея'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Gap.lg),
          Text(
            'Известные культуры: ${knownCrops().join(', ')}',
            style: AppText.caption,
          ),
          if (_phase == _Phase.working) ...[
            const SizedBox(height: Gap.md),
            LinearProgressIndicator(
              minHeight: 4,
              color: Palette.accent,
              backgroundColor: Palette.border,
            ),
            const SizedBox(height: Gap.sm),
            Text('Анализ фото', style: AppText.caption),
          ],
          if (_phase == _Phase.failed) ...[
            const SizedBox(height: Gap.md),
            Text(_error, style: AppText.secondary.copyWith(color: Palette.red)),
          ],
          if (_phase == _Phase.ready && _photo != null) ...[
            const SizedBox(height: Gap.md),
            RecognitionResult(
              photo: _photo!,
              predictions: _predictions,
              state: widget.state,
            ),
          ],
        ],
      ),
    );
  }
}

/// Цвет точки уверенности по вероятности модели.
Color confidenceColor(double confidence) {
  if (confidence >= 0.7) return Palette.green;
  if (confidence >= 0.45) return Palette.amber;
  return Palette.red;
}

class _Preview extends StatelessWidget {
  const _Preview({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 140,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: Palette.border),
        borderRadius: BorderRadius.circular(Corners.control),
      ),
      child: Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Palette.grid,
          alignment: Alignment.center,
          child: Text('Фото не отображается', style: AppText.secondary),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.prediction,
    required this.emphasized,
  });

  final PlantPrediction prediction;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: Row(
        children: [
          StatusDot(color: confidenceColor(prediction.confidence)),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Text(
              '${prediction.plant} · ${prediction.disease}',
              style: emphasized ? AppText.sectionTitle : AppText.secondary,
            ),
          ),
          const SizedBox(width: Gap.sm),
          Text(
            '${prediction.percent}%',
            style: emphasized ? AppText.sectionTitle : AppText.caption,
          ),
        ],
      ),
    );
  }
}

/// Результат распознавания: фото, варианты модели и вывод по базе болезней.
class RecognitionResult extends StatelessWidget {
  const RecognitionResult({
    super.key,
    required this.photo,
    required this.predictions,
    required this.state,
  });

  final Uint8List photo;
  final List<PlantPrediction> predictions;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final top = predictions.isEmpty ? null : predictions.first;
    final color =
        top == null ? Palette.inkMuted : confidenceColor(top.confidence);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Preview(bytes: photo),
        const SizedBox(height: Gap.md),
        for (var rank = 0; rank < predictions.length; rank++)
          _ResultRow(
            prediction: predictions[rank],
            emphasized: rank == 0,
          ),
        if (top != null && !top.isReliable) ...[
          const SizedBox(height: Gap.md),
          Row(
            children: [
              StatusDot(color: color),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Text(
                  'Модель не уверена',
                  style: AppText.sectionTitle.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Text(
            'Уверенность ${top.percent}%, надёжный порог '
            '${(kConfidenceFloor * 100).round()}%. '
            'Скорее всего лист не из ${knownCropCount()} культур модели '
            'или фото снято при недостаточном свете.',
            style: AppText.secondary,
          ),
        ],
        if (top != null && top.isReliable && top.isHealthy) ...[
          const SizedBox(height: Gap.sm),
          Text('Модель не нашла признаков болезни', style: AppText.secondary),
        ],
        if (top != null && top.isReliable && top.diseaseId != null) ...[
          const SizedBox(height: Gap.md),
          const Divider(),
          const SizedBox(height: Gap.md),
          _Treatment(prediction: top, state: state),
        ],
        if (top != null &&
            top.isReliable &&
            top.diseaseId == null &&
            !top.isHealthy) ...[
          const SizedBox(height: Gap.sm),
          Text('Этой болезни пока нет в базе', style: AppText.secondary),
        ],
      ],
    );
  }
}

class _Treatment extends StatelessWidget {
  const _Treatment({required this.prediction, required this.state});

  final PlantPrediction prediction;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final disease = diseaseById(prediction.diseaseId!);
    if (disease == null) return const SizedBox.shrink();
    final inHistory = state.historyIds.contains(disease.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(disease.name, style: AppText.sectionTitle),
            ),
            const SizedBox(width: Gap.sm),
            RiskChip(risk: disease.risk),
          ],
        ),
        const SizedBox(height: Gap.xs),
        Text(disease.treatment, style: AppText.body),
        const SizedBox(height: Gap.md),
        SizedBox(
          width: double.infinity,
          child: inHistory
              ? FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.accentSoft,
                    foregroundColor: Palette.accentInk,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.lg,
                      vertical: Gap.md,
                    ),
                    textStyle: AppText.button,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Corners.control),
                    ),
                  ),
                  onPressed: () => state.toggleHistory(disease.id),
                  child: const Text('В истории растения'),
                )
              : OutlinedButton(
                  style: secondaryButtonStyle(),
                  onPressed: () => state.toggleHistory(disease.id),
                  child: const Text('Отметить в истории растения'),
                ),
        ),
      ],
    );
  }
}
