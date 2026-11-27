import 'package:material_ui/material_ui.dart';

import '../models/sensor_sample.dart';
import '../theme/app_theme.dart';

/// Метрика графика: название, цвет линии и единица измерения.
enum ChartMetric {
  soil('Почва', '%'),
  temperature('Температура', '°C'),
  humidity('Воздух', '%');

  const ChartMetric(this.label, this.unit);

  final String label;
  final String unit;

  /// Цвет линии берётся из текущей палитры, тема может переключаться.
  Color get color => switch (this) {
        ChartMetric.soil => Palette.soil,
        ChartMetric.temperature => Palette.temperature,
        ChartMetric.humidity => Palette.air,
      };

  double read(SensorSample sample) => switch (this) {
        ChartMetric.soil => sample.soil.toDouble(),
        ChartMetric.temperature => sample.temperature,
        ChartMetric.humidity => sample.humidity.toDouble(),
      };
}

/// График показаний за сессию. Заголовок не нужен: метрику называет
/// выбранный чип, а последнее значение подписано прямо у линии.
class MetricChart extends StatelessWidget {
  const MetricChart({super.key, required this.samples, required this.metric});

  final List<SensorSample> samples;
  final ChartMetric metric;

  @override
  Widget build(BuildContext context) {
    if (samples.length < 2) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.xxl),
        child: Center(
          child: Text('Нужно два и больше замера', style: AppText.secondary),
        ),
      );
    }

    final values = samples.map(metric.read).toList(growable: false);
    var minValue = values.first;
    var maxValue = values.first;
    for (final value in values) {
      if (value < minValue) minValue = value;
      if (value > maxValue) maxValue = value;
    }
    if (maxValue - minValue < 1) {
      maxValue = minValue + 1;
    }

    return SizedBox(
      height: 172,
      child: CustomPaint(
        painter: _MetricPainter(
          values: values,
          minValue: minValue,
          maxValue: maxValue,
          color: metric.color,
          unit: metric.unit,
          startLabel: _clock(samples.first.time),
          endLabel: _clock(samples.last.time),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  static String _clock(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

String _format(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
}

class _MetricPainter extends CustomPainter {
  const _MetricPainter({
    required this.values,
    required this.minValue,
    required this.maxValue,
    required this.color,
    required this.unit,
    required this.startLabel,
    required this.endLabel,
  });

  final List<double> values;
  final double minValue;
  final double maxValue;
  final Color color;
  final String unit;
  final String startLabel;
  final String endLabel;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 34.0;
    const rightPad = 58.0;
    const topPad = 14.0;
    const bottomPad = 24.0;

    final plot = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );
    if (plot.width <= 8 || plot.height <= 8) return;

    final grid = Paint()
      ..color = Palette.grid
      ..strokeWidth = 1;

    for (var i = 0; i <= 2; i++) {
      final y = plot.top + plot.height * i / 2;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
    }

    _drawLabel(
      canvas,
      _format(maxValue),
      Offset(plot.left - Gap.sm, plot.top),
      right: true,
    );
    _drawLabel(
      canvas,
      _format(minValue),
      Offset(plot.left - Gap.sm, plot.bottom),
      right: true,
    );

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final t = values.length == 1 ? 0.0 : i / (values.length - 1);
      final x = plot.left + plot.width * t;
      final ratio = (values[i] - minValue) / (maxValue - minValue);
      final y = plot.bottom - plot.height * ratio;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final lastRatio = (values.last - minValue) / (maxValue - minValue);
    final lastPoint = Offset(
      plot.right,
      plot.bottom - plot.height * lastRatio,
    );
    canvas.drawCircle(
      lastPoint,
      3.5,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    _drawLabel(
      canvas,
      '${_format(values.last)} $unit',
      Offset(lastPoint.dx + Gap.sm, lastPoint.dy),
      style: AppText.caption.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );

    _drawLabel(canvas, startLabel, Offset(plot.left, plot.bottom + Gap.sm));
    _drawLabel(
      canvas,
      endLabel,
      Offset(plot.right, plot.bottom + Gap.sm),
      right: true,
      bottom: true,
    );
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool right = false,
    bool bottom = false,
    TextStyle? style,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style ?? AppText.caption),
      textDirection: TextDirection.ltr,
      textAlign: right ? TextAlign.right : TextAlign.left,
    )..layout();

    final dx = right ? anchor.dx - painter.width : anchor.dx;
    final dy = bottom
        ? anchor.dy - painter.height
        : anchor.dy - painter.height / 2;
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(_MetricPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.minValue != minValue ||
        oldDelegate.maxValue != maxValue;
  }
}
