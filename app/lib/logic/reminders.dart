import '../data/question.dart';
import 'exam_goal.dart';
import 'profile.dart';

/// One local notification to schedule.
class Reminder {
  final int id;
  final DateTime when;
  final String body;
  const Reminder(this.id, this.when, this.body);

  @override
  String toString() => '$when $body';
}

/// The reminders of the next [days] days, decided on the phone from the
/// player's state. Rescheduled at every launch and after every activity,
/// since a scheduled notification cannot check later whether they played.
List<Reminder> planReminders({
  required DateTime now,
  required Lang lang,
  required int hour,
  required String? lastActiveDay, // yyyy-mm-dd, null if never played
  required int streak,
  required DateTime? exam,
  required int unmastered,
  required bool ready,
  List<DateTime> dueDates = const [],
  int days = 7,
}) {
  final fr = lang == Lang.fr;
  final last = lastActiveDay == null ? null : DateTime.parse(lastActiveDay);
  final out = <Reminder>[];
  for (var d = 0; d < days; d++) {
    final day = DateTime(now.year, now.month, now.day + d);
    if (d == 0 && lastActiveDay == Profile.dayKey(now)) continue; // played
    // days since the player last played, as seen on that day
    final absence = last == null ? d + 1 : ExamGoal.daysLeft(day, last);

    String? body;
    var when = DateTime(day.year, day.month, day.day, hour);
    final left = exam == null ? null : ExamGoal.daysLeft(exam, day);
    if (left != null && left < 0) break; // exam passed: stop nagging
    if (left == 0) {
      when = DateTime(day.year, day.month, day.day, 8); // good luck, morning
      body = fr
          ? 'C\'est le grand jour ! Feu est au vert pour toi. Bonne chance 🟢'
          : 'Big day! Feu is green for you. Good luck 🟢';
    } else if (left == 1) {
      body = fr
          ? 'Ton G1, c\'est demain ! Une dernière révision ? Feu croit en toi 💪'
          : 'Your G1 is tomorrow! One last review? Feu believes in you 💪';
    } else {
      // anti-spam: past 4 days away, only every 3rd day
      if (absence > 4 && absence % 3 != 0) continue;
      final due = dueDates.where((t) => !t.isAfter(when)).length;
      body = _tease(
        fr,
        due: due,
        d: day.day,
        absence: absence,
        streak: streak,
        left: left,
        unmastered: unmastered,
        ready: ready,
      );
    }
    if (!when.isAfter(now)) continue;
    out.add(Reminder(out.length, when, body));
  }
  return out;
}

String _tease(
  bool fr, {
  required int due,
  required int d,
  required int absence,
  required int streak,
  required int? left,
  required int unmastered,
  required bool ready,
}) {
  String pick(List<String> l) => l[d % l.length]; // varies day by day
  // regular players get a concrete rendezvous; long absences keep the guilt trip
  if (due > 0 && absence < 3 && !(left != null && ready)) {
    return fr
        ? '$due question${due > 1 ? 's sont prêtes' : ' est prête'} à monter d\'une étape. Feu t\'attend 🚦'
        : '$due question${due > 1 ? 's are' : ' is'} ready to move up a step. Feu is waiting 🚦';
  }
  if (left != null) {
    if (ready) {
      return fr
          ? 'Tu te crois prêt ? Feu veut une preuve. Un petit examen blanc ? 😏'
          : 'Think you\'re ready? Feu wants proof. A quick mock exam? 😏';
    }
    if (absence >= 3) {
      return fr
          ? '$absence jours sans réviser, et ton G1 est dans $left jours. Feu transpire pour toi. 😬'
          : '$absence days without studying, and your G1 is in $left days. Feu is sweating for you. 😬';
    }
    return pick(
      fr
          ? [
              'J-$left et $unmastered questions pas encore maîtrisées. Feu klaxonne. 📯',
              'Ton G1 est dans $left jours. Feu, lui, ne te laisserait pas encore passer. 🚦',
              '$unmastered questions te séparent du feu vert. Tu comptes les apprendre le jour J ? 🤨',
              'J-$left. Feu a regardé ta progression… il est resté à l\'orange. 🟠',
            ]
          : [
              '$left days left and $unmastered questions not mastered yet. Feu honks. 📯',
              'Your G1 is in $left days. Feu wouldn\'t let you through yet. 🚦',
              '$unmastered questions stand between you and the green light. Planning to learn them on exam day? 🤨',
              '$left days left. Feu checked your progress… and stayed on amber. 🟠',
            ],
    );
  }
  if (absence >= 3) {
    return fr
        ? '$absence jours sans toi. Feu commence à rouiller. 🔩'
        : '$absence days without you. Feu is starting to rust. 🔩';
  }
  if (absence == 1 && streak > 1) {
    return fr
        ? 'Ta série de $streak jours va caler… 🚗💨'
        : 'Your $streak-day streak is about to stall… 🚗💨';
  }
  return pick(
    fr
        ? [
            '🚦 Feu est passé au rouge en t\'attendant.',
            'Feu t\'attend au feu rouge depuis ce matin. 🙄',
          ]
        : [
            '🚦 Feu turned red waiting for you.',
            'Feu has been waiting at the red light all day. 🙄',
          ],
  );
}
