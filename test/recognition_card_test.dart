import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:smart_plant/data/plant_classes.dart';
import 'package:smart_plant/services/plant_recognition.dart';
import 'package:smart_plant/state/app_state.dart';
import 'package:smart_plant/widgets/recognition_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlantClass classNamed(String className) {
  return kPlantClasses.firstWhere(
    (plantClass) => plantClass.className == className,
  );
}

Uint8List tinyPhoto() {
  final image = img.Image(width: 8, height: 8);
  img.fill(image, color: img.ColorRgb8(20, 120, 40));
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('карточка показывает культуры модели', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();
    addTearDown(state.dispose);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: RecognitionCard(state: state))),
    );

    expect(find.text('Распознать по фото'), findsOneWidget);
    expect(find.text('Камера'), findsOneWidget);
    expect(find.text('Галерея'), findsOneWidget);
    expect(find.textContaining('Известные культуры'), findsOneWidget);
    expect(find.textContaining('томат'), findsOneWidget);
  });

  testWidgets('сомнительный ответ не предлагает лечение', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();
    addTearDown(state.dispose);

    final predictions = <PlantPrediction>[
      PlantPrediction(
        plantClass: classNamed('Cherry_(including_sour)___Powdery_mildew'),
        confidence: 0.64,
      ),
      PlantPrediction(
        plantClass: classNamed('Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot'),
        confidence: 0.3,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecognitionResult(
              photo: tinyPhoto(),
              predictions: predictions,
              state: state,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Модель не уверена'), findsOneWidget);
    expect(find.textContaining('Уверенность 64%'), findsOneWidget);
    expect(find.textContaining('надёжный порог 70%'), findsOneWidget);
    expect(find.text('Отметить в истории растения'), findsNothing);
    expect(find.text('В истории растения'), findsNothing);
  });

  testWidgets('надёжный ответ показывает лечение из базы', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();
    addTearDown(state.dispose);

    final predictions = <PlantPrediction>[
      PlantPrediction(
        plantClass: classNamed('Tomato___Late_blight'),
        confidence: 0.93,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecognitionResult(
              photo: tinyPhoto(),
              predictions: predictions,
              state: state,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Модель не уверена'), findsNothing);
    expect(find.text('Отметить в истории растения'), findsOneWidget);
    expect(find.textContaining('медьсодержащим'), findsOneWidget);
  });
}
