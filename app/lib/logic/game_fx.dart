import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/progress_store.dart';
import 'sound_service.dart';

/// Kinds of haptic feedback, from the softest to the strongest.
enum Buzz { selection, light, medium, heavy, vibrate }

/// One haptic pulse: wait [delayMs] after the previous pulse, then [buzz].
typedef Pulse = (int delayMs, Buzz buzz);

/// One step of a scheduled sequence: at [atMs], play [sfx] and [haptic].
typedef FxStep = ({int atMs, Sfx sfx, List<Pulse> haptic});

/// Vibration patterns of every game event.
abstract final class Haptics {
  static const List<Pulse> correct = [(0, Buzz.light)];
  static const List<Pulse> wrong = [(0, Buzz.heavy), (110, Buzz.heavy)];

  /// Long rumble when a life is lost.
  static const List<Pulse> lifeLost = [
    (0, Buzz.vibrate),
    (70, Buzz.heavy),
    (70, Buzz.heavy),
    (70, Buzz.heavy),
    (70, Buzz.heavy),
    (90, Buzz.medium),
  ];

  /// Same rhythm as the fanfare: ta-ta-ta TAAA ... TAAA.
  static const List<Pulse> celebration = [
    (0, Buzz.medium),
    (130, Buzz.medium),
    (130, Buzz.medium),
    (140, Buzz.heavy),
    (260, Buzz.medium),
    (160, Buzz.heavy),
  ];

  static const List<Pulse> levelUp = [(0, Buzz.light), (100, Buzz.medium)];

  /// In rhythm with the "beep-beep" of the horn.
  static const List<Pulse> badge = [(0, Buzz.medium), (200, Buzz.medium)];

  static const List<Pulse> none = [];

  /// Tap that gets stronger as the combo grows.
  static List<Pulse> combo(int step) {
    if (step <= 0) return correct;
    if (step <= 2) return const [(0, Buzz.medium)];
    if (step <= 5) return const [(0, Buzz.heavy)];
    return const [(0, Buzz.heavy), (60, Buzz.light)];
  }

  /// One tap per second during the final countdown, stronger at the end.
  static List<Pulse> countdown(int secondsLeft) => [
    (0, secondsLeft <= 3 ? Buzz.medium : Buzz.light),
  ];
}

/// Sounds and vibrations of the game, one method per event.
/// Each half is a no-op when disabled in the settings (or unavailable).
class GameFx {
  /// Seconds left in time attack when the countdown ticks start.
  static const countdownFrom = 10;

  final Settings settings;
  final SoundService? sounds; // null in tests: silent
  final Future<void> Function(Buzz) _buzz;
  final bool hapticsSupported;

  GameFx({
    required this.settings,
    this.sounds,
    Future<void> Function(Buzz)? buzz,
    this.hapticsSupported = !kIsWeb,
  }) : _buzz = buzz ?? _platformBuzz;

  static Future<void> _platformBuzz(Buzz b) => switch (b) {
    Buzz.selection => HapticFeedback.selectionClick(),
    Buzz.light => HapticFeedback.lightImpact(),
    Buzz.medium => HapticFeedback.mediumImpact(),
    Buzz.heavy => HapticFeedback.heavyImpact(),
    Buzz.vibrate => HapticFeedback.vibrate(),
  };

  /// Pitch step of the "correct" chime: combos of 3 and more rise one note
  /// per consecutive correct answer, up to [kComboSteps] notes.
  static int comboStep(int combo) => (combo - 2).clamp(0, kComboSteps - 1);

  /// What plays at the end of an activity. Steps are spaced so the sounds
  /// follow each other instead of overlapping.
  static List<FxStep> endSequence({
    required bool examPassed,
    required bool levelUp,
    required bool badge,
  }) {
    final steps = <FxStep>[
      examPassed
          ? (atMs: 0, sfx: Sfx.fanfare, haptic: Haptics.celebration)
          : (atMs: 0, sfx: Sfx.jingle, haptic: Haptics.none),
    ];
    var at = examPassed ? 1500 : 850;
    if (levelUp) {
      steps.add((atMs: at, sfx: Sfx.levelUp, haptic: Haptics.levelUp));
      at += 750;
    }
    if (badge) steps.add((atMs: at, sfx: Sfx.horn, haptic: Haptics.badge));
    return steps;
  }

  // ----------------------------------------------------------------- events

  void gameStart() => _play(Sfx.turnSignal);

  void correct(int combo) {
    final step = comboStep(combo);
    _play(Sfx.correct, variant: step);
    _vibrate(Haptics.combo(step));
  }

  void wrong() {
    _play(Sfx.wrong);
    _vibrate(Haptics.wrong);
  }

  void lifeLost() {
    _play(Sfx.heartBreak);
    _vibrate(Haptics.lifeLost);
  }

  /// Called every second of time attack; only the last seconds tick.
  void countdown(int secondsLeft) {
    if (secondsLeft <= 0 || secondsLeft > countdownFrom) return;
    _play(secondsLeft <= 3 ? Sfx.tickFast : Sfx.tick);
    _vibrate(Haptics.countdown(secondsLeft));
  }

  void flip() => _play(Sfx.whoosh);

  /// Flashcard self-assessment ("I knew it" / "I didn't know").
  void recall(bool known) =>
      _vibrate(known ? Haptics.correct : const [(0, Buzz.heavy)]);

  void activityEnd({
    required bool examPassed,
    required bool levelUp,
    required bool badge,
  }) {
    for (final s in endSequence(
      examPassed: examPassed,
      levelUp: levelUp,
      badge: badge,
    )) {
      void run() {
        _play(s.sfx);
        _vibrate(s.haptic);
      }

      if (s.atMs == 0) {
        run();
      } else {
        Future.delayed(Duration(milliseconds: s.atMs), run);
      }
    }
  }

  /// Short preview when a toggle is switched on in the settings.
  void previewSound() => _play(Sfx.correct, variant: comboStep(3));
  void previewHaptics() => _vibrate(Haptics.badge);

  // --------------------------------------------------------------- plumbing

  void _play(Sfx sfx, {int variant = 0}) {
    if (settings.sounds) sounds?.play(sfx, variant: variant);
  }

  void _vibrate(List<Pulse> pattern) {
    if (!settings.haptics || !hapticsSupported || pattern.isEmpty) return;
    unawaited(_runPattern(pattern));
  }

  Future<void> _runPattern(List<Pulse> pattern) async {
    for (final (delay, buzz) in pattern) {
      if (delay > 0) await Future.delayed(Duration(milliseconds: delay));
      if (!settings.haptics) return; // switched off mid-pattern
      await _buzz(buzz);
    }
  }
}
