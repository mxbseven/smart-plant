/// Классы офлайн-модели распознавания болезней по фото.
///
/// Модель обучена на наборе PlantVillage и возвращает 38 классов.
/// Порядок списка совпадает с порядком выходных значений модели
/// и с файлом assets/models/class_names.txt.
class PlantClass {
  const PlantClass({
    required this.className,
    required this.plant,
    required this.disease,
    this.diseaseId,
  });

  /// Метка модели, например `Tomato___Late_blight`.
  final String className;

  /// Растение по-русски.
  final String plant;

  /// Болезнь по-русски. У здорового растения — [healthyLabel].
  final String disease;

  /// Идентификатор в базе болезней приложения, если болезнь там есть.
  final String? diseaseId;

  bool get isHealthy => disease == healthyLabel;
}

/// Метка здорового растения в списке классов.
const String healthyLabel = 'Здоров';

const List<PlantClass> kPlantClasses = <PlantClass>[
  PlantClass(
    className: 'Apple___Apple_scab',
    plant: 'Яблоня',
    disease: 'Парша',
  ),
  PlantClass(
    className: 'Apple___Black_rot',
    plant: 'Яблоня',
    disease: 'Чёрная гниль',
  ),
  PlantClass(
    className: 'Apple___Cedar_apple_rust',
    plant: 'Яблоня',
    disease: 'Ржавчина яблони',
  ),
  PlantClass(
    className: 'Apple___healthy',
    plant: 'Яблоня',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Blueberry___healthy',
    plant: 'Голубика',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Cherry_(including_sour)___Powdery_mildew',
    plant: 'Вишня',
    disease: 'Мучнистая роса',
    diseaseId: 'powdery_mildew',
  ),
  PlantClass(
    className: 'Cherry_(including_sour)___healthy',
    plant: 'Вишня',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot',
    plant: 'Кукуруза',
    disease: 'Церкоспороз',
  ),
  PlantClass(
    className: 'Corn_(maize)___Common_rust_',
    plant: 'Кукуруза',
    disease: 'Ржавчина',
  ),
  PlantClass(
    className: 'Corn_(maize)___Northern_Leaf_Blight',
    plant: 'Кукуруза',
    disease: 'Северный листовой ожог',
  ),
  PlantClass(
    className: 'Corn_(maize)___healthy',
    plant: 'Кукуруза',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Grape___Black_rot',
    plant: 'Виноград',
    disease: 'Чёрная гниль',
  ),
  PlantClass(
    className: 'Grape___Esca_(Black_Measles)',
    plant: 'Виноград',
    disease: 'Эска',
  ),
  PlantClass(
    className: 'Grape___Leaf_blight_(Isariopsis_Leaf_Spot)',
    plant: 'Виноград',
    disease: 'Листовой ожог',
  ),
  PlantClass(
    className: 'Grape___healthy',
    plant: 'Виноград',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Orange___Haunglongbing_(Citrus_greening)',
    plant: 'Апельсин',
    disease: 'Гренинг цитрусов',
  ),
  PlantClass(
    className: 'Peach___Bacterial_spot',
    plant: 'Персик',
    disease: 'Бактериальная пятнистость',
  ),
  PlantClass(
    className: 'Peach___healthy',
    plant: 'Персик',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Pepper,_bell___Bacterial_spot',
    plant: 'Перец',
    disease: 'Бактериальная пятнистость',
    diseaseId: 'bacterial_spot',
  ),
  PlantClass(
    className: 'Pepper,_bell___healthy',
    plant: 'Перец',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Potato___Early_blight',
    plant: 'Картофель',
    disease: 'Альтернариоз',
    diseaseId: 'early_blight',
  ),
  PlantClass(
    className: 'Potato___Late_blight',
    plant: 'Картофель',
    disease: 'Фитофтороз',
    diseaseId: 'late_blight',
  ),
  PlantClass(
    className: 'Potato___healthy',
    plant: 'Картофель',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Raspberry___healthy',
    plant: 'Малина',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Soybean___healthy',
    plant: 'Соя',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Squash___Powdery_mildew',
    plant: 'Кабачок',
    disease: 'Мучнистая роса',
    diseaseId: 'powdery_mildew',
  ),
  PlantClass(
    className: 'Strawberry___Leaf_scorch',
    plant: 'Клубника',
    disease: 'Ожог листа',
  ),
  PlantClass(
    className: 'Strawberry___healthy',
    plant: 'Клубника',
    disease: healthyLabel,
  ),
  PlantClass(
    className: 'Tomato___Bacterial_spot',
    plant: 'Томат',
    disease: 'Бактериальная пятнистость',
    diseaseId: 'bacterial_spot',
  ),
  PlantClass(
    className: 'Tomato___Early_blight',
    plant: 'Томат',
    disease: 'Альтернариоз',
    diseaseId: 'early_blight',
  ),
  PlantClass(
    className: 'Tomato___Late_blight',
    plant: 'Томат',
    disease: 'Фитофтороз',
    diseaseId: 'late_blight',
  ),
  PlantClass(
    className: 'Tomato___Leaf_Mold',
    plant: 'Томат',
    disease: 'Кладоспориоз',
    diseaseId: 'cladosporiosis',
  ),
  PlantClass(
    className: 'Tomato___Septoria_leaf_spot',
    plant: 'Томат',
    disease: 'Септориоз',
    diseaseId: 'septoria',
  ),
  PlantClass(
    className: 'Tomato___Spider_mites Two-spotted_spider_mite',
    plant: 'Томат',
    disease: 'Паутинный клещ',
    diseaseId: 'spider_mite',
  ),
  PlantClass(
    className: 'Tomato___Target_Spot',
    plant: 'Томат',
    disease: 'Точечный некроз',
    diseaseId: 'target_spot',
  ),
  PlantClass(
    className: 'Tomato___Tomato_Yellow_Leaf_Curl_Virus',
    plant: 'Томат',
    disease: 'Жёлтая курчавость листа',
    diseaseId: 'leaf_curl',
  ),
  PlantClass(
    className: 'Tomato___Tomato_mosaic_virus',
    plant: 'Томат',
    disease: 'Вирусная мозаика',
    diseaseId: 'mosaic',
  ),
  PlantClass(
    className: 'Tomato___healthy',
    plant: 'Томат',
    disease: healthyLabel,
  ),
];

/// Класс по позиции в выходном векторе модели.
PlantClass? plantClassAt(int index) {
  if (index < 0 || index >= kPlantClasses.length) return null;
  return kPlantClasses[index];
}

/// Культуры, которые модель различает по листу, по алфавиту.
List<String> knownCrops() {
  final names = kPlantClasses
      .map((plantClass) => plantClass.plant.toLowerCase())
      .toSet()
      .toList();
  names.sort();
  return names;
}

/// Число культур в наборе модели.
int knownCropCount() => knownCrops().length;
