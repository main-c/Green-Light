import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permis_g1/data/question.dart';
import 'package:permis_g1/logic/app_state.dart';
import 'package:permis_g1/logic/quiz_controller.dart';
import 'package:permis_g1/ui/screens/home_screen.dart';
import 'package:permis_g1/ui/screens/intro_screen.dart';
import 'package:permis_g1/ui/screens/progress_screen.dart';
import 'package:permis_g1/ui/screens/quiz_screen.dart';
import 'package:permis_g1/ui/screens/settings_screen.dart';
import 'package:permis_g1/ui/theme.dart';
import 'package:permis_g1/ui/widgets/feu.dart';
import 'package:permis_g1/ui/widgets/road.dart';
import 'package:permis_g1/ui/widgets/common.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bank = parseQuestionBank(
    File('assets/data/questions.json').readAsStringSync(),
  );

  Widget wrap(Widget child, Brightness b, {AppState? state}) => AppScope(
    state: state ?? AppState(bank: bank),
    child: MaterialApp(
      theme: buildTheme(b),
      home: Scaffold(body: child),
    ),
  );

  testWidgets('Feu renders and animates every mood', (t) async {
    for (final mood in FeuMood.values) {
      await t.pumpWidget(wrap(Feu(mood: mood, height: 200), Brightness.light));
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 170));
      }
      expect(t.takeException(), isNull, reason: mood.name);
    }
  });

  testWidgets('Feu switches mood smoothly', (t) async {
    final mood = ValueNotifier(FeuMood.think);
    await t.pumpWidget(
      wrap(
        ValueListenableBuilder<FeuMood>(
          valueListenable: mood,
          builder: (_, m, _) => Feu(mood: m, height: 120),
        ),
        Brightness.dark,
      ),
    );
    for (final m in [FeuMood.happy, FeuMood.wrong, FeuMood.combo]) {
      mood.value = m;
      await t.pump(const Duration(milliseconds: 120));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('resting Feu stops redrawing, a mood change wakes him', (
    t,
  ) async {
    final mood = ValueNotifier(FeuMood.idle);
    await t.pumpWidget(
      wrap(
        ValueListenableBuilder<FeuMood>(
          valueListenable: mood,
          builder: (_, m, _) => Feu(mood: m, height: 120),
        ),
        Brightness.light,
      ),
    );
    for (var i = 0; i < 22; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(t.binding.hasScheduledFrame, isFalse, reason: 'frozen');
    mood.value = FeuMood.happy;
    await t.pump();
    expect(t.binding.hasScheduledFrame, isTrue, reason: 'awake again');
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
  });

  testWidgets('road widgets render', (t) async {
    await t.pumpWidget(
      wrap(
        Column(
          children: [
            const RoadBar(value: 0.6),
            const SpeedGauge(value: 0.42),
            Row(
              children: [
                for (final k in SignKind.values) SignIcon(k, size: 40),
              ],
            ),
          ],
        ),
        Brightness.light,
      ),
    );
    await t.pump(const Duration(seconds: 2));
    expect(t.takeException(), isNull);
  });

  for (final b in Brightness.values) {
    testWidgets('home screen lays out on a phone (${b.name})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrap(const HomeScreen(), b));
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
      expect(find.text('On roule ?'), findsOneWidget);
    });

    testWidgets('progress screen fits a narrow phone (${b.name})', (t) async {
      t.view.physicalSize = const Size(343 * 3, 760 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrap(const ProgressScreen(), b));
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
    });

    testWidgets('traps card shows the most-missed question (${b.name})', (
      t,
    ) async {
      t.view.physicalSize = const Size(343 * 3, 760 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final state = AppState(bank: bank);
      await t.pumpWidget(wrap(const ProgressScreen(), b, state: state));
      expect(find.text('Tes pièges'), findsNothing); // no mistakes yet
      for (var i = 0; i < 3; i++) {
        state.recordAnswer(bank.first, false);
      }
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
      expect(find.text('Tes pièges'), findsOneWidget);
      expect(find.textContaining('Ratée 3 fois'), findsOneWidget);
      expect(find.text('Revoir mes erreurs'), findsOneWidget);
    });

    testWidgets('tapping a sign opens it full screen (${b.name})', (t) async {
      await t.pumpWidget(
        wrap(
          const Center(child: QuestionImage('assets/images/rules1-10.png')),
          b,
        ),
      );
      await t.tap(find.byType(QuestionImage));
      await t.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });

    test('settings version matches pubspec', () {
      final pub = File('pubspec.yaml').readAsStringSync();
      expect(pub, contains('version: $appVersion\n'));
    });

    testWidgets('quiz screen lays out and reacts (${b.name})', (t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrap(const QuizScreen(mode: QuizMode.practice), b));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      expect(find.byType(Feu), findsOneWidget);
    });
  }

  testWidgets('intro lights the lamps then reveals the app', (t) async {
    await t.pumpWidget(
      wrap(const IntroGate(child: Text('APP')), Brightness.light),
    );
    expect(find.text('Green Light'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 400)); // red
    await t.pump(const Duration(milliseconds: 400)); // yellow
    await t.pump(const Duration(milliseconds: 500)); // green + title
    expect(t.takeException(), isNull);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('Green Light'), findsNothing);
    expect(find.text('APP'), findsOneWidget);
  });

  testWidgets('About button opens the about page', (t) async {
    await t.pumpWidget(wrap(const SettingsScreen(), Brightness.light));
    expect(find.text('Yannik KADJIE'), findsNothing);
    await t.ensureVisible(find.text('À propos'));
    await t.pump();
    await t.tap(find.text('À propos'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500)); // page transition
    await t.scrollUntilVisible(
      find.text('Yannik KADJIE'),
      200,
      scrollable: find.descendant(
        of: find.byType(AboutScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Yannik KADJIE'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Licences'),
      200,
      scrollable: find.descendant(
        of: find.byType(AboutScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Licences'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a still player gets one silent teasing wave per session', (
    t,
  ) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      wrap(const QuizScreen(mode: QuizMode.practice), Brightness.light),
    );
    final tease = find.byIcon(Icons.campaign_rounded);
    await t.pump(const Duration(seconds: 29));
    expect(tease, findsNothing);
    await t.pump(const Duration(seconds: 2));
    expect(tease, findsOneWidget);
    await t.tap(find.byType(Feu)); // any touch hides it
    await t.pump();
    expect(tease, findsNothing);
    await t.pump(const Duration(seconds: 40));
    expect(tease, findsNothing, reason: 'once per session');
    expect(t.takeException(), isNull);
  });

  testWidgets('leaving the app pauses the time-attack chrono', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      wrap(const QuizScreen(mode: QuizMode.timed), Brightness.light),
    );
    await t.pump(const Duration(seconds: 3));
    final chrono = find.textContaining(RegExp(r'^\d+s$'));
    String read() => (t.widget(chrono) as Text).data!;
    for (final st in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    final before = read();
    await t.pump(const Duration(seconds: 20));
    expect(read(), before, reason: 'chrono waits while the app is away');
    for (final st in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await t.pump(const Duration(seconds: 2));
    expect(read(), isNot(before), reason: 'and runs again on return');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox()); // dispose the running chrono
  });
}
