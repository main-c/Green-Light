import '../data/question.dart';
import '../logic/exam_goal.dart';
import '../logic/quiz_controller.dart';

/// All UI texts in French and English.
class S {
  final Lang lang;
  const S(this.lang);

  String _t(String fr, String en) => lang == Lang.fr ? fr : en;

  // general
  String get appName => 'Green Light';
  String get home => _t('Accueil', 'Home');
  String get progress => _t('Progrès', 'Progress');
  String get settings => _t('Réglages', 'Settings');
  String get cont => _t('Continuer', 'Continue');
  String get next => _t('Suivante', 'Next');
  String get finish => _t('Terminer', 'Finish');
  String get quit => _t('Quitter', 'Quit');
  String get cancel => _t('Annuler', 'Cancel');
  String get backHome => _t('Retour à l\'accueil', 'Back home');
  String get nextSession => _t('Session suivante', 'Next session');
  String get nextSet => _t('Série suivante', 'Next set');
  String get newExam => _t('Nouvel examen', 'New exam');
  String get retryExam => _t('Retenter l\'examen', 'Retake the exam');
  String get beatRecord => _t('Battre mon record', 'Beat my record');
  String get keepReviewing => _t('Continuer les révisions', 'Keep reviewing');
  String get signs => _t('Panneaux', 'Signs');
  String get rules => _t('Code de la route', 'Rules of the road');
  String get signQuestion =>
      _t('Que signifie ce panneau ?', 'What does this sign mean?');
  String levelN(int n) => _t('Niveau $n', 'Level $n');
  String daysStreak(int n) => _t('$n j', '$n d');

  // home
  String get hello => _t('On roule ?', 'Ready to roll?');
  String waiting(int n) => n > 0
      ? _t(
          '$n questions t\'attendent aujourd\'hui',
          '$n questions waiting for you today',
        )
      : _t('Tout est à jour, bravo !', 'All caught up, well done!');
  String xpLine(int xp, int left) =>
      _t('$xp XP · encore $left XP', '$xp XP · $left XP to go');
  String get dailySession => _t('Session du jour', 'Daily session');
  String dailyInfo(int due, int fresh) => due > 0
      ? _t('$due à revoir · $fresh nouvelles', '$due to review · $fresh new')
      : fresh > 0
      ? _t('Découvrez de nouvelles questions', 'Discover new questions')
      : _t(
          'Tout est à jour, renforcez vos acquis',
          'All caught up, strengthen your memory',
        );
  String get start => _t('Démarrer', 'Start');
  String get readiness => _t('Prêt pour le G1', 'G1 readiness');
  String get readyYes => _t(
    'Vous êtes prêt ! Allez réussir votre G1 🎉',
    'You\'re ready! Go ace your G1 🎉',
  );
  String get modes => _t('Modes de jeu', 'Game modes');
  String get todayDone => _t('Objectif du jour atteint', 'Daily goal reached');

