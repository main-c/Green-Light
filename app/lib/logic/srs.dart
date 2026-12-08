/// Leitner spaced-repetition system.
///
/// Box 0 = never seen. Boxes 1..5: each correct answer moves the card up one
/// box and it comes back later; a wrong answer sends it back to box 1.
/// A card in box [masteredBox] is considered memorised.
class Srs {
  static const int masteredBox = 5;

  /// How long to wait before a card in a given box is due again.
  static const Map<int, Duration> intervals = {
    1: Duration(minutes: 5),
    2: Duration(hours: 20),
    3: Duration(days: 2),
    4: Duration(days: 4),
    5: Duration(days: 8),
  };

  /// [scale] shrinks the delays of boxes 2..5 when the exam is close
  /// (see ExamGoal.intervalScale).
  static CardState review(
    CardState card,
    bool correct,
    DateTime now, {
    double scale = 1,
  }) {
    // A correct answer before the card is due proves nothing about long-term
    // memory: it counts in the stats but does not climb a box.
    final early = correct && card.box > 1 && !card.isDue(now);
    final box = !correct
        ? 1
        : early
        ? card.box
        : card.box + 1;
    final cappedBox = box.clamp(1, masteredBox);
    return CardState(
      box: cappedBox,
      due: early
          ? card.due
          : now.add(
              cappedBox == 1 ? intervals[1]! : intervals[cappedBox]! * scale,
            ),
      seen: card.seen + 1,
      correct: card.correct + (correct ? 1 : 0),
      wrong: card.wrong + (correct ? 0 : 1),
      lastWrong: correct ? card.lastWrong : now,
      lastSeen: now,
    );
  }
}

/// Memory state of one question for the user.
class CardState {
  final int box;
  final DateTime? due;
  final int seen;
  final int correct;
  final int wrong;
  final DateTime? lastWrong;
  final DateTime? lastSeen;

  const CardState({
    this.box = 0,
    this.due,
    this.seen = 0,
    this.correct = 0,
    this.wrong = 0,
    this.lastWrong,
    this.lastSeen,
  });

  static const fresh = CardState();

  bool get isNew => box == 0;
  bool get isMastered => box >= Srs.masteredBox;

  /// A card answered wrong at its last review (box 1) is a "mistake" to fix.
  bool get isMistake => box == 1 && wrong > 0;

  bool isDue(DateTime now) => !isNew && (due == null || !due!.isAfter(now));

  Map<String, dynamic> toJson() => {
    'b': box,
    if (due != null) 'd': due!.millisecondsSinceEpoch,
    's': seen,
    'c': correct,
    'w': wrong,
    if (lastWrong != null) 'lw': lastWrong!.millisecondsSinceEpoch,
    if (lastSeen != null) 'ls': lastSeen!.millisecondsSinceEpoch,
  };

  factory CardState.fromJson(Map<String, dynamic> j) {
    DateTime? t(String k) =>
        j[k] == null ? null : DateTime.fromMillisecondsSinceEpoch(j[k] as int);
    return CardState(
      box: j['b'] as int? ?? 0,
      due: t('d'),
      seen: j['s'] as int? ?? 0,
      correct: j['c'] as int? ?? 0,
      wrong: j['w'] as int? ?? 0,
      lastWrong: t('lw'),
      lastSeen: t('ls'),
    );
  }
}
