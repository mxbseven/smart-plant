import 'package:material_ui/material_ui.dart';

import '../models/disease.dart';
import '../models/journal_event.dart';
import '../theme/app_theme.dart';

Color riskColor(RiskLevel risk) {
  return switch (risk) {
    RiskLevel.low => Palette.green,
    RiskLevel.medium => Palette.amber,
    RiskLevel.high => Palette.orange,
    RiskLevel.critical => Palette.red,
  };
}

Color riskSoft(RiskLevel risk) {
  return switch (risk) {
    RiskLevel.low => Palette.greenSoft,
    RiskLevel.medium => Palette.amberSoft,
    RiskLevel.high => Palette.orangeSoft,
    RiskLevel.critical => Palette.redSoft,
  };
}

class RiskChip extends StatelessWidget {
  const RiskChip({super.key, required this.risk});

  final RiskLevel risk;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.xs),
      decoration: BoxDecoration(
        color: riskSoft(risk),
        borderRadius: BorderRadius.circular(Corners.chip),
      ),
      child: Text(
        risk.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: riskColor(risk),
        ),
      ),
    );
  }
}

Color severityColor(EventSeverity severity) {
  return switch (severity) {
    EventSeverity.info => Palette.inkMuted,
    EventSeverity.warning => Palette.amber,
    EventSeverity.critical => Palette.red,
  };
}

Color severitySoft(EventSeverity severity) {
  return switch (severity) {
    EventSeverity.info => Palette.border,
    EventSeverity.warning => Palette.amberSoft,
    EventSeverity.critical => Palette.redSoft,
  };
}

class SeverityChip extends StatelessWidget {
  const SeverityChip({super.key, required this.severity});

  final EventSeverity severity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.xs),
      decoration: BoxDecoration(
        color: severitySoft(severity),
        borderRadius: BorderRadius.circular(Corners.chip),
      ),
      child: Text(
        severity.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: severityColor(severity),
        ),
      ),
    );
  }
}

/// Точка состояния подключения. Цвет соответствует реальному статусу.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Чип выбора. Показывает, что именно выбрано в данный момент.
class SelectableChip extends StatelessWidget {
  const SelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      selectedColor: Palette.accentSoft,
      backgroundColor: Palette.surface,
      side: BorderSide(
        color: selected ? Palette.accent : Palette.borderStrong,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.chip),
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? Palette.accentInk : Palette.inkMuted,
      ),
    );
  }
}
