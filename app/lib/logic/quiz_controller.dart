import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/question.dart';
import 'app_state.dart';
import 'badges.dart';
import 'profile.dart';

enum QuizMode { daily, practice, exam, survival, timed, mistakes }

class AnswerRecord {
  final Question question;
  final Lang lang;
  final int chosen; // index in the original (unshuffled) answers of [lang]
  final bool correct;
  const AnswerRecord(this.question, this.lang, this.chosen, this.correct);
}

class QuizSummary {
  final QuizMode mode;
  final int correct;
  final int total;
  final int xp;
  final int maxCombo;
  final bool newRecord;
  final List<AnswerRecord> records;
  final List<BadgeDef> badges;
  final ExamRecord? exam;
  final int climbed; // questions that moved up a step
  final int dropped; // questions sent back to step 1
  final int readinessBefore;
  final Set<int> stagesBefore, goldBefore; // road stages done / gold at start

  const QuizSummary({
    this.stagesBefore = const {},
    this.goldBefore = const {},
    this.climbed = 0,
    this.dropped = 0,
    this.readinessBefore = 0,
    required this.mode,
    required this.correct,
    required this.total,
    required this.xp,
    required this.maxCombo,
    required this.newRecord,
    required this.records,
    required this.badges,
    this.exam,
  });

  List<AnswerRecord> get wrong => records.where((r) => !r.correct).toList();
}

/// Runs one quiz, whatever the mode. UI-independent so it can be unit tested.
class QuizController extends ChangeNotifier {
  static const survivalLives = 3;
  static const timedSeconds = 60;
  static const timedPenalty = 3;

  final AppState app;
  final QuizMode mode;
  final Section? category;
  final Random _random;

  final List<Question> queue;
  int index = 0;
  final Set<String> _scored = {};
  final List<AnswerRecord> records = [];

  // state of the current question
  final Map<Lang, List<int>> _orders = {};
  Lang? chosenLang;
  int? chosen; // original index
  bool answered = false;

  int lives = survivalLives;
  int combo = 0;
  int maxCombo = 0;
  int xp = 0;
  int timeLeft = timedSeconds;
  int climbed = 0, dropped = 0;
  final int readinessBefore; // snapshots before the first answer
  final Set<int> stagesBefore, goldBefore;
  bool paused = false; // idle pause: the time-attack chrono stops
  Timer? _timer;
  QuizSummary? summary;

  QuizController(this.app, this.mode, {this.category, Random? random})
    : _random = random ?? Random(),
      queue = _initialQueue(app, mode, category),
      readinessBefore = app.readiness,
      stagesBefore = app.doneStageIds,
      goldBefore = app.goldStageIds {
    if (queue.isEmpty) return;
    app.fx.gameStart();
    if (mode == QuizMode.timed) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
  }

  static List<Question> _initialQueue(
    AppState app,
    QuizMode mode,
    Section? category,
  ) {
    final b = app.builder;
    switch (mode) {
      case QuizMode.daily:
        return b.daily(app.now);
      case QuizMode.practice:
        return b.daily(app.now, size: 20, maxNew: 10, category: category);
      case QuizMode.exam:
        return b.exam();
      case QuizMode.mistakes:
        return b.mistakes();
      case QuizMode.survival:
      case QuizMode.timed:
        return [for (var i = 0; i < 3; i++) b.weighted(category: category)];
    }
  }

  bool get isEmpty => queue.isEmpty;
  bool get isEndless => mode == QuizMode.survival || mode == QuizMode.timed;
  bool get isExam => mode == QuizMode.exam;
  bool get finished => summary != null;
  Question get current => queue[index];

  /// Distinct questions in this quiz (re-asked mistakes are not counted twice).
  int get uniqueTotal => queue.map((q) => q.id).toSet().length;
  int get uniqueDone => _scored.length;
  int get correctCount => records.where((r) => r.correct).length;

  /// Progress 0..1 for the progress bar.
  double get progress {
    if (isEndless) {
      return mode == QuizMode.timed
          ? timeLeft / timedSeconds
          : lives / survivalLives;
    }
    return queue.isEmpty ? 0 : (index + (answered ? 1 : 0)) / queue.length;
  }

  /// Answers in display order for [lang]: (original index, text).
  /// The order is shuffled once per question so position can't be memorised.
  List<(int, String)> answersFor(Lang lang) {
    final lq = current.inLang(lang);
    final order = _orders.putIfAbsent(lang, () {
      final shuffled = List.generate(lq.answers.length, (i) => i)
        ..shuffle(_random);
      bool last(int i) => _catchAll.hasMatch(lq.answers[i]);
      return [...shuffled.where((i) => !last(i)), ...shuffled.where(last)];
    });
    return [for (final i in order) (i, lq.answers[i])];
  }

