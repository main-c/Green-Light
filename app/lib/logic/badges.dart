import 'package:flutter/material.dart';

import 'profile.dart';

/// Values the badge rules look at.
class BadgeContext {
  final Profile profile;
  final int masteredSigns, totalSigns, masteredRules, totalRules;
  final int streak;

  const BadgeContext({
    required this.profile,
    required this.masteredSigns,
    required this.totalSigns,
    required this.masteredRules,
    required this.totalRules,
    required this.streak,
  });
}

class BadgeDef {
  final String id;
  final Color color;
  final String titleFr, titleEn, descFr, descEn;
  final bool Function(BadgeContext c) unlocked;

  const BadgeDef({
    required this.id,
    required this.color,
    required this.titleFr,
    required this.titleEn,
    required this.descFr,
    required this.descEn,
    required this.unlocked,
  });
}

final List<BadgeDef> allBadges = [
  BadgeDef(
    id: 'first_step',
    color: const Color(0xFF4CAF50),
    titleFr: 'Premier pas',
    titleEn: 'First step',
    descFr: 'Terminer une première activité',
    descEn: 'Finish your first activity',
    unlocked: (c) =>
        c.profile.sessionsDone +
            c.profile.flashcardsDone +
            c.profile.exams.length >
        0,
  ),
  BadgeDef(
    id: 'hundred',
    color: const Color(0xFFFFA000),
    titleFr: 'Centurion',
    titleEn: 'Centurion',
    descFr: 'Répondre à 100 questions',
    descEn: 'Answer 100 questions',
    unlocked: (c) => c.profile.answered >= 100,
  ),
  BadgeDef(
    id: 'combo10',
    color: const Color(0xFFFF5722),
    titleFr: 'En feu',
    titleEn: 'On fire',
    descFr: '10 bonnes réponses d\'affilée',
    descEn: '10 correct answers in a row',
    unlocked: (c) => c.profile.bestCombo >= 10,
  ),
  BadgeDef(
    id: 'streak3',
    color: const Color(0xFF7C4DFF),
    titleFr: 'Régulier',
    titleEn: 'Consistent',
    descFr: '3 jours d\'affilée',
    descEn: '3 days in a row',
    unlocked: (c) => c.streak >= 3,
  ),
  BadgeDef(
    id: 'streak7',
    color: const Color(0xFFE91E63),
    titleFr: 'Semaine parfaite',
    titleEn: 'Perfect week',
    descFr: '7 jours d\'affilée',
    descEn: '7 days in a row',
    unlocked: (c) => c.streak >= 7,
  ),
  BadgeDef(
    id: 'signs_master',
    color: const Color(0xFFF44336),
    titleFr: 'Maître des panneaux',
    titleEn: 'Sign master',
    descFr: 'Maîtriser tous les panneaux',
    descEn: 'Master every sign',
    unlocked: (c) => c.totalSigns > 0 && c.masteredSigns == c.totalSigns,
  ),
  BadgeDef(
    id: 'rules_master',
    color: const Color(0xFF2196F3),
    titleFr: 'Pro du code',
    titleEn: 'Rules pro',
    descFr: 'Maîtriser toutes les règles',
    descEn: 'Master every rule',
    unlocked: (c) => c.totalRules > 0 && c.masteredRules == c.totalRules,
  ),
  BadgeDef(
    id: 'exam_pass',
    color: const Color(0xFF009688),
    titleFr: 'Reçu !',
    titleEn: 'Passed!',
    descFr: 'Réussir un examen blanc',
    descEn: 'Pass a mock exam',
    unlocked: (c) => c.profile.exams.any((e) => e.passed),
  ),
  BadgeDef(
    id: 'exam_perfect',
    color: const Color(0xFFFFC107),
    titleFr: 'Sans faute',
    titleEn: 'Flawless',
    descFr: '40/40 à un examen blanc',
    descEn: '40/40 on a mock exam',
    unlocked: (c) => c.profile.exams.any((e) => e.perfect),
  ),
  BadgeDef(
    id: 'survivor',
    color: const Color(0xFFD81B60),
    titleFr: 'Survivant',
    titleEn: 'Survivor',
    descFr: '30 points en mode Survie',
    descEn: 'Score 30 in Survival',
    unlocked: (c) => c.profile.bestSurvival >= 30,
  ),
  BadgeDef(
    id: 'speedster',
    color: const Color(0xFF00BCD4),
    titleFr: 'Éclair',
    titleEn: 'Lightning',
    descFr: '15 points en Contre la montre',
    descEn: 'Score 15 in Time attack',
    unlocked: (c) => c.profile.bestTimed >= 15,
  ),
  BadgeDef(
    id: 'ready',
    color: const Color(0xFFFF9800),
    titleFr: 'Prêt pour le G1',
    titleEn: 'G1 ready',
    descFr: 'Tout maîtriser + 3 examens réussis de suite',
    descEn: 'Master all + pass 3 exams in a row',
    unlocked: (c) =>
        c.masteredSigns == c.totalSigns &&
        c.masteredRules == c.totalRules &&
        c.profile.examPassStreak >= 3,
  ),
];
