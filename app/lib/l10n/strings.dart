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
  String get boxes => _t('Boîtes de mémorisation', 'Memory boxes');
  String get boxesHelp => _t(
    'Chaque bonne réponse fait monter la question d\'une boîte, quand elle revient à son heure : répondre juste trop tôt ne compte pas. Une erreur la renvoie à la boîte 1. Boîte 5 = maîtrisée.',
    'Each correct answer moves a question up one box when it comes back on time: answering early does not count. A mistake sends it back to box 1. Box 5 = mastered.',
  );
  String get newCards => _t('Nouvelles', 'New');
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
          '100 % hors ligne : aucun serveur, aucun compte',
          'Aucun SDK d\'analyse, de pistage ou de publicité',
          'Progression stockée localement sur l\'appareil, jamais transmise',
        ]
      : const [
          '100% offline: no server, no account',
          'No analytics, tracking or advertising SDK',
          'Progress stored locally on the device, never transmitted',
        ];
  String get sourceTitle => _t('Source des questions', 'Question source');
  String get creatorTitle => _t('Créateur', 'Creator');
  String get portfolio => _t('Portfolio', 'Portfolio');
  String get contact => _t('Contact', 'Contact');
  String get licenses => _t('Licences', 'Licenses');
}
