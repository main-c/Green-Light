import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Number of pitch steps of the "correct" chime (one note per combo step).
const kComboSteps = 8;

/// Every sound effect of the app. The WAV files in assets/sounds/ are
/// synthesised by tools/make_sounds.py (no third-party audio).
enum Sfx {
  correct('correct', variants: kComboSteps, voices: 2),
  wrong('wrong'),
  heartBreak('heart_break'),
  tick('tick', voices: 2),
  tickFast('tick_fast'),
  whoosh('whoosh', voices: 2),
  jingle('jingle'),
  fanfare('fanfare'),
  levelUp('level_up'),
  horn('horn'),
  turnSignal('turn_signal');

  final String file;

  /// Number of files (e.g. one chime per combo step: correct_0..7.wav).
  final int variants;

  /// Players kept ready so the sound can overlap itself.
  final int voices;

  const Sfx(this.file, {this.variants = 1, this.voices = 1});

  /// Path relative to assets/ (the audioplayers convention).
  String path([int variant = 0]) => variants == 1
      ? 'sounds/$file.wav'
      : 'sounds/${file}_${variant.clamp(0, variants - 1)}.wav';
}

/// Plays short sound effects with low latency: every file is preloaded in a
/// few players used round-robin, so sounds start instantly and can overlap.
///
/// Construction is free (no platform call): players are only created by
/// [init], so a [SoundService] can be used in unit tests without a device.
class SoundService {
  final Map<String, List<AudioPlayer>> _players = {};
  final Map<String, int> _next = {};

  /// Sound effects mix with the user's music instead of stopping it, and on
  /// iOS the "ambient" category also respects the silent switch.
  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  /// Preloads every sound. Never throws: on failure the app stays silent.
  Future<void> init() async {
    try {
      if (!kIsWeb) await AudioPlayer.global.setAudioContext(_context);
      await Future.wait([
        for (final sfx in Sfx.values)
          for (var v = 0; v < sfx.variants; v++) _load(sfx.path(v), sfx.voices),
      ]);
    } catch (e) {
      debugPrint('SoundService: sounds unavailable ($e)');
    }
  }

  Future<void> _load(String path, int voices) async {
    final players = <AudioPlayer>[];
    for (var i = 0; i < voices; i++) {
      final p = AudioPlayer();
      if (!kIsWeb) {
        await p.setAudioContext(_context);
        await p.setPlayerMode(PlayerMode.lowLatency);
      }
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSource(AssetSource(path));
      players.add(p);
    }
    _players[path] = players;
  }

  /// Fire and forget. Sounds that are not loaded yet are simply skipped.
  void play(Sfx sfx, {int variant = 0}) {
    final path = sfx.path(variant);
    final players = _players[path];
    if (players == null || players.isEmpty) return;
    final i = _next[path] ?? 0;
    _next[path] = (i + 1) % players.length;
    unawaited(_restart(players[i]));
  }

  Future<void> _restart(AudioPlayer p) async {
    try {
      await p.stop(); // rewinds to the start
      await p.resume();
    } catch (e) {
      debugPrint('SoundService: $e');
    }
  }
}