  // progress story: what moved today, what waits tomorrow
  String _pl(int n, String one, String many) => n > 1 ? many : one;
  String onTheWay(int going, int mastered) => _t(
    '$going en route · $mastered ${_pl(mastered, 'maîtrisée', 'maîtrisées')}',
    '$going on the way · $mastered mastered',
  );
  String onTheWayShort(int going) => _t('$going en route', '$going on the way');
  String gainToday(int pts) => _t('+$pts % aujourd\'hui', '+$pts % today');
  String get thisSession => _t('Cette session', 'This session');
  String climbed(int n) => n == 0
      ? _t(
          'Aucune question n\'a monté cette fois',
          'No question moved up this time',
        )
      : _t(
          '$n ${_pl(n, 'question a monté', 'questions ont monté')} d\'une étape',
          '$n ${_pl(n, 'question', 'questions')} moved up a step',
        );
  String dropped(int n) => _t(
    '$n ${_pl(n, 'question est repartie', 'questions sont reparties')} de l\'étape 1',
    '$n ${_pl(n, 'question', 'questions')} went back to step 1',
  );
  String readinessMove(int from, int to) =>
      _t('Prêt pour le G1 : $from % → $to %', 'G1 readiness: $from % → $to %');
  String streakDays(int n) => _t(
    'Série : $n ${_pl(n, 'jour', 'jours')}',
    'Streak: $n ${_pl(n, 'day', 'days')}',
  );
  String examsTowardReady(int k) => _t(
    'Examens blancs réussis d\'affilée : $k/3 pour être prêt',
    'Mock exams passed in a row: $k/3 to be ready',
  );
  String get tomorrow => _t('Demain', 'Tomorrow');
  String tomorrowReviews(int n, int toMaster) => n == 0
      ? _t(
          'Pas de révision prévue : découvre de nouvelles questions 🆕',
          'No review planned: discover new questions 🆕',
        )
      : _t(
          '$n ${_pl(n, 'révision t\'attend', 'révisions t\'attendent')}'
              '${toMaster > 0 ? ' · $toMaster ${_pl(toMaster, 'deviendra maîtrisée', 'deviendront maîtrisées')} ⭐' : ''}',
          '$n ${_pl(n, 'review is', 'reviews are')} waiting'
              '${toMaster > 0 ? ' · $toMaster will become mastered ⭐' : ''}',
        );
  String firstMasteryIn(int days) => days <= 1
      ? _t(
          'Ta première question maîtrisée, c\'est pour demain 🏁',
          'Your first mastered question is due tomorrow 🏁',
        )
      : _t(
          'Ta première question maîtrisée : dans $days jours, si tu reviens chaque jour',
          'Your first mastered question: in $days days, if you come back daily',
        );
  String discoveredMany(int n) => _t(
    'Tu as découvert $n questions aujourd\'hui 🔥 Feu est impressionné… et un peu inquiet pour tes révisions de demain 😅',
    'You discovered $n questions today 🔥 Feu is impressed… and a bit worried about tomorrow\'s reviews 😅',
  );
  String get feuSeeYou =>
      _t('« Je compte sur toi. » — Feu 🚦', '"I\'m counting on you." — Feu 🚦');
  String get keepGoingMore =>
      _t('Continuer : 15 de plus', 'Keep going: 15 more');
  String get wantMore => _t(
    'Envie de continuer ? Rien ne t\'arrête 💪',
    'Want more? Nothing\'s stopping you 💪',
  );

  // the road to the G1
  String get road => _t('La route du G1', 'The road to the G1');
  List<String> get stageNames => lang == Lang.fr
      ? const [
          'Piéton',
          'Passager',
          'Clignotant',
          'Rétroviseur',
          'Rond-point',
          'Zone scolaire',
          'Autoroute',
          'Conduite de nuit',
          'Sous la pluie',
          'Route d\'hiver',
          'L\'examinateur',
          'Feu vert',
        ]
      : const [
          'Pedestrian',
          'Passenger',
          'Turn signal',
          'Mirror check',
          'Roundabout',
          'School zone',
          'Highway',
          'Night drive',
          'In the rain',
          'Winter road',
          'The examiner',
          'Green light',
        ];
  String stageName(int i) => stageNames[i % stageNames.length];
  String stageLabel(int i, int total) =>
      _t('Étape ${i + 1}/$total', 'Stage ${i + 1}/$total');
  String stageProgress(int done, int total) =>
      _t('$done/$total réussies', '$done/$total answered right');
  String stageGoldProgress(int mastered, int total) =>
      _t('$mastered/$total maîtrisées', '$mastered/$total mastered');
  String get stageUpcoming => _t('À venir', 'Coming up');
  String get stageDone => _t('Terminée', 'Done');
  String get stageGold => _t('Dorée ⭐', 'Gold ⭐');
  String get roadDone => _t(
    'Route terminée ! Rends chaque étape dorée ⭐',
    'Road complete! Now turn every stage gold ⭐',
  );
  String stageFinished(int i) => _t(
    'Étape ${i + 1} « ${stageName(i)} » terminée ! 🎉',
    'Stage ${i + 1} "${stageName(i)}" done! 🎉',
  );
  String stagesFinished(int n) =>
      _t('$n étapes terminées d\'un coup ! 🚀', '$n stages done in one go! 🚀');
  String stageOnTheWay(int i, int done, int total) => _t(
    'Étape ${i + 1} « ${stageName(i)} » : $done/$total',
    'Stage ${i + 1} "${stageName(i)}": $done/$total',
  );
  String stageTurnedGold(int i) => _t(
    'Étape ${i + 1} « ${stageName(i)} » dorée ⭐',
    'Stage ${i + 1} "${stageName(i)}" turned gold ⭐',
  );
  String goldLeft(int i, int left) => _t(
    'Étape ${i + 1} : encore $left ${_pl(left, 'question à maîtriser', 'questions à maîtriser')} avant l\'or ⭐',
    'Stage ${i + 1}: $left more to master for gold ⭐',
  );

  // "how it works" sheet
  String get howItWorks => _t('Comment ça marche', 'How it works');
  List<String> get howItWorksLines => lang == Lang.fr
      ? const [
          '🪜 Chaque question monte de 5 étapes. Une bonne réponse = une étape de plus.',
          '⏳ Les révisions s\'espacent : 5 min → 1 jour → 2 jours → 4 jours → 8 jours. Ton cerveau retient mieux ce qu\'il a failli oublier 🧠',
          '⭐ À la 5ᵉ étape, la question est maîtrisée. Compte environ une semaine pour la première : c\'est normal.',
          '↩️ Une erreur ? La question repart à l\'étape 1. Feu ne pardonne pas 😏',
          '🛣️ La route du G1 : 12 étapes. Une étape est terminée quand chaque question a été réussie une fois, dorée ⭐ quand toutes sont maîtrisées.',
          '🆕 Tu peux découvrir autant de nouvelles questions que tu veux, quand tu veux.',
          '📈 Prêt pour le G1 = 75 % ta mémorisation + 25 % tes 3 derniers examens blancs.',
        ]
      : const [
          '🪜 Each question climbs 5 steps. A right answer = one step up.',
          '⏳ Reviews get spaced out: 5 min → 1 day → 2 days → 4 days → 8 days. Your brain keeps what it almost forgot 🧠',
          '⭐ At step 5 the question is mastered. Expect about a week for the first one: that\'s normal.',
          '↩️ A mistake? Back to step 1. Feu doesn\'t forgive 😏',
          '🛣️ The road to the G1: 12 stages. A stage is done once each question was answered right, gold ⭐ once all are mastered.',
          '🆕 Discover as many new questions as you like, whenever you like.',
          '📈 G1 readiness = 75 % your memory + 25 % your last 3 mock exams.',
        ];

  // modes
  String get learn => _t('Apprendre', 'Learn');
  String get learnDesc => _t('Cartes mémoire', 'Flashcards');
  String get exam => _t('Examen blanc', 'Mock exam');
  String get examDesc => _t('20 + 20 questions', '20 + 20 questions');
  String get survival => _t('Survie', 'Survival');
  String get timed => _t('Contre la montre', 'Time attack');
  String get mistakes => _t('Mes erreurs', 'My mistakes');
  String mistakesDesc(int n) => n == 0
      ? _t('Aucune erreur 👌', 'No mistakes 👌')
      : _t('$n à corriger', '$n to fix');
  String get practiceSigns => _t('Panneaux', 'Signs');
  String get practiceRules => _t('Règles', 'Rules');
  String best(int n) => _t('Record : $n', 'Best: $n');

  // quiz
  String get correct => _t('Bonne réponse !', 'Correct!');
  String get wrong => _t('Mauvaise réponse', 'Wrong answer');
  String get theAnswerIs => _t('La bonne réponse :', 'Correct answer:');
  String get quitTitle => _t('Quitter la partie ?', 'Quit this game?');
  String get quitBody => _t(
    'Vos réponses déjà données sont enregistrées.',
    'Answers you already gave are saved.',
  );
  String get noMistakes => _t(
    'Aucune erreur à corriger. Continuez comme ça !',
    'No mistakes to fix. Keep it up!',
  );
  String get examHint => _t(
    'Pas de correction avant la fin, comme le vrai test.',
    'No feedback until the end, like the real test.',
  );
  // exam goal
  String get examQuestion =>
      _t('Quand passes-tu ton G1 ?', 'When is your G1 test?');
  String get examPitch => _t(
    'Feu adaptera tes révisions à ta date… et te rappellera à l\'ordre 😏',
    'Feu will fit your reviews to your date… and keep you in line 😏',
  );
  String get pickDate => _t('Choisir ma date', 'Pick my date');
  String get notSure => _t('Je ne sais pas encore', 'I don\'t know yet');
  String daysLeft(int n) => _t('J-$n', '$n days left');
  String get examToday =>
      _t('C\'est aujourd\'hui ! Bonne chance 🍀', 'It\'s today! Good luck 🍀');
  String get examPassedQ => _t(
    'Ton examen est passé. Nouvelle date ?',
    'Your exam date has passed. New date?',
  );
  String pace(Pace p) => switch (p) {
    Pace.ready => _t('🟢 Prêt', '🟢 Ready'),
    Pace.ahead => _t('🟢 En avance', '🟢 Ahead'),
    Pace.onTrack => _t('🟡 Dans les temps', '🟡 On track'),
    Pace.late => _t('🔴 En retard', '🔴 Behind'),
  };
  String perDay(int n) => _t(
    '≈ $n questions à maîtriser par jour',
    '≈ $n questions to master per day',
  );
  String get readyCheck => _t(
    'Fais un examen blanc pour le confirmer',
    'Take a mock exam to confirm it',
  );
  String get examSection => _t('Examen et rappels', 'Exam & reminders');
  String get examDateLabel => _t('Date du G1', 'G1 date');
  String get notSet => _t('Non définie', 'Not set');
  String get remindersLabel => _t('Rappels quotidiens', 'Daily reminders');
  String get reminderTime => _t('Heure du rappel', 'Reminder time');

  /// Feu's silent wave after 30 s without an answer.
  String idleTease(int i) => (lang == Lang.fr
      ? const [
          'Je ne te presse pas… mais un peu quand même 😏',
          'Tu réfléchis ou tu fais une sieste ? 🤔',
          'Prends ton temps. Le G1, lui, ne t\'attendra pas 😌',
        ]
      : const [
          'No pressure… well, a little 😏',
          'Thinking or napping? 🤔',
          'Take your time. The G1 won\'t wait for you 😌',
        ])[i % 3];

  /// Notification 15 min after leaving the app in the middle of a game.
  String sessionWaiting({
    required int left,
    required QuizMode mode,
    required int variant,
  }) {
    if (mode == QuizMode.survival || mode == QuizMode.timed) {
      return _t(
        'Ta partie est en pause. Feu garde ta place… pas éternellement. 😏',
        'Your game is paused. Feu is saving your spot… not forever. 😏',
      );
    }
    if (mode == QuizMode.exam) {
      return _t(
        'Ton examen blanc t\'attend… le vrai, lui, ne fera pas de pause. 😏',
        'Your mock exam is waiting… the real one won\'t pause for you. 😏',
      );
    }
    return variant.isEven
        ? _t(
            '🚦 Ta session t\'attend : encore $left questions. Feu fait semblant de ne pas compter. 😏',
            '🚦 Your session is waiting: $left questions left. Feu pretends not to count. 😏',
          )
        : _t(
            'Tu as laissé Feu en plein carrefour avec $left questions. Il klaxonne poliment. 📯',
            'You left Feu in the middle of a crossroads with $left questions. He honks politely. 📯',
          );
  }

  String get switchLang => _t('Voir en anglais', 'See in French');

  // flashcards
  String get tapToReveal =>
      _t('Touchez pour voir la réponse', 'Tap to reveal the answer');
  String get didntKnow => _t('Je ne savais pas', 'I didn\'t know');
  String get knew => _t('Je savais', 'I knew it');

  // results
  String get greatJob => _t('Bien joué !', 'Great job!');
  String get keepGoing =>
      _t('Continuez, ça rentre !', 'Keep going, it\'s sinking in!');
  String get examPassed => _t('Examen réussi !', 'Exam passed!');
  String get examFailed => _t('Examen échoué', 'Exam failed');
  String get examRule => _t(
    'Il faut au moins 16/20 dans chaque section.',
    'You need at least 16/20 in each section.',
  );
  String get newRecord => _t('Nouveau record !', 'New record!');
  String get toReview => _t('À revoir', 'To review');
  String get badgeUnlocked => _t('BADGE DÉBLOQUÉ !', 'BADGE UNLOCKED!');
  String get newBadges => _t('Badges débloqués', 'Badges unlocked');
  String get bestCombo => _t('Meilleur combo', 'Best combo');
  String get perfect => _t('Sans faute ! 🎯', 'Perfect! 🎯');

  // progress
  String get mastered => _t('maîtrisées', 'mastered');
  String get patch => _t('correctif', 'patch');
  String get traps => _t('Tes pièges', 'Your traps');
  String trapTease(int n) => n >= 3
      ? _t(
          'Ratée $n fois… Feu commence à s\'inquiéter 😬',
          'Missed $n times… Feu is getting worried 😬',
        )
      : _t('Ratée $n fois', 'Missed $n times');
  String get reviewMistakes => _t('Revoir mes erreurs', 'Review my mistakes');
  String get stats => _t('Statistiques', 'Statistics');
  String get answered => _t('Réponses', 'Answers');
  String get accuracy => _t('Précision', 'Accuracy');
  String get examsPassed => _t('Examens réussis', 'Exams passed');
  String get badges => _t('Badges', 'Badges');
  String get allQuestions => _t('Toutes les questions', 'All questions');
  String get filterAll => _t('Toutes', 'All');
  String get filterMistakes => _t('Erreurs', 'Mistakes');
  String get filterMastered => _t('Maîtrisées', 'Mastered');
  String get filterNew => _t('Jamais vues', 'Unseen');
  String get lastExams => _t('Derniers examens', 'Recent exams');
  String get noExams =>
      _t('Aucun examen blanc pour l\'instant.', 'No mock exam yet.');

  // settings
  String get language => _t('Langue', 'Language');
  String get haptics => _t('Vibrations', 'Vibrations');
  String get sounds => _t('Sons', 'Sounds');
  String get resetProgress =>
      _t('Réinitialiser la progression', 'Reset progress');
  String get resetConfirm => _t(
    'Toute votre progression (questions, XP, badges) sera effacée.',
    'All your progress (questions, XP, badges) will be erased.',
  );
  String get reset => _t('Réinitialiser', 'Reset');
  String get about => _t('À propos', 'About');
  String get aboutBody => _t(
    'Questions de pratique tirées des tests G1 d\'apnatoronto.com. App non officielle, sans lien avec le ministère des Transports de l\'Ontario (MTO) : révisez aussi le Guide officiel du conducteur.',
    'Practice questions from apnatoronto.com G1 tests. Unofficial app, not affiliated with the Ontario Ministry of Transportation (MTO): also study the Official MTO Driver\'s Handbook.',
  );
  String get slogan =>
      _t('Ton feu vert pour le G1', 'Your green light for the G1');
  String get privacyTitle => _t('Confidentialité', 'Privacy');
  List<String> get privacyPoints => lang == Lang.fr
      ? const [
          'Aucun compte ; le seul accès réseau sert aux mises à jour de l\'app',
          'Aucune publicité, aucun pistage',
          'Progression stockée localement sur l\'appareil, jamais transmise',
        ]
      : const [
          'No account; the only network access is for app updates',
          'No ads, no tracking',
          'Progress stored locally on the device, never transmitted',
        ];
  String get sourceTitle => _t('Source des questions', 'Question source');
  String get creatorTitle => _t('Créateur', 'Creator');
  String get portfolio => _t('Portfolio', 'Portfolio');
  String get contact => _t('Contact', 'Contact');
  String get licenses => _t('Licences', 'Licenses');
}
