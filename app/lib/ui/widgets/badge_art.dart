import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/badges.dart';

/// Badge medal: tinted glowing disc with the badge's Lottie inside.
/// Locked badges show a grey, still silhouette with a lock.
class BadgeArt extends StatelessWidget {
  final BadgeDef b;
  final bool unlocked;
  final double size;
  final bool animate;
  const BadgeArt(
    this.b, {
    super.key,
    this.unlocked = true,
    this.size = 64,
    this.animate = true,
  });

  /// Progress (0..1) of the still frame, for art that is empty or dim at its end.
  static const _rest = {
    'signs_master': 0.25,
    'exam_pass': 0.5,
    'speedster': 0.25,
  };

  static const _grey = ColorFilter.matrix([
    0.33, 0.33, 0.33, 0, 0, //
    0.33, 0.33, 0.33, 0, 0,
    0.33, 0.33, 0.33, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final art = Lottie.asset(
      'assets/lottie/${b.id}.json',
      width: size * 0.78,
      height: size * 0.78,
      // still badges show a frame where the art is fully drawn
      controller: unlocked && animate
          ? null
          : AlwaysStoppedAnimation(_rest[b.id] ?? 1.0),
    );
    final grey = Theme.of(context).disabledColor;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: unlocked
                    ? [
                        b.color.withValues(alpha: 0.10),
                        b.color.withValues(alpha: 0.32),
                      ]
                    : [
                        grey.withValues(alpha: 0.05),
                        grey.withValues(alpha: 0.12),
                      ],
              ),
              border: Border.all(
                color: unlocked ? b.color : grey.withValues(alpha: 0.4),
                width: size / 22,
              ),
              boxShadow: unlocked
                  ? [
                      BoxShadow(
                        color: b.color.withValues(alpha: 0.45),
                        blurRadius: size / 5,
                      ),
                    ]
                  : null,
            ),
            child: const SizedBox.expand(),
          ),
          if (unlocked)
            art
          else
            Opacity(
              opacity: 0.35,
              child: ColorFiltered(colorFilter: _grey, child: art),
            ),
          if (!unlocked)
            Positioned(
              right: -2,
              bottom: -2,
              child: CircleAvatar(
                radius: size / 7,
                backgroundColor: Theme.of(context).colorScheme.surface,
                child: Icon(Icons.lock_rounded, size: size / 6, color: grey),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bottom sheet with the badge big and looping.
void showBadgeSheet(
  BuildContext context,
  BadgeDef b,
  bool unlocked,
  Lang lang,
) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BadgeArt(b, unlocked: unlocked, size: 150),
            const SizedBox(height: 20),
            Text(
              lang == Lang.fr ? b.titleFr : b.titleEn,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              lang == Lang.fr ? b.descFr : b.descEn,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Theme.of(c).hintColor),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Celebration popup, one per newly unlocked badge.
Future<void> showBadgesUnlocked(
  BuildContext context,
  List<BadgeDef> badges,
) async {
  final lang = AppScope.read(context).lang;
  final s = S(lang);
  for (final b in badges) {
    if (!context.mounted) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: s.cont,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 550),
      transitionBuilder: (c, a, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
        child: FadeTransition(opacity: a, child: child),
      ),
      pageBuilder: (c, _, _) => Center(
        child: Material(
          color: Colors.transparent,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              IgnorePointer(
                child: Lottie.asset(
                  'assets/lottie/glow.json',
                  width: 360,
                  height: 360,
                ),
              ),
              Container(
                width: 300,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                decoration: BoxDecoration(
                  color: Theme.of(c).colorScheme.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: b.color, width: 3),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.badgeUnlocked,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: b.color,
                      ),
                    ),
                    const SizedBox(height: 16),
                    BadgeArt(b, size: 140),
                    const SizedBox(height: 18),
                    Text(
                      lang == Lang.fr ? b.titleFr : b.titleEn,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lang == Lang.fr ? b.descFr : b.descEn,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(c).hintColor),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: b.color),
                      onPressed: () => Navigator.of(c).pop(),
                      child: Text(s.cont),
                    ),
                  ],
                ),
              ),
              IgnorePointer(
                child: Lottie.asset(
                  'assets/lottie/confetti.json',
                  width: 380,
                  height: 380,
                  repeat: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
