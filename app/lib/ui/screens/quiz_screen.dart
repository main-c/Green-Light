import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/quiz_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/feu.dart';
import '../widgets/road.dart';
import 'results_screen.dart';

class QuizScreen extends StatefulWidget {
  final QuizMode mode;
  final Section? category;
  const QuizScreen({super.key, required this.mode, this.category});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  late final QuizController quiz;
  late Lang viewLang;
  bool _navigated = false;

  // A still player gets one silent, teasing wave from Feu per session.
  static const nudgeAfter = Duration(seconds: 30);
  late final AppState _app;
  Timer? _nudgeTimer, _waveTimer;
  bool _nudging = false, _nudged = false, _waving = false;

  @override
  void initState() {
    super.initState();
    _app = AppScope.read(context);
    viewLang = _app.lang;
    quiz = QuizController(_app, widget.mode, category: widget.category)
      ..addListener(_onChange);
    WidgetsBinding.instance.addObserver(this);
    _arm();
  }

  /// Leaving the app mid-game: the chrono waits, and a teasing notification
  /// comes 15 min later unless the player is back first.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (quiz.finished || quiz.isEmpty) return;
    if (state == AppLifecycleState.hidden) {
      quiz.paused = true;
      _app.remindUnfinishedSession(
        S(_app.lang).sessionWaiting(
          left: quiz.uniqueTotal - quiz.uniqueDone,
          mode: quiz.mode,
          variant: quiz.index,
        ),
      );
    } else if (state == AppLifecycleState.resumed) {
      quiz.paused = false;
      _app.cancelSessionReminder();
    }
  }

  /// Any touch counts as activity and restarts the idle countdown.
  void _touch() {
    if (_nudging) setState(() => _nudging = _waving = false);
    _arm();
  }

  void _arm() {
    _nudgeTimer?.cancel();
    if (quiz.isEmpty || _nudged) return; // once per session is enough
    _nudgeTimer = Timer(nudgeAfter, () {
      if (!mounted || quiz.finished) return;
      setState(() => _nudged = _nudging = _waving = true);
      // a short wave, then back to thinking: no sound, no vibration
      _waveTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _waving = false);
      });
    });
  }

  void _onChange() {
    if (quiz.finished && !_navigated) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultsScreen(
            summary: quiz.summary!,
            mode: widget.mode,
            category: widget.category,
          ),
        ),
      );
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _nudgeTimer?.cancel();
    _waveTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _app.cancelSessionReminder();
    quiz.removeListener(_onChange);
    quiz.dispose();
    super.dispose();
  }

  Future<void> _confirmQuit() async {
    final s = S(AppScope.read(context).lang);
    if (quiz.uniqueDone == 0) {
      Navigator.of(context).pop();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          s.quitTitle,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(s.quitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: Text(s.quit),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      quiz.quit();
      Navigator.of(context).pop();
    }
  }

  void _select(int original) {
    final idx = quiz.index;
    quiz.select(viewLang, original);
    if (widget.mode == QuizMode.timed) {
      Future.delayed(const Duration(milliseconds: 550), () {
        if (mounted && quiz.index == idx && !quiz.finished) quiz.next();
      });
    }
  }

  Color get _modeColor => switch (widget.mode) {
    QuizMode.exam || QuizMode.survival => AppColors.red,
    QuizMode.timed || QuizMode.mistakes => AppColors.yellow,
    QuizMode.practice =>
      widget.category == Section.signs ? AppColors.orange : AppColors.blue,
    QuizMode.daily => AppColors.green,
  };

  FeuMood get _mood {
    if (_waving) return FeuMood.happy; // a quick wave: "hey!"
    if (!quiz.answered || quiz.isExam) return FeuMood.think;
    if (!quiz.lastCorrect) return FeuMood.wrong;
    return quiz.combo >= 3 ? FeuMood.combo : FeuMood.happy;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final pal = context.pal;
    if (quiz.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Feu(mood: FeuMood.happy, height: 180),
                const SizedBox(height: 16),
                Text(
                  s.noMistakes,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(s.backHome),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (quiz.finished) return const Scaffold();

    final q = quiz.current;
    final showFeedback = quiz.answered && !quiz.isExam;
    final ok = quiz.lastCorrect;
    final isSign = q.category == Section.signs;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(
        body: Listener(
          onPointerDown: (_) => _touch(),
          child: SafeArea(
            child: Column(
              children: [
                _TopBar(quiz: quiz, color: _modeColor, onClose: _confirmQuit),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                        children: [
                          if (quiz.isExam && quiz.index == 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                s.examHint,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: pal.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          Row(
                            children: [
                              Pill(
                                icon: isSign
                                    ? Icons.signpost_rounded
                                    : Icons.menu_book_rounded,
                                label: isSign ? s.signs : s.rules,
                                color: isSign
                                    ? AppColors.orange
                                    : AppColors.blue,
                                foreground: isSign
                                    ? (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFFFFA94D)
                                          : const Color(0xFFB35F00))
                                    : (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFF7FB0F0)
                                          : AppColors.blue),
                              ),
                              const Spacer(),
                              LangToggle(
                                lang: viewLang,
                                onTap: () => setState(
                                  () => viewLang = viewLang == Lang.fr
                                      ? Lang.en
                                      : Lang.fr,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (q.image != null) ...[
                            Center(child: QuestionImage(q.image!)),
                            const SizedBox(height: 14),
                          ],
                          // Feu asks the question in a speech bubble
                          if (_nudging)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Pill(
                                icon: Icons.campaign_rounded,
                                label: s.idleTease(quiz.index),
                                color: AppColors.yellow,
                                foreground: pal.warning,
                              ),
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Feu(mood: _mood, height: 128),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _Bubble(
                                  child: Text(
                                    questionText(q, viewLang),
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          for (final (orig, text) in quiz.answersFor(viewLang))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _AnswerTile(
                                text: text,
                                state: _stateFor(orig),
                                onTap: () => _select(orig),
                                shakeKey: '${quiz.index}-$orig',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (showFeedback && widget.mode != QuizMode.timed)
                  _FeedbackPanel(
                    ok: ok,
                    correctAnswer: q.inLang(viewLang).correctAnswer,
                    s: s,
                    onContinue: quiz.next,
                  )
                else if (quiz.isExam)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: FilledButton(
                        onPressed: quiz.answered ? quiz.next : null,
                        child: Text(
                          quiz.index == quiz.queue.length - 1
                              ? s.finish
                              : s.next,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _AnswerState _stateFor(int orig) {
    if (!quiz.answered) return _AnswerState.idle;
    final isChosen = quiz.chosen == orig && quiz.chosenLang == viewLang;
    if (quiz.isExam) {
      return isChosen ? _AnswerState.selected : _AnswerState.idle;
    }
    if (quiz.isCorrectChoice(viewLang, orig)) return _AnswerState.correct;
    if (isChosen) return _AnswerState.wrong;
    return _AnswerState.dimmed;
  }
}

class _Bubble extends StatelessWidget {
  final Widget child;
  const _Bubble({required this.child});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return CustomPaint(
      painter: _BubbleTail(color: pal.card, border: pal.border),
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: pal.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: pal.border, width: 2),
        ),
        child: child,
      ),
    );
  }
}

/// Little tail on the left of the speech bubble, pointing at Feu.
class _BubbleTail extends CustomPainter {
  final Color color, border;
  _BubbleTail({required this.color, required this.border});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 26;
    final path = Path()
      ..moveTo(10, y - 8)
      ..lineTo(0, y + 6)
      ..lineTo(12, y + 4);
    canvas.drawPath(
      path,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BubbleTail old) =>
      old.color != color || old.border != border;
}

class _TopBar extends StatelessWidget {
  final QuizController quiz;
  final Color color;
  final VoidCallback onClose;
  const _TopBar({
    required this.quiz,
    required this.color,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    Widget trailing;
    switch (quiz.mode) {
      case QuizMode.survival:
        trailing = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < QuizController.survivalLives; i++)
              AnimatedScale(
                scale: i < quiz.lives ? 1 : 0.8,
                duration: const Duration(milliseconds: 250),
                child: Icon(
                  i < quiz.lives
                      ? Icons.favorite_rounded
                      : Icons.heart_broken_rounded,
                  color: i < quiz.lives ? AppColors.red : pal.muted,
                ),
              ),
            const SizedBox(width: 8),
            Text(
              '${quiz.correctCount}',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ],
        );
      case QuizMode.timed:
        final low = quiz.timeLeft <= 10;
        trailing = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Pill(
              icon: Icons.timer_rounded,
              label: '${quiz.timeLeft}s',
              color: low ? AppColors.red : AppColors.yellow,
              foreground: low ? pal.danger : pal.warning,
            ),
            const SizedBox(width: 6),
            Pill(
              icon: Icons.check_rounded,
              label: '${quiz.correctCount}',
              color: pal.success,
            ),
          ],
        );
      default:
        trailing = Text(
          '${quiz.uniqueDone + (quiz.isExam && quiz.answered ? 1 : 0)}/${quiz.uniqueTotal}',
          style: const TextStyle(fontWeight: FontWeight.w900),
        );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: RoadBar(
              value: quiz.progress,
              height: 20,
              fill: color,
              flag: true,
            ),
          ),
          const SizedBox(width: 12),
          if (quiz.combo >= 3 && !quiz.isExam) ...[
            Pill(
              icon: Icons.local_fire_department_rounded,
              label: 'x${quiz.combo}',
              color: AppColors.yellow,
              foreground: pal.warning,
            ),
            const SizedBox(width: 8),
          ],
          trailing,
        ],
      ),
    );
  }
}

enum _AnswerState { idle, selected, correct, wrong, dimmed }

/// Answer button styled like a road-sign plate.
class _AnswerTile extends StatelessWidget {
  final String text;
  final _AnswerState state;
  final VoidCallback onTap;
  final String shakeKey;
  const _AnswerTile({
    required this.text,
    required this.state,
    required this.onTap,
    required this.shakeKey,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final (Color bg, Color border, IconData? icon) = switch (state) {
      _AnswerState.idle => (pal.card, pal.border, null),
      _AnswerState.selected => (
        AppColors.yellow.withValues(alpha: 0.22),
        AppColors.yellow,
        Icons.radio_button_checked_rounded,
      ),
      _AnswerState.correct => (
        pal.success.withValues(alpha: 0.16),
        pal.success,
        Icons.check_circle_rounded,
      ),
      _AnswerState.wrong => (
        pal.danger.withValues(alpha: 0.14),
        pal.danger,
        Icons.cancel_rounded,
      ),
      _AnswerState.dimmed => (
        pal.card.withValues(alpha: 0.5),
        pal.border,
        null,
      ),
    };
    final pressable = state == _AnswerState.idle;
    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 2.5),
        boxShadow: pressable
            ? [BoxShadow(color: border, offset: const Offset(0, 4))]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: state == _AnswerState.dimmed
                          ? pal.muted
                          : pal.text,
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    icon,
                    color: state == _AnswerState.selected
                        ? pal.warning
                        : border,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    final scaled = AnimatedScale(
      scale: state == _AnswerState.correct ? 1.02 : 1,
      duration: const Duration(milliseconds: 200),
      child: tile,
    );
    return Shake(
      trigger: shakeKey,
      active: state == _AnswerState.wrong,
      child: scaled,
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  final bool ok;
  final String correctAnswer;
  final S s;
  final VoidCallback onContinue;
  const _FeedbackPanel({
    required this.ok,
    required this.correctAnswer,
    required this.s,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final color = ok ? pal.success : pal.danger;
    final button = ok ? AppColors.green : AppColors.red;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (context, t, child) =>
          Transform.translate(offset: Offset(0, 80 * t), child: child),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Color.alphaBlend(color.withValues(alpha: 0.14), pal.card),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: color, width: 3)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      ok ? Icons.check_circle_rounded : Icons.error_rounded,
                      color: color,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      ok ? s.correct : s.wrong,
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                if (!ok) ...[
                  const SizedBox(height: 6),
                  Text(
                    s.theAnswerIs,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    correctAnswer,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: button,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onContinue,
                  child: Text(s.cont),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
