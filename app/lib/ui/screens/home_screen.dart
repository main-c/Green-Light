import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/quiz_controller.dart';
import '../theme.dart';
import '../widgets/exam_date.dart';
import '../widgets/feu.dart';
import '../widgets/road.dart';
import 'flashcard_screen.dart';
import 'quiz_screen.dart';
import 'route_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final pal = context.pal;
    final p = app.profile;
    final now = app.now;
    final counts = app.builder.dailyCounts(now);
    final waiting = counts.due + counts.fresh;
    final streak = p.currentStreak(now);
    final mistakes = app.mistakesCount;
    final goalDone = app.goalDoneToday;
    final firstIn = app.daysToFirstMastery;

    final tiles = <_Mode>[
      _Mode(
        s.learn,
        s.learnDesc,
        SignKind.guide,
        () => _open(context, const FlashcardScreen()),
      ),
      _Mode(
        s.exam,
        s.examDesc,
        SignKind.octagon,
        () => _open(context, const QuizScreen(mode: QuizMode.exam)),
      ),
      _Mode(
        s.survival,
        s.best(p.bestSurvival),
        SignKind.yieldHeart,
        () => _open(context, const QuizScreen(mode: QuizMode.survival)),
      ),
      _Mode(
        s.timed,
        s.best(p.bestTimed),
        SignKind.clock,
        () => _open(context, const QuizScreen(mode: QuizMode.timed)),
      ),
    ];

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            children: [
              // ---- header: Feu + greeting + streak
              Row(
                children: [
                  Feu(
                    mood: FeuMood.idle,
                    height: 86,
                    semanticLabel: 'Feu, la mascotte',
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.hello,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.waiting(waiting),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: pal.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: pal.pill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BlinkerIcon(
                          color: p.activeToday(now)
                              ? const Color(0xFFE08A00)
                              : pal.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          s.daysStreak(streak),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ---- level road
              Row(
                children: [
                  Text(
                    s.levelN(p.level),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.xpLine(p.xp, p.xpToNextLevel),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: pal.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              RoadBar(value: p.levelProgress),
              const SizedBox(height: 18),
              const ExamCountdownCard(),
              const SizedBox(height: 16),

              // ---- daily session
              _DailyCard(
                title: goalDone ? s.todayDone : s.dailySession,
                info: goalDone
                    ? '${s.tomorrow} : ${s.tomorrowReviews(app.dueTomorrow, app.masteredTomorrow)}\n${s.wantMore}'
                    : s.dailyInfo(counts.due, counts.fresh),
                done: goalDone,
                doneLabel: s.todayDone,
                button: goalDone ? s.keepGoingMore : s.start,
                onTap: () =>
                    _open(context, const QuizScreen(mode: QuizMode.daily)),
              ),
              const SizedBox(height: 16),

              // ---- readiness speedometer
              _Plate(
                onTap: () => _showHowItWorks(context, s),
                padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
                child: Row(
                  children: [
                    SpeedGauge(value: app.readiness / 100),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.readiness.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: pal.muted,
                            ),
                          ),
                          Text(
                            '${app.readiness} %',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            app.isReady
                                ? s.readyYes
                                : s.onTheWay(
                                    app.inProgressCount(),
                                    app.masteredCount(),
                                  ),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: pal.muted,
                            ),
                          ),
                          if (app.readinessGainToday > 0)
                            Text(
                              s.gainToday(app.readinessGainToday),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: pal.success,
                              ),
                            ),
                          if (firstIn != null)
                            Text(
                              s.firstMasteryIn(firstIn),
                              style: TextStyle(fontSize: 12, color: pal.muted),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 14,
                                color: pal.muted,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  s.howItWorks,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: pal.muted,
                                    decoration: TextDecoration.underline,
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
              const SizedBox(height: 16),
              const RoadCard(),
              const SizedBox(height: 22),

              Text(
                s.modes,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, c) {
                  // 2 columns even on wide screens: the page is capped at 720 px,
                  // too narrow for 4 readable titles
                  const gap = 12.0;
                  final w = (c.maxWidth - gap) / 2;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final m in tiles)
                        SizedBox(width: w, child: _ModeTile(m)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // ---- mistakes: wide warning tile
              _Plate(
                onTap: () =>
                    _open(context, const QuizScreen(mode: QuizMode.mistakes)),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const SignIcon(SignKind.warning),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.mistakes,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            s.mistakesDesc(mistakes),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: pal.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (mistakes > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 26),
                        height: 26,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Text(
                          '$mistakes',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: pal.muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ---- focused practice with progress
              Row(
                children: [
                  Expanded(
                    child: _PracticeTile(
                      label: s.practiceSigns,
                      kind: SignKind.construction,
                      mastered: app.masteredCount(Section.signs),
                      going: app.inProgressCount(Section.signs),
                      total: app.totalCount(Section.signs),
                      color: AppColors.orange,
                      onTap: () => _open(
                        context,
                        const QuizScreen(
                          mode: QuizMode.practice,
                          category: Section.signs,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PracticeTile(
                      label: s.practiceRules,
                      kind: SignKind.service,
                      mastered: app.masteredCount(Section.rules),
                      going: app.inProgressCount(Section.rules),
                      total: app.totalCount(Section.rules),
                      color: AppColors.blue,
                      onTap: () => _open(
                        context,
                        const QuizScreen(
                          mode: QuizMode.practice,
                          category: Section.rules,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White "sign plate" card: thick border and a flat offset shadow.
class _Plate extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const _Plate({required this.child, required this.padding, this.onTap});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: pal.border, width: 2),
        boxShadow: onTap == null
            ? null
            : [BoxShadow(color: pal.border, offset: const Offset(0, 3))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  final String title, info, doneLabel, button;
  final bool done;
  final VoidCallback onTap;
  const _DailyCard({
    required this.title,
    required this.info,
    required this.done,
    required this.doneLabel,
    required this.button,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.asphalt,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: context.pal.dailyBorder, width: 2),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.wb_sunny_rounded,
                  color: AppColors.asphalt,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      info,
                      style: const TextStyle(
                        color: Color(0xFFC9CADB),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (done)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.lampGreen,
                  size: 26,
                ),
            ],
          ),
          const SizedBox(height: 14),
          const _Dashes(),
          const SizedBox(height: 14),
          _YellowButton(label: button, onTap: onTap),
        ],
      ),
    );
  }
}

/// Yellow road-marking dashes.
class _Dashes extends StatelessWidget {
  const _Dashes();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Row(
      children: [
        for (var i = 0; i < (c.maxWidth / 28).floor(); i++)
          Container(
            width: 16,
            height: 3,
            margin: const EdgeInsets.only(right: 12),
            color: AppColors.yellow,
          ),
      ],
    ),
  );
}

/// Big yellow button with a flat darker shadow, like a game button.
class _YellowButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _YellowButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: AppColors.yellowDeep, offset: Offset(0, 4)),
        ],
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.yellow,
          foregroundColor: AppColors.asphalt,
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded),
          ],
        ),
      ),
    );
  }
}

class _Mode {
  final String title, subtitle;
  final SignKind sign;
  final VoidCallback onTap;
  _Mode(this.title, this.subtitle, this.sign, this.onTap);
}

class _ModeTile extends StatelessWidget {
  final _Mode m;
  const _ModeTile(this.m);

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return _Plate(
      onTap: m.onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SignIcon(m.sign),
          const SizedBox(height: 10),
          Text(
            m.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          Text(
            m.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: pal.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticeTile extends StatelessWidget {
  final String label;
  final SignKind kind;
  final int mastered, going, total;
  final Color color;
  final VoidCallback onTap;
  const _PracticeTile({
    required this.label,
    required this.kind,
    required this.mastered,
    required this.going,
    required this.total,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return _Plate(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SignIcon(kind, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$mastered/$total · ${S(AppScope.of(context).lang).onTheWayShort(going)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: pal.muted,
            ),
          ),
          const SizedBox(height: 8),
          // mastered in full colour, on the way in light: moves from day one
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: pal.track),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: total == 0 ? 0 : (mastered + going) / total,
                    child: ColoredBox(color: color.withValues(alpha: 0.4)),
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: total == 0 ? 0 : mastered / total,
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Explains the step system and the readiness score, in Feu's tone.
void _showHowItWorks(BuildContext context, S s) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.howItWorks,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            for (final l in s.howItWorksLines)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  l,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
