import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_plant/main.dart';
import 'package:smart_plant/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('все пять экранов открываются без ошибок разметки',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);

    for (var index = 0; index < 5; index++) {
      await tester.tap(find.byType(NavigationDestination).at(index));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(NavigationBar), findsOneWidget);
    state.dispose();
  });

  testWidgets('настройки связи сохраняются в состоянии', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();

    await tester.tap(find.byType(NavigationDestination).at(4));
    await tester.pump();

    expect(find.text('Регион'), findsOneWidget);

    // Якорь у верха: заголовок «Регион» из-за новой карточки
    // упирается в панель навигации и не принимает перетаскивание.
    await tester.drag(find.text('Связь'), const Offset(0, -600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Пороги'), findsOneWidget);

    state.dispose();
  });

  testWidgets('выбор страны показывает её области', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = await AppState.load();

    tester.view.physicalSize = const Size(412 * 2.75, 915 * 2.75);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SmartPlantApp(state: state));
    await tester.pump();

    await tester.tap(find.byType(NavigationDestination).at(4));
    await tester.pump();

    await tester.drag(find.text('Связь'), const Offset(0, -600));
    await tester.pump();

    // Области Казахстана скрыты, пока выбран весь мир.
    expect(find.text('Акмолинская область'), findsNothing);

    await tester.ensureVisible(find.text('Казахстан'));
    await tester.pump();
    await tester.tap(find.text('Казахстан'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.regionId, 'kz');

    await tester.drag(find.text('Казахстан'), const Offset(0, -300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Акмолинская область'), findsOneWidget);
    expect(find.text('Казахстан'), findsOneWidget);

    await tester.ensureVisible(find.text('Акмолинская область'));
    await tester.pump();
    await tester.tap(find.text('Акмолинская область'));
    await tester.pump();

    expect(state.regionId, 'akmola');

    state.dispose();
  });
}
