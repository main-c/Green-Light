import 'dart:math';

/// How the player is doing against their G1 exam date.
enum Pace { ready, ahead, onTrack, late }

/// Rules tied to the exam date the player chose.
abstract final class ExamGoal {
  /// Days a question needs to climb all Leitner boxes (20 h + 2 + 4 + 8 d).
  static const fullCycleDays = 15;

  /// Calendar days from [now] to [exam] (0 = exam today, < 0 = passed).
  static int daysLeft(DateTime exam, DateTime now) => DateTime.utc(
    exam.year,
    exam.month,
    exam.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

  /// Memory delays shrink when the exam is closer than a full cycle, so every
  /// question can still be mastered in time. 1 = normal delays.
  static double intervalScale(DateTime? exam, DateTime now) {
    if (exam == null) return 1;
    final left = daysLeft(exam, now);
    if (left < 0) return 1; // exam passed: back to normal
    return (left / fullCycleDays).clamp(0.05, 1.0);
  }

  /// Questions to master per day to be done by the exam.
  static int perDay(int unmastered, int daysLeft) =>
      (unmastered / max(daysLeft, 1)).ceil();

  static Pace pace({
    required bool ready,
    required int unmastered,
    required int daysLeft,
  }) {
    if (ready) return Pace.ready;
    final n = perDay(unmastered, daysLeft);
    if (n <= 8) return Pace.ahead;
    if (n <= 15) return Pace.onTrack; // one daily session keeps up
    return Pace.late;
  }
}
