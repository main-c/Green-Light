import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/badges.dart';
import '../../logic/quiz_controller.dart';
import '../../logic/route.dart';
import '../theme.dart';
import '../widgets/badge_art.dart';
import '../widgets/common.dart';
import '../widgets/feu.dart';
import 'quiz_screen.dart';

class ResultsScreen extends StatelessWidget {
  final QuizSummary summary;
  final QuizMode mode;
  final Section? category;
  const ResultsScreen({
    super.key,
    required this.summary,
    required this.mode,
    this.category,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final exam = summary.exam;
    final ratio = summary.total == 0 ? 0.0 : summary.correct / summary.total;
    final passed = exam?.passed ?? ratio >= 0.8;
    final perfect = summary.total > 0 && summary.correct == summary.total;
    final mood = (exam?.passed ?? false) || perfect
        ? FeuMood.party
        : (exam != null ? exam.passed : ratio >= 0.7)
        ? FeuMood.happy
        : FeuMood.wrong;

    final String title;
    if (exam != null) {
      title = exam.passed ? s.examPassed : s.examFailed;
    } else if (summary.total > 0 && summary.correct == summary.total) {
      title = s.perfect;
    } else {
      title = ratio >= 0.7 ? s.greatJob : s.keepGoing;
    }

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(height: 12),
                    Center(child: Feu(mood: mood, height: 190)),
                    const SizedBox(height: 8),
                    Center(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${summary.correct}',
                              style: const TextStyle(
                                fontSize: 46,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            TextSpan(
                              text: ' / ${summary.total}',
                              style: TextStyle(
                                fontSize: 22,
                                color: context.pal.muted,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    if (summary.newRecord)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Center(
                          child: Pill(
                            icon: Icons.emoji_events_rounded,
                            label: s.newRecord,
                            color: context.pal.warning,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    if (exam != null) ...[
                      _SectionScore(
                        label: s.signs,
                        score: exam.signs,
                        total: exam.signsTotal,
                        passed: exam.signsPassed,
                      ),
                      const SizedBox(height: 10),
                      _SectionScore(
                        label: s.rules,
                        score: exam.rules,
                        total: exam.rulesTotal,
                        passed: exam.rulesPassed,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.examRule,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Theme.of(context).hintColor),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            icon: Icons.bolt_rounded,
                            color: context.pal.warning,
                            value: '+${summary.xp}',
                            label: 'XP',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Stat(
                            icon: Icons.local_fire_department_rounded,
                            color: context.pal.warning,
                            value: '${summary.maxCombo}',
                            label: s.bestCombo,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _ProgressStory(summary),
                    if (summary.badges.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        s.newBadges,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final b in summary.badges) _BadgeRow(b, app.lang),
                    ],
                    if (summary.wrong.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        '${s.toReview} (${summary.wrong.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final r in summary.wrong) _ReviewCard(r, s),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) =>
                              QuizScreen(mode: mode, category: category),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      iconAlignment: IconAlignment.end,
                      // forward-looking wording: the next run is new progress, not a repeat
                      label: Text(switch (mode) {
                        QuizMode.daily => s.keepGoingMore,
                        QuizMode.practice => s.nextSet,
                        QuizMode.exam => passed ? s.newExam : s.retryExam,
                        QuizMode.survival || QuizMode.timed => s.beatRecord,
                        QuizMode.mistakes => s.keepReviewing,
                      }),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(s.backHome),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (passed && (exam != null || summary.correct == summary.total))
            const Positioned.fill(child: Confetti()),
          if (summary.badges.isNotEmpty) _BadgePopup(summary.badges),
        ],
      ),
    );
  }
}

class _SectionScore extends StatelessWidget {
  final String label;
  final int score, total;
  final bool passed;
  const _SectionScore({
    required this.label,
    required this.score,
    required this.total,
    required this.passed,
  });

  @override
  Widget build(BuildContext context) {
    final color = passed ? context.pal.success : context.pal.danger;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              passed ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '$score / $total',
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            Text(label, style: TextStyle(color: Theme.of(context).hintColor)),
          ],
        ),
      ),
    );
  }
}

/// Opens the unlock celebration once, after the end jingle leads into the horn.
class _BadgePopup extends StatefulWidget {
  final List<BadgeDef> badges;
  const _BadgePopup(this.badges);
  @override
  State<_BadgePopup> createState() => _BadgePopupState();
}

class _BadgePopupState extends State<_BadgePopup> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 850), () {
      if (mounted) showBadgesUnlocked(context, widget.badges);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _BadgeRow extends StatelessWidget {
  final BadgeDef b;
  final Lang lang;
  const _BadgeRow(this.b, this.lang);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: () => showBadgeSheet(context, b, true, lang),
          leading: BadgeArt(b, size: 44, animate: false),
          title: Text(
            lang == Lang.fr ? b.titleFr : b.titleEn,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(lang == Lang.fr ? b.descFr : b.descEn),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final AnswerRecord r;
  final S s;
  const _ReviewCard(this.r, this.s);

  @override
  Widget build(BuildContext context) {
    final lq = r.question.inLang(r.lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (r.question.image != null) ...[
                SizedBox(
                  width: 72,
                  child: QuestionImage(r.question.image!, maxHeight: 72),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      questionText(r.question, r.lang),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: context.pal.danger,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            lq.answers[r.chosen],
                            style: TextStyle(
                              color: context.pal.danger,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: context.pal.success,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            lq.correctAnswer,
                            style: TextStyle(
                              color: context.pal.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the road stands after the session: a finished stage first, else
/// the current one, then the closest stage to gold.
List<Widget> _roadLines(
  AppState app,
  S s,
  QuizSummary summary,
  Widget Function(IconData, Color, String, {bool bold}) line,
) {
  final r = app.route;
  final out = <Widget>[];
  final newlyDone = app.doneStageIds.difference(summary.stagesBefore);
  final newlyGold = app.goldStageIds.difference(summary.goldBefore);
  if (newlyDone.length == 1) {
    out.add(
      line(
        Icons.signpost_rounded,
        AppColors.lampGreen,
        s.stageFinished(newlyDone.first),
        bold: true,
      ),
    );
  } else if (newlyDone.length > 1) {
    out.add(
      line(
        Icons.signpost_rounded,
        AppColors.lampGreen,
        s.stagesFinished(newlyDone.length),
        bold: true,
      ),
    );
  }
  final current = r.current(app.cardOf);
  if (newlyDone.isEmpty && current != null) {
    out.add(
      line(
        Icons.signpost_rounded,
        AppColors.lampGreen,
        s.stageOnTheWay(
          current.index,
          r.doneIn(current, app.cardOf),
          current.questions.length,
        ),
      ),
    );
  }
  for (final i in newlyGold) {
    out.add(
      line(
        Icons.emoji_events_rounded,
        AppColors.yellow,
        s.stageTurnedGold(i),
        bold: true,
      ),
    );
  }
  if (newlyGold.isEmpty) {
    // nearest done stage to gold: the reason to revisit old questions
    int left(RouteStage st) =>
        st.questions.length - r.masteredIn(st, app.cardOf);
    final candidates =
        r.stages
            .where((st) => r.isDone(st, app.cardOf) && !r.isGold(st, app.cardOf))
            .toList()
          ..sort((a, b) => left(a).compareTo(left(b)));
    if (candidates.isNotEmpty) {
      final st = candidates.first;
      out.add(
        line(
          Icons.emoji_events_rounded,
          AppColors.yellow,
          s.goldLeft(st.index, left(st)),
        ),
      );
    }
  }
  return out;
}

/// What this session changed, then tomorrow's rendezvous: the player must
/// leave seeing progress even when nothing is mastered yet.
class _ProgressStory extends StatelessWidget {
  final QuizSummary summary;
  const _ProgressStory(this.summary);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final pal = context.pal;
    final now = app.now;
    final streak = app.profile.currentStreak(now);
    final firstIn = app.daysToFirstMastery;
    final exam = summary.exam;

    Widget line(IconData icon, Color color, String text, {bool bold = false}) =>
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );

    Widget title(String t) => Text(
      t.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
        color: pal.muted,
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title(s.thisSession),
            line(
              Icons.insights_rounded,
              pal.success,
              s.climbed(summary.climbed),
              bold: summary.climbed > 0,
            ),
            if (summary.dropped > 0)
              line(
                Icons.restart_alt_rounded,
                pal.muted,
                s.dropped(summary.dropped),
              ),
            line(
              Icons.traffic_rounded,
              pal.warning,
              s.readinessMove(summary.readinessBefore, app.readiness),
            ),
            ..._roadLines(app, s, summary, line),
            if (exam != null)
              line(
                Icons.flag_rounded,
                exam.passed ? pal.success : pal.muted,
                s.examsTowardReady(app.profile.examPassStreak.clamp(0, 3)),
              ),
            if (streak > 0)
              line(
                Icons.local_fire_department_rounded,
                pal.warning,
                s.streakDays(streak),
              ),
            const SizedBox(height: 14),
            title(s.tomorrow),
            line(
              Icons.event_rounded,
              AppColors.blue,
              s.tomorrowReviews(app.dueTomorrow, app.masteredTomorrow),
              bold: true,
            ),
            if (firstIn != null)
              line(
                Icons.schedule_rounded,
                pal.muted,
                s.firstMasteryIn(firstIn),
              ),
            if (app.playedToday && app.profile.dayDiscovered >= 30)
              line(
                Icons.celebration_rounded,
                pal.warning,
                s.discoveredMany(app.profile.dayDiscovered),
              ),
            const SizedBox(height: 10),
            Text(
              s.feuSeeYou,
              style: TextStyle(fontStyle: FontStyle.italic, color: pal.muted),
            ),
          ],
        ),
      ),
    );
  }
}
