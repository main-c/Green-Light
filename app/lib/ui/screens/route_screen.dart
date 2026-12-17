import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/quiz_controller.dart';
import '../../logic/route.dart';
import '../theme.dart';
import 'quiz_screen.dart';

enum _StageState { upcoming, current, done, gold }

_StageState _stateOf(AppState app, RouteStage st, RouteStage? current) {
  final r = app.route;
  if (r.isGold(st, app.cardOf)) return _StageState.gold;
  if (r.isDone(st, app.cardOf)) return _StageState.done;
  return st == current ? _StageState.current : _StageState.upcoming;
}

Color _stateColor(BuildContext context, _StageState s) => switch (s) {
  _StageState.gold => AppColors.yellow,
  _StageState.done => AppColors.lampGreen,
  _StageState.current => Colors.white,
  _StageState.upcoming => context.pal.track,
};

void _startSession(BuildContext context) => Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const QuizScreen(mode: QuizMode.daily)),
);

/// Home card: where the player is on the road, and the whole road in dots.
class RoadCard extends StatelessWidget {
  const RoadCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final r = app.route;
    final current = r.current(app.cardOf);
    final total = r.stages.length;

    return Material(
      color: AppColors.asphalt,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RouteScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.signpost_rounded,
                    color: AppColors.yellow,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.road,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '${app.stagesDone}/$total',
                    style: const TextStyle(
                      color: Color(0xFFC9CADB),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFC9CADB),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                current == null
                    ? s.roadDone
                    : '${s.stageLabel(current.index, total)} · ${s.stageName(current.index)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (current != null) ...[
                const SizedBox(height: 6),
                _StageBar(
                  value:
                      r.doneIn(current, app.cardOf) / current.questions.length,
                  color: AppColors.lampGreen,
                  track: const Color(0x33FFFFFF),
                ),
                const SizedBox(height: 4),
                Text(
                  s.stageProgress(
                    r.doneIn(current, app.cardOf),
                    current.questions.length,
                  ),
                  style: const TextStyle(color: Color(0xFFC9CADB), fontSize: 13),
                ),
              ],
              const SizedBox(height: 12),
              // the whole road at a glance
              Row(
                children: [
                  for (final st in r.stages) ...[
                    if (st.index > 0)
                      Expanded(
                        child: Container(
                          height: 3,
                          color: st.index <= app.stagesDone
                              ? AppColors.lampGreen
                              : const Color(0x33FFFFFF),
                        ),
                      ),
                    _Dot(_stateOf(app, st, current), size: 14),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final _StageState state;
  final double size;
  const _Dot(this.state, {required this.size});

  @override
  Widget build(BuildContext context) {
    final c = _stateColor(context, state);
    final filled = state == _StageState.done || state == _StageState.gold;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? c : Colors.transparent,
        border: Border.all(
          color: state == _StageState.upcoming ? const Color(0x55FFFFFF) : c,
          width: 2.5,
        ),
      ),
    );
  }
}

class _StageBar extends StatelessWidget {
  final double value;
  final Color color, track;
  const _StageBar({
    required this.value,
    required this.color,
    required this.track,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 8,
      color: color,
      backgroundColor: track,
    ),
  );
}

/// The full road: one milestone per stage, from Pedestrian to Green light.
class RouteScreen extends StatelessWidget {
  const RouteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final r = app.route;
    final current = r.current(app.cardOf);
    final total = r.stages.length;

    return Scaffold(
      appBar: AppBar(title: Text(s.road)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            itemCount: total,
            itemBuilder: (context, i) {
              final st = r.stages[i];
              return _Milestone(
                stage: st,
                state: _stateOf(app, st, current),
                total: total,
                last: i == total - 1,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Milestone extends StatelessWidget {
  final RouteStage stage;
  final _StageState state;
  final int total;
  final bool last;
  const _Milestone({
    required this.stage,
    required this.state,
    required this.total,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final pal = context.pal;
    final r = app.route;
    final n = stage.questions.length;
    final done = r.doneIn(stage, app.cardOf);
    final mastered = r.masteredIn(stage, app.cardOf);
    final color = _stateColor(context, state);
    final isCurrent = state == _StageState.current;

    final (String status, double value, Color barColor) = switch (state) {
      _StageState.upcoming => (s.stageUpcoming, done / n, pal.muted),
      _StageState.current => (
        s.stageProgress(done, n),
        done / n,
        AppColors.lampGreen,
      ),
      // done: the next goal is gold, so show mastery
      _StageState.done => (
        '${s.stageDone} · ${s.stageGoldProgress(mastered, n)}',
        mastered / n,
        AppColors.yellow,
      ),
      _StageState.gold => (s.stageGold, 1.0, AppColors.yellow),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // the road: milestone marker + asphalt line to the next one
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: state == _StageState.upcoming
                        ? pal.track
                        : (isCurrent ? AppColors.asphalt : color),
                    border: Border.all(
                      color: isCurrent ? AppColors.yellow : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: switch (state) {
                    _StageState.gold => const Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.asphalt,
                      size: 22,
                    ),
                    _StageState.done => const Icon(
                      Icons.check_rounded,
                      color: AppColors.asphalt,
                      size: 24,
                    ),
                    _ => Text(
                      '${stage.index + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: isCurrent ? Colors.white : pal.muted,
                      ),
                    ),
                  },
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 6,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: state == _StageState.done ||
                              state == _StageState.gold
                          ? AppColors.lampGreen
                          : pal.track,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Card(
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: isCurrent
                      ? const BorderSide(color: AppColors.yellow, width: 2)
                      : BorderSide.none,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: isCurrent ? () => _startSession(context) : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.stageLabel(stage.index, total)} · ${stage.category == Section.signs ? s.signs : s.rules}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: pal.muted,
                          ),
                        ),
                        Text(
                          s.stageName(stage.index),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _StageBar(
                          value: value,
                          color: barColor,
                          track: pal.track,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          status,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: pal.muted,
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: () => _startSession(context),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            iconAlignment: IconAlignment.end,
                            label: Text(s.cont),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
