import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../theme.dart';
import '../widgets/badge_art.dart';
import '../widgets/common.dart';

/// "Learn" mode: look at the question, try to recall, flip the card,
/// then say honestly whether you knew it. Feeds the memory system.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});
  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  late final List<Question> deck;
  final Set<String> _scored = {};
  int index = 0;
  bool revealed = false;
  int knew = 0;
  int xp = 0;
  late Lang viewLang;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    viewLang = app.lang;
    deck = app.builder.flashcards();
  }

  void _answer(bool known) {
    final app = AppScope.read(context);
    final q = deck[index];
    if (_scored.add(q.id)) {
      app.recordAnswer(q, known);
      if (known) {
        knew++;
        xp += 5;
      }
    }
    app.fx.recall(known);
    if (!known) deck.insert(min(index + 5, deck.length), q); // see it again
    if (index + 1 >= deck.length) {
      final badges = app.finishActivity(xp: xp + 10, flashcards: true);
      _showDone();
      // after the end jingle, in time with the badge horn
      Future.delayed(const Duration(milliseconds: 850), () {
        if (mounted) showBadgesUnlocked(context, badges);
      });
      return;
    }
    setState(() {
      index++;
      revealed = false;
    });
  }

  void _flip(bool reveal) {
    AppScope.read(context).fx.flip();
    setState(() => revealed = reveal);
  }

  void _showDone() {
    final s = S(AppScope.read(context).lang);
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.celebration_rounded,
              size: 64,
              color: AppColors.learn,
            ),
            const SizedBox(height: 12),
            Text(
              s.greatJob,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              '$knew / ${_scored.length} · +${xp + 10} XP',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.learn),
              onPressed: () {
                Navigator.pop(c);
                Navigator.pop(context);
              },
              child: Text(s.backHome),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final q = deck[index];
    final lq = q.inLang(viewLang);
    final unique = deck.map((e) => e.id).toSet().length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Bar(
                      value: _scored.length / unique,
                      color: AppColors.learn,
                      height: 12,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_scored.length}/$unique',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 8),
                  LangToggle(
                    lang: viewLang,
                    onTap: () => setState(
                      () => viewLang = viewLang == Lang.fr ? Lang.en : Lang.fr,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: GestureDetector(
                      onTap: () => _flip(!revealed),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        transitionBuilder: (child, anim) {
                          final rotate = Tween(
                            begin: pi / 2,
                            end: 0.0,
                          ).animate(anim);
                          return AnimatedBuilder(
                            animation: rotate,
                            child: child,
                            builder: (context, c) => Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.001)
                                ..rotateY(rotate.value),
                              child: c,
                            ),
                          );
                        },
                        child: _CardFace(
                          key: ValueKey('$index-$revealed-${viewLang.name}'),
                          question: q,
                          lang: viewLang,
                          revealed: revealed,
                          answer: lq.correctAnswer,
                          hint: s.tapToReveal,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: revealed
                    ? Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: context.pal.danger,
                              ),
                              onPressed: () => _answer(false),
                              icon: const Icon(Icons.close_rounded),
                              label: Text(s.didntKnow),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: context.pal.success,
                              ),
                              onPressed: () => _answer(true),
                              icon: const Icon(Icons.check_rounded),
                              label: Text(s.knew),
                            ),
                          ),
                        ],
                      )
                    : FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.learn,
                        ),
                        onPressed: () => _flip(true),
                        child: Text(s.tapToReveal),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  final Question question;
  final Lang lang;
  final bool revealed;
  final String answer;
  final String hint;
  const _CardFace({
    super.key,
    required this.question,
    required this.lang,
    required this.revealed,
    required this.answer,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final color = revealed ? context.pal.success : AppColors.learn;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 360),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (question.image != null) ...[
              QuestionImage(question.image!, maxHeight: revealed ? 140 : 200),
              const SizedBox(height: 16),
            ],
            Text(
              questionText(question, lang),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 24),
            if (revealed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.pal.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  answer,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.pal.success,
                  ),
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.touch_app_rounded,
                    color: Theme.of(context).hintColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    hint,
                    style: TextStyle(color: Theme.of(context).hintColor),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
