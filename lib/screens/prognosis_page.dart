import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';

/// Список болезней, отсортированный по совпадению условий.
class PrognosisPage extends StatelessWidget {
  const PrognosisPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final items = state.prognosis();

    return ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        const ScreenHeader('Прогноз'),
        for (final item in items)
          Container(
            margin: const EdgeInsets.only(bottom: Gap.md),
            padding: const EdgeInsets.all(Gap.lg),
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.disease.name,
                        style: AppText.sectionTitle,
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    Text(
                      '${item.score}%',
                      style: AppText.figureSm.copyWith(color: _color(item.score)),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.sm),
                for (final reason in item.reasons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.xs),
                    child: Text(reason, style: AppText.secondary),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Color _color(int score) {
    if (score >= 50) return Palette.red;
    if (score >= 30) return Palette.amber;
    return Palette.green;
  }
}
