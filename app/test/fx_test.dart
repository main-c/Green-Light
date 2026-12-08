import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permis_g1/data/progress_store.dart';
import 'package:permis_g1/data/question.dart';
import 'package:permis_g1/logic/app_state.dart';
import 'package:permis_g1/logic/game_fx.dart';
import 'package:permis_g1/logic/profile.dart';
import 'package:permis_g1/logic/quiz_controller.dart';
import 'package:permis_g1/logic/sound_service.dart';
import 'package:permis_g1/ui/screens/settings_screen.dart';

import 'logic_test.dart' show fakeBank;

/// Records sounds instead of playing them (no platform call).
class FakeSounds extends SoundService {
  final played = <String>[];
  @override
  void play(Sfx sfx, {int variant = 0}) => played.add(sfx.path(variant));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t0 = DateTime(2026, 11, 23, 10);

  late FakeSounds sounds;
  late List<Buzz> buzzes;

  AppState app({Settings? settings, Profile? profile}) {
    sounds = FakeSounds();
    buzzes = [];
    return AppState(
      bank: fakeBank(),
      clock: () => t0,
      settings: settings,
      profile: profile,
      sounds: sounds,
      buzz: (b) async => buzzes.add(b),
    );
  }

  String p(Sfx s, [int v = 0]) => s.path(v);

  group('sound assets', () {
    test('every sound file exists and stays small', () {
      var total = 0;
      for (final sfx in Sfx.values) {
        for (var v = 0; v < sfx.variants; v++) {
          final f = File('assets/${sfx.path(v)}');
          expect(f.existsSync(), isTrue, reason: f.path);
          total += f.lengthSync();
        }
      }
      expect(total, lessThan(500 * 1024));
    });
  });

  group('combo', () {
    test('pitch rises one step per answer from combo 3, capped', () {
      expect(
        [for (var c = 1; c <= 12; c++) GameFx.comboStep(c)],
        [0, 0, 1, 2, 3, 4, 5, 6, 7, 7, 7, 7],
      );
      expect(Sfx.correct.path(GameFx.comboStep(99)), 'sounds/correct_7.wav');
    });

    test('vibration never gets weaker as the combo grows', () {
      int strength(List<Pulse> pattern) =>
          pattern.map((e) => e.$2.index).reduce(max) * 10 + pattern.length;
      for (var s = 1; s < kComboSteps; s++) {
        expect(
          strength(Haptics.combo(s)),
          greaterThanOrEqualTo(strength(Haptics.combo(s - 1))),
        );
      }
      expect(Haptics.combo(0), Haptics.correct);
    });
  });

  group('settings', () {
    test('json round trip keeps sounds and haptics', () {
      final s = Settings(lang: Lang.en, haptics: false, sounds: false);
      final back = Settings.fromJson(s.toJson());
      expect(back.lang, Lang.en);
      expect(back.haptics, isFalse);
      expect(back.sounds, isFalse);
    });

    test('older saved settings default sounds to on', () {
      final back = Settings.fromJson({'lang': 'fr', 'haptics': false});
      expect(back.sounds, isTrue);
      expect(back.haptics, isFalse);
    });

    test('disabled sounds and vibrations are no-ops', () {
      final a = app(settings: Settings(sounds: false, haptics: false));
      final quiz = QuizController(a, QuizMode.daily, random: Random(1));
      quiz.select(Lang.fr, 0);
      quiz.next();
      quiz.select(Lang.fr, 1);
      expect(sounds.played, isEmpty);
      expect(buzzes, isEmpty);
    });

    testWidgets('settings screen shows Sons and Vibrations toggles', (t) async {
      final a = app();
      await t.pumpWidget(
        AppScope(
          state: a,
          child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
        ),
      );
      expect(find.text('Sons'), findsOneWidget);
      expect(find.text('Vibrations'), findsOneWidget);
      await t.tap(find.text('Sons'));
      await t.pump();
      expect(a.settings.sounds, isFalse);
      expect(a.settings.haptics, isTrue);
    });

    test('switching a toggle on plays a preview', () {
      final a = app(settings: Settings(sounds: false, haptics: false));
      a.setSounds(true);
      expect(sounds.played, hasLength(1));
      a.setHaptics(true);
      expect(buzzes, [Buzz.medium]);
    });
  });

  group('quiz events', () {
    test('start signal, rising chimes, bonk on a mistake', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.practice, random: Random(2));
      expect(sounds.played, [p(Sfx.turnSignal)]);
      for (var i = 0; i < 4; i++) {
        quiz.select(Lang.fr, 0);
        quiz.next();
      }
      quiz.select(Lang.fr, 1);
      expect(sounds.played.skip(1), [
        p(Sfx.correct, 0),
        p(Sfx.correct, 0),
        p(Sfx.correct, 1),
        p(Sfx.correct, 2),
        p(Sfx.wrong),
      ]);
      expect(buzzes.first, Buzz.light);
    });

    test('survival: losing a life plays the heart break', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.survival, random: Random(3));
      quiz.select(Lang.fr, 2);
      expect(sounds.played.last, p(Sfx.heartBreak));
      expect(buzzes.first, Buzz.vibrate);
    });

    test('time attack ticks once per second in the last 10 seconds', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.timed, random: Random(4));
      sounds.played.clear();
      for (var k = 0; k < QuizController.timedSeconds; k++) {
        quiz.tick();
      }
      expect(sounds.played.where((s) => s == p(Sfx.tick)).length, 7);
      expect(sounds.played.where((s) => s == p(Sfx.tickFast)).length, 3);
      expect(sounds.played.last, p(Sfx.jingle), reason: 'end of game');
      quiz.dispose();
    });

    test('exam gives no answer sound', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.exam, random: Random(5));
      quiz.select(Lang.fr, 1);
      expect(sounds.played, [p(Sfx.turnSignal)]);
    });
  });

  group('end of activity', () {
    test('exam passed, level up and badge play in order', () {
      final seq = GameFx.endSequence(
        examPassed: true,
        levelUp: true,
        badge: true,
      );
      expect(seq.map((s) => s.sfx), [Sfx.fanfare, Sfx.levelUp, Sfx.horn]);
      expect(seq.map((s) => s.atMs), orderedEquals([0, 1500, 2250]));
      expect(seq.first.haptic, Haptics.celebration);
      expect(
        GameFx.endSequence(
          examPassed: false,
          levelUp: false,
          badge: false,
        ).single.sfx,
        Sfx.jingle,
      );
    });

    testWidgets('level up is detected when XP crosses a level', (t) async {
      final a = app(profile: Profile(xp: 95, badges: {'first_step'}));
      a.finishActivity(xp: 10);
      expect(a.profile.level, 2);
      await t.pump(const Duration(seconds: 3));
      expect(sounds.played, [p(Sfx.jingle), p(Sfx.levelUp)]);
    });

    testWidgets('no level up, first badge honks', (t) async {
      final a = app();
      a.finishActivity(xp: 10, session: true);
      await t.pump(const Duration(seconds: 3));
      expect(sounds.played, [p(Sfx.jingle), p(Sfx.horn)]);
      expect(buzzes, Haptics.badge.map((e) => e.$2));
    });
  });
}
