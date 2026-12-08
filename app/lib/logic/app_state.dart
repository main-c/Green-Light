import 'package:flutter/widgets.dart';

import '../data/progress_store.dart';
import '../data/question.dart';
import 'badges.dart';
import 'exam_goal.dart';
import 'reminder_service.dart';
import 'reminders.dart';
import 'game_fx.dart';
import 'profile.dart';
import 'session_builder.dart';
import 'sound_service.dart';
import 'srs.dart';

/// Single source of truth for the app: question bank, memory state,
/// gamification profile and settings.
class AppState extends ChangeNotifier {
  final List<Question> bank;
  final Map<String, CardState> cards;
  final Profile profile;
  final Settings settings;
  final ProgressStore? _store; // null in tests
  final DateTime Function() clock;

  /// Sound effects and vibrations (silent when [sounds] is null, in tests).
  final GameFx fx;

  /// Daily reminders (null on the web and in tests).
  final ReminderService? reminders;

  AppState({
    required List<Question> bank,
    Map<String, CardState>? cards,
    Profile? profile,
    Settings? settings,
    ProgressStore? store,
    DateTime Function()? clock,
    SoundService? sounds,
    Future<void> Function(Buzz)? buzz,
    ReminderService? reminders,
  }) : this._(
         bank: bank,
         cards: cards ?? {},
         profile: profile ?? Profile(),
         settings: settings ?? Settings(),
         store: store,
         clock: clock ?? DateTime.now,
         sounds: sounds,
         buzz: buzz,
         reminders: reminders,
       );

  AppState._({
    required this.bank,
    required this.cards,
    required this.profile,
    required this.settings,
    required this._store,
    required this.clock,
    required SoundService? sounds,
    required Future<void> Function(Buzz)? buzz,
    required this.reminders,
  }) : fx = GameFx(settings: settings, sounds: sounds, buzz: buzz);

  DateTime get now => clock();
  Lang get lang => settings.lang;

  SessionBuilder get builder => SessionBuilder(bank, cards);

  CardState cardOf(Question q) => cards[q.id] ?? CardState.fresh;

  Iterable<Question> inCategory(Section c) =>
      bank.where((q) => q.category == c);

  int masteredCount([Section? c]) => (c == null ? bank : inCategory(c))
      .where((q) => cardOf(q).isMastered)
      .length;

  int totalCount([Section? c]) =>
      c == null ? bank.length : inCategory(c).length;

  int get mistakesCount => bank.where((q) => cardOf(q).isMistake).length;

  /// Memorisation score 0..1: partial credit for each Leitner box.
  double masteryScore([Section? c]) {
    final qs = c == null ? bank : inCategory(c).toList();
    if (qs.isEmpty) return 0;
    final sum = qs.fold<int>(0, (a, q) => a + cardOf(q).box);
    return sum / (qs.length * Srs.masteredBox);
  }

  /// "Ready for the G1" score 0..100: 75 % memorisation, 25 % exam results.
  int get readiness {
    final recent = profile.exams.reversed.take(3).toList();
    final examScore = recent.isEmpty
        ? 0.0
        : recent.where((e) => e.passed).length / 3;
    return ((0.75 * masteryScore() + 0.25 * examScore) * 100).round();
  }

  bool get isReady =>
      masteredCount() == totalCount() && profile.examPassStreak >= 3;

  // ------------------------------------------------------------ exam goal

  int? get examDaysLeft => settings.examDate == null
      ? null
      : ExamGoal.daysLeft(settings.examDate!, now);

  int get unmasteredCount => totalCount() - masteredCount();

  Pace? get pace {
    final left = examDaysLeft;
    if (left == null || left < 0) return null;
    return ExamGoal.pace(
      ready: isReady,
      unmastered: unmasteredCount,
      daysLeft: left,
    );
  }

  void setExamDate(DateTime? date) {
    settings
      ..examDate = date
      ..examDateAsked = true;
    _saveSettingsAndNotify();
  }

  /// "I don't know yet" on the first-launch question.
  void markExamDateAsked() {
    settings.examDateAsked = true;
    _saveSettingsAndNotify();
  }

  /// Turning reminders on asks the system permission; refused = stays off.
  Future<void> setReminders(bool on) async {
    settings.reminders = on && (await reminders?.requestPermission() ?? on);
    _saveSettingsAndNotify();
  }

  void setReminderHour(int hour) {
    settings.reminderHour = hour;
    _saveSettingsAndNotify();
  }

  void _saveSettingsAndNotify() {
    _store?.saveSettings(settings);
    notifyListeners();
    rescheduleReminders();
  }

