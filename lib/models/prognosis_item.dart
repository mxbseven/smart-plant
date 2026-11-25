import 'disease.dart';

class PrognosisItem {
  const PrognosisItem({
    required this.disease,
    required this.score,
    required this.reasons,
    required this.conditionActive,
  });

  final PlantDisease disease;
  final int score;
  final List<String> reasons;
  final bool conditionActive;
}
