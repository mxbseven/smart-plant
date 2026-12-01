import 'package:material_ui/material_ui.dart';

import '../data/diseases.dart';
import '../data/regions.dart';
import '../models/disease.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/chips.dart';
import '../widgets/recognition_card.dart';

class DiseasesPage extends StatefulWidget {
  const DiseasesPage({super.key, required this.state});

  final AppState state;

  @override
  State<DiseasesPage> createState() => _DiseasesPageState();
}

class _DiseasesPageState extends State<DiseasesPage> {
  String _query = '';
  bool _onlyMine = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final hasOwnRegion = state.regionId != kWorldId;
    final query = _query.trim().toLowerCase();

    final items = kDiseasesDatabase.where((disease) {
      if (_onlyMine && hasOwnRegion && !disease.coversRegion(state.regionId)) {
        return false;
      }
      if (query.isEmpty) return true;
      return disease.name.toLowerCase().contains(query) ||
          disease.symptoms.toLowerCase().contains(query) ||
          disease.triggerSummary.toLowerCase().contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        ScreenHeader('База болезней'),
        RecognitionCard(state: state),
        const SizedBox(height: Gap.md),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          style: AppText.body.copyWith(color: Palette.onBg),
          cursorColor: Palette.accent,
          decoration: InputDecoration(
            hintText: 'Найти болезнь',
            hintStyle: AppText.secondary.copyWith(color: Palette.onBgMuted),
            prefixIcon: Icon(
              Icons.search,
              size: 20,
              color: Palette.onBgMuted,
            ),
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
          ),
        ),
        if (hasOwnRegion) ...[
          const SizedBox(height: Gap.md),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              SelectableChip(
                label: regionById(state.regionId).name,
                selected: _onlyMine,
                onSelected: (value) => setState(() => _onlyMine = value),
              ),
              SelectableChip(
                label: 'Все регионы',
                selected: !_onlyMine,
                onSelected: (value) => setState(() => _onlyMine = !value),
              ),
            ],
          ),
        ],
        const SizedBox(height: Gap.lg),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.xxl),
            child: Column(
              children: [
                Text(
                  'Ничего не найдено',
                  style: AppText.sectionTitle.copyWith(color: Palette.onBg),
                ),
                SizedBox(height: Gap.xs),
                Text(
                  'Проверьте запрос или снимите фильтр региона',
                  style: AppText.secondary
                      .copyWith(color: Palette.onBgMuted),
                ),
              ],
            ),
          )
        else
          for (final disease in items)
            _DiseaseTile(
              disease: disease,
              inHistory: state.historyIds.contains(disease.id),
              onToggle: () => state.toggleHistory(disease.id),
            ),
      ],
    );
  }
}

class _DiseaseTile extends StatelessWidget {
  const _DiseaseTile({
    required this.disease,
    required this.inHistory,
    required this.onToggle,
  });

  final PlantDisease disease;
  final bool inHistory;
  final VoidCallback onToggle;

  String get _regions {
    if (disease.regions.contains(kWorldId)) return 'Весь мир';
    return disease.regions.map((id) => regionById(id).name).join(', ');
  }

  String get _seasons =>
      disease.seasons.map((season) => season.label).join(', ');

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Gap.md),
      clipBehavior: Clip.antiAlias,
      decoration: cardDecoration(),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.xs,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          Gap.lg,
          Gap.xs,
          Gap.lg,
          Gap.lg,
        ),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Row(
          children: [
            Expanded(
              child: Text(disease.name, style: AppText.sectionTitle),
            ),
            const SizedBox(width: Gap.sm),
            RiskChip(risk: disease.risk),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: Gap.xs),
          child: Text(disease.summary, style: AppText.secondary),
        ),
        children: [
          _Fact(label: 'Регион', value: _regions),
          _Fact(label: 'Сезон', value: _seasons),
          _Fact(label: 'Условия', value: disease.triggerSummary),
          const SizedBox(height: Gap.md),
          const Divider(),
          const SizedBox(height: Gap.md),
          _Paragraph(label: 'Признаки', text: disease.symptoms),
          _Paragraph(label: 'Лечение', text: disease.treatment),
          _Paragraph(label: 'Профилактика', text: disease.prevention),
          const SizedBox(height: Gap.lg),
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
                        borderRadius:
                            BorderRadius.circular(Corners.control),
                      ),
                    ),
                    onPressed: onToggle,
                    child: const Text('В истории растения'),
                  )
                : OutlinedButton(
                    style: secondaryButtonStyle(),
                    onPressed: onToggle,
                    child: const Text('Отметить в истории растения'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(label, style: AppText.caption),
          ),
          Expanded(child: Text(value, style: AppText.body)),
        ],
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: Gap.xs),
          Text(text, style: AppText.body),
        ],
      ),
    );
  }
}
