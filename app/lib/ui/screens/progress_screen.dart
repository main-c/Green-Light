import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/badges.dart';
import '../widgets/badge_art.dart';
import '../../logic/srs.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum _Filter { all, mistakes, mastered, unseen }

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  _Filter filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final p = app.profile;
    final hint = Theme.of(context).hintColor;

    // box distribution
    final boxCounts = List<int>.filled(Srs.masteredBox + 1, 0);
    for (final q in app.bank) {
      boxCounts[app.cardOf(q).box]++;
    }
    // new, then red -> green as the memory gets stronger
    final boxColors = [
      Colors.grey,
      AppColors.red,
      AppColors.orange,
      AppColors.yellow,
      AppColors.blue,
      context.pal.success,
    ];

    final questions = app.bank.where((q) {
      final c = app.cardOf(q);
      return switch (filter) {
        _Filter.all => true,
        _Filter.mistakes => c.isMistake,
        _Filter.mastered => c.isMastered,
        _Filter.unseen => c.isNew,
      };
    }).toList();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverList.list(
                  children: [
                    Text(
                      s.progress,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _CategoryCard(
                            label: s.signs,
                            icon: Icons.traffic_rounded,
                            color: AppColors.signs,
                            mastered: app.masteredCount(Section.signs),
                            total: app.totalCount(Section.signs),
                            score: app.masteryScore(Section.signs),
                            s: s,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CategoryCard(
                            label: s.rules,
                            icon: Icons.menu_book_rounded,
                            color: AppColors.rules,
                            mastered: app.masteredCount(Section.rules),
                            total: app.totalCount(Section.rules),
                            score: app.masteryScore(Section.rules),
                            s: s,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ---- Leitner boxes
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.boxes,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.boxesHelp,
                              style: TextStyle(color: hint, fontSize: 13),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 110,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (var b = 0; b <= Srs.masteredBox; b++)
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Text(
                                              '${boxCounts[b]}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            // Flexible: the bar gives way if
                                            // big text leaves less room
                                            Flexible(
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 500,
                                                ),
                                                height:
                                                    4 +
                                                    60 *
                                                        boxCounts[b] /
                                                        app.bank.length,
                                                decoration: BoxDecoration(
                                                  color: boxColors[b],
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            // one line, shrunk if the column is narrow
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                b == 0 ? s.newCards : '$b',
                                                maxLines: 1,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: hint,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---- stats
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.stats,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 24,
                              runSpacing: 12,
                              children: [
                                _Kv(s.answered, '${p.answered}'),
                                _Kv(
                                  s.accuracy,
                                  '${(p.accuracy * 100).round()}%',
                                ),
                                _Kv(s.bestCombo, '${p.bestCombo}'),
                                _Kv(s.survival, '${p.bestSurvival}'),
                                _Kv(s.timed, '${p.bestTimed}'),
                                _Kv(
                                  s.examsPassed,
                                  '${p.exams.where((e) => e.passed).length}/${p.exams.length}',
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              s.lastExams,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (p.exams.isEmpty)
                              Text(s.noExams, style: TextStyle(color: hint))
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final e in p.exams.reversed.take(8))
                                    Pill(
                                      icon: e.passed
                                          ? Icons.check_rounded
                                          : Icons.close_rounded,
                                      label:
                                          '${e.signs}+${e.rules}/${e.signsTotal + e.rulesTotal}',
                                      color: e.passed
                                          ? context.pal.success
                                          : context.pal.danger,
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---- badges
                    Text(
                      s.badges,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final b in allBadges)
                          _BadgeChip(b, p.badges.contains(b.id), app.lang),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // ---- question list
                    Text(
                      s.allQuestions,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final f in _Filter.values)
                          ChoiceChip(
                            label: Text(switch (f) {
                              _Filter.all => s.filterAll,
                              _Filter.mistakes => s.filterMistakes,
                              _Filter.mastered => s.filterMastered,
                              _Filter.unseen => s.filterNew,
                            }),
                            selected: filter == f,
                            onSelected: (_) => setState(() => filter = f),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    final q = questions[i];
                    final c = app.cardOf(q);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          onTap: () => _showDetail(context, q, app.lang),
                          leading: q.image != null
                              ? SizedBox(
                                  width: 48,
                                  child: QuestionImage(q.image!, maxHeight: 48),
                                )
                              : null,
                          title: Text(
                            questionText(q, app.lang),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            q.inLang(app.lang).correctAnswer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: context.pal.success),
                          ),
                          trailing: CircleAvatar(
                            radius: 14,
                            backgroundColor: boxColors[c.box].withValues(
                              alpha: 0.2,
                            ),
                            child: Text(
                              c.box == 0 ? '–' : '${c.box}',
                              style: TextStyle(
                                color: boxColors[c.box],
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, Question q, Lang lang) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (q.image != null) Center(child: QuestionImage(q.image!)),
              for (final l in [lang, lang == Lang.fr ? Lang.en : Lang.fr])
                if (q.hasLang(l)) ...[
                  const SizedBox(height: 16),
                  Pill(
                    label: l == Lang.fr ? 'Français' : 'English',
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    questionText(q, l),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (var i = 0; i < q.inLang(l).answers.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            i == q.inLang(l).correct
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            size: 18,
                            color: i == q.inLang(l).correct
                                ? context.pal.success
                                : Theme.of(context).hintColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              q.inLang(l).answers[i],
                              style: TextStyle(
                                fontWeight: i == q.inLang(l).correct
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final int mastered, total;
  final double score;
  final S s;
  const _CategoryCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.mastered,
    required this.total,
    required this.score,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '$mastered/$total',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            Text(
              s.mastered,
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
            const SizedBox(height: 10),
            Bar(value: score, color: color),
          ],
        ),
      ),
    );
  }
}

class _Kv extends StatelessWidget {
  final String k, v;
  const _Kv(this.k, this.v);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        v,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
      ),
      Text(
        k,
        style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
      ),
    ],
  );
}

class _BadgeChip extends StatelessWidget {
  final BadgeDef b;
  final bool unlocked;
  final Lang lang;
  const _BadgeChip(this.b, this.unlocked, this.lang);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => showBadgeSheet(context, b, unlocked, lang),
      child: SizedBox(
        width: 96,
        child: Column(
          children: [
            const SizedBox(height: 4),
            BadgeArt(b, unlocked: unlocked, size: 68),
            const SizedBox(height: 8),
            Text(
              lang == Lang.fr ? b.titleFr : b.titleEn,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: unlocked ? null : Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
