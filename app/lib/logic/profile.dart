/// Result of one mock exam.
class ExamRecord {
  final DateTime date;
  final int signs;
  final int signsTotal;
  final int rules;
  final int rulesTotal;

  const ExamRecord({
    required this.date,
    required this.signs,
    required this.signsTotal,
    required this.rules,
    required this.rulesTotal,
  });

  /// Real G1 rule: at least 80 % (16/20) in EACH section.
  static bool sectionPassed(int score, int total) =>
      total > 0 && score * 5 >= total * 4;

  bool get signsPassed => sectionPassed(signs, signsTotal);
  bool get rulesPassed => sectionPassed(rules, rulesTotal);
  bool get passed => signsPassed && rulesPassed;
  bool get perfect => signs == signsTotal && rules == rulesTotal;

  Map<String, dynamic> toJson() => {
    'd': date.millisecondsSinceEpoch,
    's': signs,
    'st': signsTotal,
    'r': rules,
    'rt': rulesTotal,
  };

  factory ExamRecord.fromJson(Map<String, dynamic> j) => ExamRecord(
    date: DateTime.fromMillisecondsSinceEpoch(j['d'] as int),
    signs: j['s'] as int,
    signsTotal: j['st'] as int,
    rules: j['r'] as int,
    rulesTotal: j['rt'] as int,
  );
}

/// Gamification state: XP, streak, records, badges.
class Profile {
  int xp;
  int streak;
  String? lastActiveDay; // yyyy-mm-dd
  int answered;
  int answeredCorrect;
  int bestCombo;
  int bestSurvival;
  int bestTimed;
  int sessionsDone;
  int flashcardsDone;
  final List<ExamRecord> exams;
  final Set<String> badges;

  // ---- Today's log, for the end-of-session report (reset each new day).
  String? day; // yyyy-mm-dd the fields below belong to
  int dayStartReadiness; // readiness when the day's first answer was given
  int dayClimbed; // answers that moved a question up a step
  int dayDiscovered; // questions seen for the first time
  bool dayGoal; // a daily/practice session was finished

  Profile({
    this.day,
    this.dayStartReadiness = 0,
    this.dayClimbed = 0,
    this.dayDiscovered = 0,
    this.dayGoal = false,
    this.xp = 0,
    this.streak = 0,
    this.lastActiveDay,
    this.answered = 0,
    this.answeredCorrect = 0,
    this.bestCombo = 0,
    this.bestSurvival = 0,
    this.bestTimed = 0,
    this.sessionsDone = 0,
    this.flashcardsDone = 0,
    List<ExamRecord>? exams,
    Set<String>? badges,
  }) : exams = exams ?? [],
       badges = badges ?? {};

  // ---- Levels: level L starts at 50*L*(L-1) XP (0, 100, 300, 600, ...).
  static int xpForLevel(int level) => 50 * level * (level - 1);

  int get level {
    var l = 1;
    while (xp >= xpForLevel(l + 1)) {
      l++;
    }
    return l;
  }

  /// Progress (0..1) inside the current level.
  double get levelProgress {
    final start = xpForLevel(level), end = xpForLevel(level + 1);
    return (xp - start) / (end - start);
  }

  int get xpToNextLevel => xpForLevel(level + 1) - xp;

  // ---- Streak of consecutive active days.
  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void markActive(DateTime now) {
    final today = dayKey(now);
    if (lastActiveDay == today) return;
    final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));
    streak = lastActiveDay == yesterday ? streak + 1 : 1;
    lastActiveDay = today;
  }

  /// Streak as displayed: broken if the user skipped yesterday.
  int currentStreak(DateTime now) {
    if (lastActiveDay == null) return 0;
    final today = dayKey(now);
    final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));
    return (lastActiveDay == today || lastActiveDay == yesterday) ? streak : 0;
  }

  bool activeToday(DateTime now) => lastActiveDay == dayKey(now);

  double get accuracy => answered == 0 ? 0 : answeredCorrect / answered;

  /// Number of the most recent exams passed in a row.
  int get examPassStreak {
    var n = 0;
    for (final e in exams.reversed) {
      if (!e.passed) break;
      n++;
    }
    return n;
  }

  Map<String, dynamic> toJson() => {
    'xp': xp,
    'streak': streak,
    'last': lastActiveDay,
    'ans': answered,
    'ok': answeredCorrect,
    'combo': bestCombo,
    'surv': bestSurvival,
    'timed': bestTimed,
    'sess': sessionsDone,
    'flash': flashcardsDone,
    'exams': exams.map((e) => e.toJson()).toList(),
    'badges': badges.toList(),
    'day': day,
    'dayR': dayStartReadiness,
    'dayC': dayClimbed,
    'dayD': dayDiscovered,
    'dayG': dayGoal,
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    xp: j['xp'] as int? ?? 0,
    streak: j['streak'] as int? ?? 0,
    lastActiveDay: j['last'] as String?,
    answered: j['ans'] as int? ?? 0,
    answeredCorrect: j['ok'] as int? ?? 0,
    bestCombo: j['combo'] as int? ?? 0,
    bestSurvival: j['surv'] as int? ?? 0,
    bestTimed: j['timed'] as int? ?? 0,
    sessionsDone: j['sess'] as int? ?? 0,
    flashcardsDone: j['flash'] as int? ?? 0,
    exams: (j['exams'] as List? ?? [])
        .map((e) => ExamRecord.fromJson(e as Map<String, dynamic>))
        .toList(),
    badges: Set<String>.from(j['badges'] as List? ?? []),
    day: j['day'] as String?,
    dayStartReadiness: j['dayR'] as int? ?? 0,
    dayClimbed: j['dayC'] as int? ?? 0,
    dayDiscovered: j['dayD'] as int? ?? 0,
    dayGoal: j['dayG'] as bool? ?? false,
  );
}
