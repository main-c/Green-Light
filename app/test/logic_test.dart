import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:permis_g1/data/question.dart';
import 'package:permis_g1/logic/app_state.dart';
import 'package:permis_g1/logic/profile.dart';
import 'package:permis_g1/logic/quiz_controller.dart';
import 'package:permis_g1/logic/session_builder.dart';
import 'package:permis_g1/logic/srs.dart';

Question q(String id, Section c, {int correct = 0}) => Question(
  id: id,
  category: c,
  texts: {
    Lang.fr: LocalizedQuestion(
      text: 'Q$id',
      answers: ['a', 'b', 'c', 'd'],
      correct: correct,
    ),
    Lang.en: LocalizedQuestion(
      text: 'Q$id en',
      answers: ['A', 'B', 'C', 'D'],
      correct: correct,
    ),
  },
);

List<Question> fakeBank() => [
  for (var i = 0; i < 30; i++) q('s$i', Section.signs),
  for (var i = 0; i < 30; i++) q('r$i', Section.rules),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t0 = DateTime(2026, 11, 23, 10);

  group('question bank asset', () {
    final bank = parseQuestionBank(
      File('assets/data/questions.json').readAsStringSync(),
    );

    test('180 questions, 60 signs, 120 rules', () {
      expect(bank.length, 180);
      expect(bank.where((q) => q.category == Section.signs).length, 60);
      expect(bank.where((q) => q.category == Section.rules).length, 120);
    });

    test('every question has both languages, a valid answer and its image', () {
      expect(bank.map((q) => q.id).toSet().length, bank.length);
      for (final question in bank) {
        for (final l in Lang.values) {
          expect(question.hasLang(l), isTrue, reason: question.id);
          final lq = question.inLang(l);
          expect(lq.answers.length, greaterThanOrEqualTo(2));
          expect(lq.correct, inInclusiveRange(0, lq.answers.length - 1));
        }
        expect(
          File(question.image!).existsSync(),
          isTrue,
          reason: question.image,
        );
      }
    });
  });

  group('Leitner SRS', () {
    test('correct answers climb boxes, wrong resets to box 1', () {
      var c = CardState.fresh;
      var now = t0;
      for (var i = 1; i <= 5; i++) {
        c = Srs.review(c, true, now);
        expect(c.box, i);
        now = c.due!; // come back when it is due
      }
      expect(c.isMastered, isTrue);
      c = Srs.review(c, true, now);
      expect(c.box, 5, reason: 'capped at mastered box');
      c = Srs.review(c, false, now);
      expect(c.box, 1);
      expect(c.isMistake, isTrue);
      expect(c.seen, 7);
      expect(c.wrong, 1);
    });

    test('answering before the due date does not climb a box', () {
      var c = CardState.fresh;
      for (var i = 0; i < 10; i++) {
        c = Srs.review(c, true, t0.add(Duration(minutes: i * 6)));
      }
      // box 1 -> 2 is allowed after 5 min, then box 2 waits 20 h
      expect(c.box, 2);
      expect(c.correct, 10, reason: 'still counted in the stats');
      expect(c.due, t0.add(const Duration(minutes: 6, hours: 20)));
      c = Srs.review(c, false, t0.add(const Duration(hours: 1)));
      expect(c.box, 1, reason: 'a mistake always sends it back');
    });

    test('due dates follow intervals', () {
      final c = Srs.review(CardState.fresh, true, t0);
      expect(c.isDue(t0), isFalse);
      expect(c.isDue(t0.add(const Duration(minutes: 6))), isTrue);
    });

    test('json round trip', () {
      final c = Srs.review(Srs.review(CardState.fresh, true, t0), false, t0);
      final back = CardState.fromJson(c.toJson());
      expect(back.box, c.box);
      expect(back.due, c.due);
      expect(back.wrong, 1);
      expect(back.lastWrong, t0);
    });
  });

  group('SessionBuilder', () {
    test('daily session: due cards first, then limited new cards', () {
      final bank = fakeBank();
      final cards = <String, CardState>{
        for (var i = 0; i < 5; i++)
          'r$i': Srs.review(CardState.fresh, false, t0),
      };
      final b = SessionBuilder(bank, cards, random: Random(1));
      final later = t0.add(const Duration(hours: 1));
      final s = b.daily(later, size: 15, maxNew: 8);
      expect(s.length, 15);
      for (var i = 0; i < 5; i++) {
        expect(s.any((x) => x.id == 'r$i'), isTrue);
      }
      expect(
        s.where((x) => cards[x.id] == null).length,
        10,
        reason: 'filled with new cards once new budget is used',
      );
    });

    test('daily counts match what the session holds', () {
      final bank = fakeBank();
      final later = t0.add(const Duration(hours: 1));
      expect(SessionBuilder(bank, {}).dailyCounts(later), (due: 0, fresh: 15));
      CardState failed() => Srs.review(CardState.fresh, false, t0);
      final three = {for (var i = 0; i < 3; i++) 'r$i': failed()};
      expect(SessionBuilder(bank, three).dailyCounts(later), (
        due: 3,
        fresh: 12,
      ));
      final twenty = {for (var i = 0; i < 20; i++) 'r$i': failed()};
      expect(SessionBuilder(bank, twenty).dailyCounts(later), (
        due: 15,
        fresh: 0,
      ));
    });

    test('exam has 20 signs + 20 rules, no duplicates', () {
      final e = SessionBuilder(fakeBank(), {}, random: Random(2)).exam();
      expect(e.length, 40);
      expect(e.where((x) => x.category == Section.signs).length, 20);
      expect(e.toSet().length, 40);
    });

    test('mistakes lists only cards failed last time', () {
      final cards = {
        's1': Srs.review(CardState.fresh, false, t0),
        's2': Srs.review(Srs.review(CardState.fresh, false, t0), true, t0),
      };
      final m = SessionBuilder(fakeBank(), cards).mistakes();
      expect(m.map((x) => x.id), ['s1']);
    });
  });

  group('Profile', () {
    test('levels', () {
      final p = Profile();
      expect(p.level, 1);
      p.xp = 100;
      expect(p.level, 2);
      p.xp = 299;
      expect(p.level, 2);
      p.xp = 300;
      expect(p.level, 3);
    });

    test('streak grows on consecutive days and breaks after a gap', () {
      final p = Profile();
      p.markActive(DateTime(2026, 11, 1));
      p.markActive(DateTime(2026, 11, 1, 22));
      expect(p.streak, 1);
      p.markActive(DateTime(2026, 11, 2));
      expect(p.streak, 2);
      expect(p.currentStreak(DateTime(2026, 11, 3)), 2);
      expect(p.currentStreak(DateTime(2026, 11, 4)), 0);
      p.markActive(DateTime(2026, 11, 5));
      expect(p.streak, 1);
    });

    test('exam pass rule: 16/20 in each section', () {
      ExamRecord e(int s, int r) => ExamRecord(
        date: t0,
        signs: s,
        signsTotal: 20,
        rules: r,
        rulesTotal: 20,
      );
      expect(e(16, 16).passed, isTrue);
      expect(e(20, 15).passed, isFalse);
      expect(e(15, 20).passed, isFalse);
    });
  });

  group('QuizController', () {
    AppState app() => AppState(bank: fakeBank(), clock: () => t0);

    test('wrong answer in daily session is asked again, scored once', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.daily, random: Random(3));
      final first = quiz.current;
      final len = quiz.queue.length;
      quiz.select(Lang.fr, 1); // wrong (correct is 0)
      expect(quiz.lastCorrect, isFalse);
      expect(quiz.queue.length, len + 1);
      expect(a.cardOf(first).box, 1);
      // answer everything correctly until the end
      while (!quiz.finished) {
        quiz.next();
        if (quiz.finished) break;
        quiz.select(Lang.fr, 0);
      }
      expect(quiz.records.length, len, reason: 'each question scored once');
      expect(a.cardOf(first).box, 1, reason: 'retry does not change SRS');
      expect(quiz.summary!.correct, len - 1);
      expect(a.profile.sessionsDone, 1);
      expect(a.profile.badges, contains('first_step'));
    });

    test('exam gives no feedback and computes section scores', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.exam, random: Random(4));
      var i = 0;
      while (!quiz.finished) {
        // miss 3 signs and 5 rules
        final c = quiz.current.category;
        final miss =
            (c == Section.signs && i < 3) ||
            (c == Section.rules && i >= 20 && i < 25);
        quiz.select(Lang.en, miss ? 2 : 0);
        quiz.next();
        i++;
      }
      final e = quiz.summary!.exam!;
      expect(e.signs, 17);
      expect(e.rules, 15);
      expect(e.passed, isFalse);
      expect(a.profile.exams.length, 1);
    });

    test('survival ends after 3 mistakes', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.survival, random: Random(5));
      quiz.select(Lang.fr, 0);
      quiz.next();
      for (var k = 0; k < 3; k++) {
        quiz.select(Lang.fr, 3);
        quiz.next();
      }
      expect(quiz.finished, isTrue);
      expect(quiz.summary!.correct, 1);
      expect(a.profile.bestSurvival, 1);
    });

    test('timed mode ends when time runs out', () {
      final a = app();
      final quiz = QuizController(a, QuizMode.timed, random: Random(6));
      quiz.select(Lang.fr, 0);
      quiz.next();
      for (var k = 0; k < QuizController.timedSeconds; k++) {
        quiz.tick();
      }
      expect(quiz.finished, isTrue);
      expect(a.profile.bestTimed, 1);
      quiz.dispose();
    });

    test('"all of the above" answers always come last', () {
      final q = Question(
        id: 'x',
        category: Section.rules,
        texts: {
          Lang.fr: const LocalizedQuestion(
            text: 'Q',
            answers: ['Toutes les réponses', 'a', 'b', 'c'],
            correct: 0,
          ),
          Lang.en: const LocalizedQuestion(
            text: 'Q',
            answers: ['a', 'All of the answers are correct', 'b', 'c'],
            correct: 1,
          ),
        },
      );
      for (var seed = 0; seed < 20; seed++) {
        final quiz = QuizController(
          AppState(bank: [q], clock: () => t0),
          QuizMode.exam,
          random: Random(seed),
        );
        expect(quiz.answersFor(Lang.fr).last.$1, 0);
        expect(quiz.answersFor(Lang.en).last.$1, 1);
      }
    });

    test('answers are shuffled but keep the right one', () {
      final quiz = QuizController(app(), QuizMode.daily, random: Random(7));
      final shown = quiz.answersFor(Lang.fr);
      expect(shown.length, 4);
      final correct = shown.where((e) => quiz.isCorrectChoice(Lang.fr, e.$1));
      expect(correct.single.$2, 'a');
    });
  });

  group('Progress story', () {
    test('today log, session steps and tomorrow rendezvous', () {
      var t = t0;
      final a = AppState(bank: fakeBank(), clock: () => t);
      final q = a.bank.first;
      expect(a.playedToday, isFalse);
      expect(a.recordAnswer(q, true), 1); // new -> step 1
      expect(a.recordAnswer(q, true), 1); // step 1 always climbs -> 2
      expect(a.recordAnswer(q, true), 0); // step 2 not due yet: no climb
      expect(a.profile.dayClimbed, 2);
      expect(a.profile.dayDiscovered, 1);
      expect(a.inProgressCount(), 1);
      expect(a.readinessGainToday, greaterThan(0));
      expect(a.dueTomorrow, 1, reason: 'step 2 comes back in 20 h');
      // due in 20 h, then 2 + 4 days of steps 3 and 4
      expect(a.daysToFirstMastery, 7);
      expect(a.goalDoneToday, isFalse);
      a.finishActivity(session: true);
      expect(a.goalDoneToday, isTrue);
      // a new day starts a fresh log
      t = t0.add(const Duration(days: 1));
      expect(a.playedToday, isFalse);
      expect(a.recordAnswer(q, false), -1); // back to step 1
      expect(a.profile.dayClimbed, 0);
      expect(a.goalDoneToday, isFalse);
    });

    test('quiz summary counts climbed and dropped questions', () {
      final a = AppState(bank: fakeBank(), clock: () => t0);
      final quiz = QuizController(a, QuizMode.daily, random: Random(3));
      final before = quiz.readinessBefore;
      while (!quiz.finished) {
        quiz.select(Lang.fr, 0);
        quiz.next();
      }
      expect(quiz.summary!.climbed, quiz.summary!.total);
      expect(quiz.summary!.dropped, 0);
      expect(quiz.summary!.readinessBefore, before);
      expect(a.readiness, greaterThan(before));
    });
  });
}
