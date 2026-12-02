import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/chips.dart';
import '../widgets/metric_chart.dart';

/// График показаний за сессию и журнал событий по порогам.
class JournalPage extends StatefulWidget {
  const JournalPage({super.key, required this.state});

  final AppState state;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  ChartMetric _metric = ChartMetric.soil;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    return ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        ScreenHeader('Журнал'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (final metric in ChartMetric.values)
                    SelectableChip(
                      label: metric.label,
                      selected: _metric == metric,
                      onSelected: (_) =>
                          setState(() => _metric = metric),
                    ),
                ],
              ),
              const SizedBox(height: Gap.lg),
              if (_metric == ChartMetric.soil && !state.soilAvailable)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.xxl),
                  child: Center(
                    child: Text(
                      'Датчик почвы не подключён',
                      style: AppText.secondary,
                    ),
                  ),
                )
              else
                MetricChart(samples: state.samples, metric: _metric),
            ],
          ),
        ),
        const SizedBox(height: Gap.xl),
        SectionHeader(
          'События',
          trailing: state.events.isEmpty
              ? null
              : TextButton(
                  onPressed: () => _confirmClear(state),
                  style: TextButton.styleFrom(
                    foregroundColor: Palette.onBgMuted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.sm,
                    ),
                    textStyle: AppText.caption,
                  ),
                  child: const Text('Очистить журнал'),
                ),
        ),
        if (state.events.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.xxl),
            child: Column(
              children: [
                Text(
                  'Событий пока нет',
                  style: AppText.sectionTitle.copyWith(color: Palette.onBg),
                ),
                SizedBox(height: Gap.xs),
                Text(
                  'Пороги задаются во вкладке «Настройки»',
                  style: AppText.secondary
                      .copyWith(color: Palette.onBgMuted),
                ),
              ],
            ),
          )
        else
          for (final event in state.events)
            Container(
              margin: const EdgeInsets.only(bottom: Gap.sm),
              padding: const EdgeInsets.all(Gap.md),
              decoration: cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SeverityChip(severity: event.severity),
                      const Spacer(),
                      Text(_stamp(event.time), style: AppText.caption),
                    ],
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(event.title, style: AppText.body),
                  const SizedBox(height: Gap.xs),
                  Text(event.detail, style: AppText.secondary),
                ],
              ),
            ),
      ],
    );
  }

  Future<void> _confirmClear(AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Очистить журнал'),
        content: Text(
          'Все записи о показателях будут удалены.',
          style: AppText.secondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: primaryButtonStyle(),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
    if (confirmed == true) state.clearEvents();
  }

  String _stamp(DateTime time) {
    final now = DateTime.now();
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    if (time.year == now.year &&
        time.month == now.month &&
        time.day == now.day) {
      return '$hour:$minute';
    }
    final day = time.day.toString().padLeft(2, '0');
    final month = time.month.toString().padLeft(2, '0');
    return '$day.$month $hour:$minute';
  }
}
