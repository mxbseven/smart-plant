import 'package:material_ui/material_ui.dart';

import 'screens/diseases_page.dart';
import 'screens/journal_page.dart';
import 'screens/monitor_page.dart';
import 'screens/prognosis_page.dart';
import 'screens/settings_page.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.load();
  runApp(SmartPlantApp(state: state));
}

class SmartPlantApp extends StatelessWidget {
  const SmartPlantApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return MaterialApp(
          title: 'Smart Plant',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: MainShell(state: state),
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.state});

  final AppState state;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final pages = [
              MonitorPage(state: state),
              PrognosisPage(state: state),
              DiseasesPage(state: state),
              JournalPage(state: state),
              SettingsPage(state: state),
            ];
            return IndexedStack(index: _index, children: pages);
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: Palette.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Palette.accentSoft,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.videocam_outlined),
            selectedIcon: Icon(Icons.videocam, color: Palette.accent),
            label: 'Монитор',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics, color: Palette.accent),
            label: 'Прогноз',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: Palette.accent),
            label: 'Болезни',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history, color: Palette.accent),
            label: 'Журнал',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings, color: Palette.accent),
            label: 'Настройки',
          ),
        ],
      ),
    );
  }
}
