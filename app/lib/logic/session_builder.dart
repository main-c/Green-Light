import 'dart:math';

import '../data/question.dart';
import 'srs.dart';

/// Picks which questions to show for each mode, based on the memory state.
class SessionBuilder {
  final List<Question> bank;
  final Map<String, CardState> cards;
  final Random random;

  /// Route position of each question: new ones are served in this order so
  /// the session advances the current stage of the road (random if absent).
  final Map<String, int>? order;

  /// Daily session: [dailySize] questions, at most [dailyMaxNew] new ones
  /// chosen for being new (more can come in to fill the session).
  static const dailySize = 15;
  static const dailyMaxNew = 8;

  SessionBuilder(this.bank, this.cards, {Random? random, this.order})
    : random = random ?? Random();

  CardState cardOf(Question q) => cards[q.id] ?? CardState.fresh;

  Iterable<Question> _pool(Section? category) =>
      category == null ? bank : bank.where((q) => q.category == category);

  List<Question> _shuffled(Iterable<Question> qs) =>
      qs.toList()..shuffle(random);

  /// Daily session: due cards first (weakest first), then a few new cards,
  /// then the weakest remaining cards to fill up.
  List<Question> daily(
    DateTime now, {
    int size = dailySize,
    int maxNew = dailyMaxNew,
    Section? category,
  }) {
    final pool = _pool(category).toList();
    final due = pool.where((q) => cardOf(q).isDue(now)).toList()
      ..sort((a, b) {
        final ca = cardOf(a), cb = cardOf(b);
        final byBox = ca.box.compareTo(cb.box);
        if (byBox != 0) return byBox;
        return (ca.due ?? now).compareTo(cb.due ?? now);
      });
    final result = <Question>[...due.take(size)];
    if (result.length < size) {
      final fresh = _shuffled(pool.where((q) => cardOf(q).isNew));
      final o = order;
      if (o != null) {
        fresh.sort(
          (a, b) => (o[a.id] ?? 1 << 30).compareTo(o[b.id] ?? 1 << 30),
        );
      }
      final room = min(size - result.length, maxNew);
      result.addAll(fresh.take(room));
    }
    if (result.length < size) {
      final rest = pool.where((q) => !result.contains(q)).toList()
        ..shuffle(random)
        ..sort((a, b) => cardOf(a).box.compareTo(cardOf(b).box));
      result.addAll(rest.take(size - result.length));
    }
    return result..shuffle(random);
  }

  /// How many due and new questions today's session holds (same rules as
  /// [daily]: due first, then new ones, which also fill the free places).
  ({int due, int fresh}) dailyCounts(DateTime now) {
    final due = min(bank.where((q) => cardOf(q).isDue(now)).length, dailySize);
    final fresh = bank.where((q) => cardOf(q).isNew).length;
    return (due: due, fresh: min(fresh, dailySize - due));
  }

  /// Mock exam like the real G1: 20 signs + 20 rules.
  List<Question> exam({int perSection = 20}) => [
    ..._shuffled(_pool(Section.signs)).take(perSection),
    ..._shuffled(_pool(Section.rules)).take(perSection),
  ];

  /// Questions answered wrong last time, most recent first.
  List<Question> mistakes() {
    final m = bank.where((q) => cardOf(q).isMistake).toList()
      ..sort((a, b) => cardOf(b).lastWrong!.compareTo(cardOf(a).lastWrong!));
    return m;
  }

  /// Flashcards: mistakes, then new, then weakest cards.
  List<Question> flashcards({int size = 20, Section? category}) {
    final pool = _shuffled(_pool(category))
      ..sort((a, b) {
        int rank(CardState c) => c.isMistake ? -1 : c.box;
        return rank(cardOf(a)).compareTo(rank(cardOf(b)));
      });
    return pool.take(size).toList()..shuffle(random);
  }

  /// One random question, weighted toward weak cards (for endless modes).
  Question weighted({Section? category, Set<String> avoid = const {}}) {
    var pool = _pool(category).where((q) => !avoid.contains(q.id)).toList();
    if (pool.isEmpty) pool = _pool(category).toList();
    final weights = pool.map((q) {
      final c = cardOf(q);
      if (c.isNew) return 4;
      if (c.isMistake) return 8;
      return Srs.masteredBox + 1 - c.box; // 1..5
    }).toList();
    final total = weights.fold<int>(0, (a, b) => a + b);
    var r = random.nextInt(total);
    for (var i = 0; i < pool.length; i++) {
      r -= weights[i];
      if (r < 0) return pool[i];
    }
    return pool.last;
  }
}
