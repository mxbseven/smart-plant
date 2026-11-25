import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Полоса с отмеченной нормой и меткой текущего значения.
class RangeMeter extends StatelessWidget {
  const RangeMeter({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.targetMin,
    required this.targetMax,
    required this.color,
  });

  final double value;
  final double min;
  final double max;
  final double targetMin;
  final double targetMax;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        double fraction(double v) {
          if (max <= min) return 0;
          return ((v - min) / (max - min)).clamp(0.0, 1.0).toDouble();
        }

        final zoneLeft = width * fraction(targetMin);
        final zoneRight = width * fraction(targetMax);
        final marker = width * fraction(value);

        return SizedBox(
          height: 8,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Palette.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: zoneLeft,
                top: 0,
                bottom: 0,
                width: (zoneRight - zoneLeft).clamp(0.0, width).toDouble(),
                child: const ColoredBox(color: Palette.accentSoft),
              ),
              Positioned(
                left: (marker - 4).clamp(0.0, width - 8).toDouble(),
                top: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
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
