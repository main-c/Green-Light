import 'package:flutter_test/flutter_test.dart';
import 'package:permis_g1/data/question.dart';
import 'package:permis_g1/logic/exam_goal.dart';
import 'package:permis_g1/logic/reminders.dart';
import 'package:permis_g1/logic/profile.dart';
import 'package:permis_g1/logic/srs.dart';

void main() {
  final now = DateTime(2026, 12, 4, 10); // Friday morning

  group('ExamGoal', () {
    test('days left counts calendar days', () {
      expect(ExamGoal.daysLeft(DateTime(2026, 12, 4), now), 0);
      expect(ExamGoal.daysLeft(DateTime(2026, 12, 14), now), 10);
      expect(ExamGoal.daysLeft(DateTime(2026, 12, 1), now), -3);
    });

    test('delays shrink only when the exam is close', () {
      expect(ExamGoal.intervalScale(null, now), 1);
      expect(ExamGoal.intervalScale(DateTime(2027, 2, 1), now), 1);
      expect(ExamGoal.intervalScale(DateTime(2026, 12, 9), now), 5 / 15);
      expect(
        ExamGoal.intervalScale(DateTime(2026, 12, 1), now),
        1,
        reason: 'past exam',
      );
    });

    test('a close exam still lets a question be mastered in time', () {
      final exam = DateTime(2026, 12, 11); // 7 days left
      var c = CardState.fresh;
      var t = now;
      while (!c.isMastered) {
        c = Srs.review(c, true, t, scale: ExamGoal.intervalScale(exam, t));
        t = c.due!;
      }
      expect(t.isBefore(exam.add(const Duration(days: 1))), isTrue);
    });

    test('pace', () {
      expect(
        ExamGoal.pace(ready: true, unmastered: 0, daysLeft: 3),
        Pace.ready,
      );
      expect(
        ExamGoal.pace(ready: false, unmastered: 80, daysLeft: 20),
        Pace.ahead,
      );
      expect(
        ExamGoal.pace(ready: false, unmastered: 120, daysLeft: 10),
        Pace.onTrack,
      );
      expect(
        ExamGoal.pace(ready: false, unmastered: 180, daysLeft: 5),
        Pace.late,
      );
    });
  });

  group('planReminders', () {
    List<Reminder> plan({
      String? last,
      int streak = 0,
      DateTime? exam,
      bool ready = false,
      DateTime? at,
      List<DateTime> dues = const [],
    }) => planReminders(
      dueDates: dues,
      now: at ?? now,
      lang: Lang.fr,
      hour: 19,
      lastActiveDay: last,
      streak: streak,
      exam: exam,
      unmastered: 120,
      ready: ready,
    );

    test('one reminder a day at the chosen hour, skipped once played', () {
      final r = plan(last: '2026-12-03', streak: 4);
      // 7 days ahead, minus 2 dropped by anti-spam (5 and 7 days away)
      expect(r.length, 5);
      expect(r.first.when, DateTime(2026, 12, 4, 19));
      expect(r.first.body, contains('série de 4 jours'));
      final played = plan(last: '2026-12-04', streak: 5);
      expect(
        played.first.when,
        DateTime(2026, 12, 5, 19),
        reason: 'no reminder today: already played',
      );
    });

    test('teases about the exam when not ready', () {
      final r = plan(last: '2026-12-03', exam: DateTime(2026, 12, 20));
      expect(r.first.body, anyOf(contains('16'), contains('120')));
      final ready = plan(
        last: '2026-12-03',
        exam: DateTime(2026, 12, 20),
        ready: true,
      );
      expect(ready.first.body, contains('preuve'));
    });

    test('kind on the eve and the morning of the exam, silent after', () {
      final r = plan(last: '2026-12-04', exam: DateTime(2026, 12, 7));
      expect(r.map((e) => e.when), [
        DateTime(2026, 12, 5, 19),
        DateTime(2026, 12, 6, 19),
        DateTime(2026, 12, 7, 8),
      ]);
      expect(r[1].body, contains('demain'));
      expect(r[2].body, contains('grand jour'));
    });

    test('slows down after 4 days away', () {
      final r = plan(last: '2026-11-28'); // 6 days away today
      final absences = r.map(
        (e) => e.when.difference(DateTime(2026, 11, 28)).inDays,
      );
      expect(
        absences,
        everyElement(predicate<int>((a) => a <= 4 || a % 3 == 0)),
      );
      expect(r.first.body, contains('rouiller'));
    });

    test('nothing for a past hour today', () {
      final r = plan(last: '2026-12-03', at: DateTime(2026, 12, 4, 20));
      expect(r.first.when, DateTime(2026, 12, 5, 19));
    });
  });

  test('regular players get a concrete rendezvous with their due reviews', () {
    final r = planReminders(
      now: now,
      lang: Lang.fr,
      hour: 19,
      lastActiveDay: Profile.dayKey(now),
      streak: 2,
      exam: null,
      unmastered: 120,
      ready: false,
      dueDates: [
        now.add(const Duration(hours: 20)),
        now.add(const Duration(hours: 22)),
      ],
    );
    expect(r.first.body, startsWith('2 questions sont prêtes à monter'));
  });
}