  /// "All of the above"-style answers only make sense after the others.
  static final _catchAll = RegExp(
    r'^(toutes (les )?réponses|tout ou partie des|all of (the|these))',
    caseSensitive: false,
  );

  bool isCorrectChoice(Lang lang, int original) =>
      current.inLang(lang).correct == original;

  bool get lastCorrect =>
      chosen != null && isCorrectChoice(chosenLang!, chosen!);

  void select(Lang lang, int original) {
    if (finished || (answered && !isExam)) return;
    chosenLang = lang;
    chosen = original;
    if (isExam) {
      answered = true; // no feedback in exam; can still change before "next"
      notifyListeners();
      return;
    }
    answered = true;
    final ok = isCorrectChoice(lang, original);
    _score(ok);
    if (ok) {
      app.fx.correct(combo);
    } else if (mode == QuizMode.survival) {
      app.fx.lifeLost();
    } else {
      app.fx.wrong();
    }
    if (!ok) {
      if (mode == QuizMode.survival) lives--;
      if (mode == QuizMode.timed) timeLeft = max(0, timeLeft - timedPenalty);
      if (mode == QuizMode.daily ||
          mode == QuizMode.practice ||
          mode == QuizMode.mistakes) {
        // ask it again a bit later in the same session
        queue.insert(min(index + 4, queue.length), current);
      }
    }
    notifyListeners();
  }

  void _score(bool ok) {
    final q = current;
    final first = _scored.add(q.id) || isEndless;
    if (ok) {
      combo++;
      maxCombo = max(maxCombo, combo);
      if (!isExam) xp += 10 + min(combo - 1, 5) * 2;
    } else {
      combo = 0;
    }
    if (first) {
      final delta = app.recordAnswer(q, ok);
      if (delta > 0) climbed++;
      if (delta < 0) dropped++;
      records.add(AnswerRecord(q, chosenLang!, chosen!, ok));
    }
  }

  void next() {
    if (finished) return;
    if (isExam) {
      if (!answered) return;
      _score(isCorrectChoice(chosenLang!, chosen!));
    }
    if (mode == QuizMode.survival && lives <= 0) return _finish();
    if (mode == QuizMode.timed && timeLeft <= 0) return _finish();
    index++;
    if (isEndless && index >= queue.length - 1) {
      final recent = queue.reversed.take(10).map((q) => q.id).toSet();
      queue.add(app.builder.weighted(category: category, avoid: recent));
    }
    if (index >= queue.length) return _finish();
    _orders.clear();
    chosen = null;
    chosenLang = null;
    answered = false;
    notifyListeners();
  }

  void tick() {
    if (finished || paused) return;
    timeLeft--;
    if (timeLeft <= 0) {
      timeLeft = 0;
      _finish();
    } else {
      app.fx.countdown(timeLeft);
      notifyListeners();
    }
  }

  /// Stop early (user quits). Progress already recorded is kept.
  void quit() {
    _timer?.cancel();
  }

  void _finish() {
    _timer?.cancel();
    final p = app.profile;
    ExamRecord? exam;
    var bonus = 0;
    var newRecord = false;
    int? survival, timed;
    switch (mode) {
      case QuizMode.exam:
        int score(Section c) =>
            records.where((r) => r.correct && r.question.category == c).length;
        int total(Section c) => queue.where((q) => q.category == c).length;
        exam = ExamRecord(
          date: app.now,
          signs: score(Section.signs),
          signsTotal: total(Section.signs),
          rules: score(Section.rules),
          rulesTotal: total(Section.rules),
        );
        bonus = correctCount * 5 + (exam.passed ? 50 : 0);
      case QuizMode.survival:
        survival = correctCount;
        newRecord = correctCount > p.bestSurvival && correctCount > 0;
      case QuizMode.timed:
        timed = correctCount;
        newRecord = correctCount > p.bestTimed && correctCount > 0;
      case QuizMode.daily:
      case QuizMode.practice:
      case QuizMode.mistakes:
        bonus = 20; // completion bonus
    }
    xp += bonus;
    final badges = app.finishActivity(
      xp: xp,
      combo: maxCombo,
      survivalScore: survival,
      timedScore: timed,
      exam: exam,
      session: mode == QuizMode.daily || mode == QuizMode.practice,
    );
    summary = QuizSummary(
      mode: mode,
      correct: correctCount,
      total: records.length,
      xp: xp,
      maxCombo: maxCombo,
      newRecord: newRecord,
      records: List.unmodifiable(records),
      badges: badges,
      exam: exam,
      climbed: climbed,
      dropped: dropped,
      readinessBefore: readinessBefore,
      stagesBefore: stagesBefore,
      goldBefore: goldBefore,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
