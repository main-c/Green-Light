import '../data/question.dart';
import 'srs.dart';

/// "The road to the G1": the bank cut into a fixed path of stages, so the
/// player sees daily progress long before anything is mastered.
/// A stage is done when each question was answered right once, gold when
/// all its questions are mastered. Derived from card states: nothing stored.
class RouteStage {
  final int index; // 0-based
  final Section category;
  final List<Question> questions;
  const RouteStage(this.index, this.category, this.questions);
}

class G1Route {
  static const stageSize = 15;

  final List<RouteStage> stages;
  G1Route._(this.stages);

  /// Signs and rules alternate in the ratio of the bank (1 sign stage for
  /// 2 rule stages with 60/120), in bank order so stages never reshuffle.
  factory G1Route(List<Question> bank) {
    List<List<Question>> chunks(Section c) {
      final qs = bank.where((q) => q.category == c).toList();
      return [
        for (var i = 0; i < qs.length; i += stageSize)
          qs.sublist(i, (i + stageSize).clamp(0, qs.length)),
      ];
    }

    final signs = chunks(Section.signs), rules = chunks(Section.rules);
    final stages = <RouteStage>[];
    var s = 0, r = 0;
    while (s < signs.length || r < rules.length) {
      // pick the section that is furthest behind its share of the road
      final signTurn =
          r >= rules.length ||
          (s < signs.length && s * rules.length <= r * signs.length);
      if (signTurn) {
        stages.add(RouteStage(stages.length, Section.signs, signs[s++]));
      } else {
        stages.add(RouteStage(stages.length, Section.rules, rules[r++]));
      }
    }
    return G1Route._(stages);
  }

  static bool answeredRight(CardState c) => c.correct > 0;

  /// Questions of [stage] answered right at least once.
  int doneIn(RouteStage stage, CardState Function(Question) cardOf) =>
      stage.questions.where((q) => answeredRight(cardOf(q))).length;

  int masteredIn(RouteStage stage, CardState Function(Question) cardOf) =>
      stage.questions.where((q) => cardOf(q).isMastered).length;

  bool isDone(RouteStage st, CardState Function(Question) cardOf) =>
      doneIn(st, cardOf) == st.questions.length;

  bool isGold(RouteStage st, CardState Function(Question) cardOf) =>
      masteredIn(st, cardOf) == st.questions.length;

  int doneCount(CardState Function(Question) cardOf) =>
      stages.where((st) => isDone(st, cardOf)).length;

  /// First stage not done yet; null once the whole road is done.
  RouteStage? current(CardState Function(Question) cardOf) {
    for (final st in stages) {
      if (!isDone(st, cardOf)) return st;
    }
    return null;
  }

  /// Position of each question on the road, to serve new ones in order.
  late final Map<String, int> order = {
    for (final st in stages)
      for (final (i, q) in st.questions.indexed) q.id: st.index * stageSize + i,
  };
}