  /// Id of the "your session is waiting" notification (daily ones use 0..6).
  static const sessionReminderId = 99;

  void remindUnfinishedSession(String body) {
    if (!settings.reminders) return;
    reminders?.scheduleOne(
      Reminder(sessionReminderId, now.add(const Duration(minutes: 15)), body),
    );
  }

  void cancelSessionReminder() => reminders?.cancel(sessionReminderId);

  /// Recomputes the next days of reminders from the current state.
  Future<void> rescheduleReminders() async {
    final r = reminders;
    if (r == null) return;
    await r.schedule(
      settings.reminders
          ? planReminders(
              now: now,
              lang: lang,
              hour: settings.reminderHour,
              lastActiveDay: profile.lastActiveDay,
              streak: profile.streak,
              exam: settings.examDate,
              unmastered: unmasteredCount,
              ready: isReady,
            )
          : const [],
    );
  }

  // ---------------------------------------------------------------- answers

  /// Records an answer in the memory system. Returns nothing; XP is given
  /// separately by the quiz so each mode can apply its own bonuses.
  void recordAnswer(Question q, bool correct) {
    cards[q.id] = Srs.review(
      cardOf(q),
      correct,
      now,
      scale: ExamGoal.intervalScale(settings.examDate, now),
    );
    profile.answered++;
    if (correct) profile.answeredCorrect++;
    _save();
    notifyListeners();
  }

  /// Call at the end of any activity. Returns badges unlocked by it.
  List<BadgeDef> finishActivity({
    int xp = 0,
    int combo = 0,
    int? survivalScore,
    int? timedScore,
    ExamRecord? exam,
    bool session = false,
    bool flashcards = false,
  }) {
    final levelBefore = profile.level;
    profile.xp += xp;
    profile.markActive(now);
    if (combo > profile.bestCombo) profile.bestCombo = combo;
    if (survivalScore != null && survivalScore > profile.bestSurvival) {
      profile.bestSurvival = survivalScore;
    }
    if (timedScore != null && timedScore > profile.bestTimed) {
      profile.bestTimed = timedScore;
    }
    if (exam != null) profile.exams.add(exam);
    if (session) profile.sessionsDone++;
    if (flashcards) profile.flashcardsDone++;
    final unlocked = _checkBadges();
    _save();
    notifyListeners();
    fx.activityEnd(
      examPassed: exam?.passed ?? false,
      levelUp: profile.level > levelBefore,
      badge: unlocked.isNotEmpty,
    );
    rescheduleReminders(); // played today: today's reminder goes away
    return unlocked;
  }

  BadgeContext get badgeContext => BadgeContext(
    profile: profile,
    masteredSigns: masteredCount(Section.signs),
    totalSigns: totalCount(Section.signs),
    masteredRules: masteredCount(Section.rules),
    totalRules: totalCount(Section.rules),
    streak: profile.currentStreak(now),
  );

  List<BadgeDef> _checkBadges() {
    final ctx = badgeContext;
    final unlocked = <BadgeDef>[];
    for (final b in allBadges) {
      if (!profile.badges.contains(b.id) && b.unlocked(ctx)) {
        profile.badges.add(b.id);
        unlocked.add(b);
      }
    }
    return unlocked;
  }

  // --------------------------------------------------------------- settings

  void setLang(Lang l) {
    settings.lang = l;
    _saveSettingsAndNotify(); // reminders are written in the chosen language
  }

  void setHaptics(bool v) {
    settings.haptics = v;
    _store?.saveSettings(settings);
    notifyListeners();
    if (v) fx.previewHaptics();
  }

  void setSounds(bool v) {
    settings.sounds = v;
    _store?.saveSettings(settings);
    notifyListeners();
    if (v) fx.previewSound();
  }

  Future<void> resetProgress() async {
    cards.clear();
    final fresh = Profile();
    profile
      ..xp = fresh.xp
      ..streak = 0
      ..lastActiveDay = null
      ..answered = 0
      ..answeredCorrect = 0
      ..bestCombo = 0
      ..bestSurvival = 0
      ..bestTimed = 0
      ..sessionsDone = 0
      ..flashcardsDone = 0
      ..exams.clear()
      ..badges.clear();
    await _store?.resetProgress();
    notifyListeners();
  }

  void _save() {
    _store?.saveCards(cards);
    _store?.saveProfile(profile);
  }
}

/// Gives widgets access to [AppState] and rebuilds them when it changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Access without subscribing to rebuilds (for callbacks).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
