import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/progress_store.dart';
import 'data/question.dart';
import 'l10n/strings.dart';
import 'logic/app_state.dart';
import 'logic/reminder_service.dart';
import 'logic/sound_service.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/intro_screen.dart';
import 'ui/screens/progress_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/exam_date.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Overpass',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final bank = parseQuestionBank(
    await rootBundle.loadString('assets/data/questions.json'),
  );
  final store = await ProgressStore.open();
  final reminders = ReminderService();
  await reminders.init();
  final sounds = SoundService();
  // Wait (hidden by the native splash) so the intro's turn signal is loaded;
  // past 800 ms we start anyway and loading continues in the background.
  // Web stays silent until the first tap: browsers block autoplay.
  await sounds.init().timeout(
    const Duration(milliseconds: 800),
    onTimeout: () {},
  );
  final state = AppState(
    bank: bank,
    cards: store.loadCards(),
    profile: store.loadProfile(),
    settings: store.loadSettings(),
    store: store,
    sounds: sounds,
    reminders: reminders,
  );
  runApp(PermisApp(state: state));
  unawaited(state.rescheduleReminders()); // refresh texts and dates at launch
}

class PermisApp extends StatelessWidget {
  final AppState state;
  const PermisApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(
        builder: (context) {
          final s = S(AppScope.of(context).lang);
          return MaterialApp(
            title: s.appName,
            debugShowCheckedModeBanner: false,
            locale: Locale(AppScope.of(context).lang.name),
            supportedLocales: const [Locale('fr'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            home: const IntroGate(child: RootShell()),
          );
        },
      ),
    );
  }
}

/// Bottom navigation: Home / Progress / Settings.
class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    // First launch: ask the exam date once the intro (~1.9 s) is over.
    Future.delayed(const Duration(milliseconds: 2300), () {
      if (mounted && !AppScope.read(context).settings.examDateAsked) {
        askExamDate(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S(AppScope.of(context).lang);
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [HomeScreen(), ProgressScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: s.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            selectedIcon: const Icon(Icons.insights_rounded),
            label: s.progress,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: s.settings,
          ),
        ],
      ),
    );
  }
}
