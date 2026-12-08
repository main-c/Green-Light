import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/exam_goal.dart';
import '../theme.dart';
import 'feu.dart';

/// Date picker for the G1 exam (today .. one year ahead).
Future<void> pickExamDate(BuildContext context) async {
  final app = AppScope.read(context);
  final today = DateUtils.dateOnly(app.now);
  final date = await showDatePicker(
    context: context,
    initialDate:
        app.settings.examDate != null && !app.settings.examDate!.isBefore(today)
        ? app.settings.examDate!
        : today.add(const Duration(days: 30)),
    firstDate: today,
    lastDate: today.add(const Duration(days: 365)),
  );
  if (date == null) return;
  app.setExamDate(date);
  // a good moment to ask for the notification permission
  if (app.settings.reminders) await app.setReminders(true);
}

/// First-launch question: "when is your G1?".
Future<void> askExamDate(BuildContext context) async {
  final app = AppScope.read(context);
  final s = S(app.lang);
  final pick = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Feu(mood: FeuMood.think, height: 130),
            const SizedBox(height: 8),
            Text(
              s.examQuestion,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              s.examPitch,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.pal.muted),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(c, true),
              icon: const Icon(Icons.event_rounded),
              label: Text(s.pickDate),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(s.notSure),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted) return;
  app.markExamDateAsked(); // asked once, whatever the answer
  if (pick == true) await pickExamDate(context);
}

/// Home card: the countdown to the exam, or the invitation to set it.
class ExamCountdownCard extends StatelessWidget {
  const ExamCountdownCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    final pal = context.pal;
    final left = app.examDaysLeft;
    final pace = app.pace;

    final String title;
    String? subtitle;
    if (left == null) {
      title = s.examQuestion;
      subtitle = s.examPitch;
    } else if (left < 0) {
      title = s.examPassedQ;
    } else if (left == 0) {
      title = s.examToday;
    } else {
      title = s.daysLeft(left);
      subtitle = pace == Pace.ready
          ? s.readyCheck
          : s.perDay(ExamGoal.perDay(app.unmasteredCount, left));
    }

    return Material(
      color: pal.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: pal.border, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => pickExamDate(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.flag_rounded, size: 30, color: AppColors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 13, color: pal.muted),
                      ),
                  ],
                ),
              ),
              if (pace != null && left != null && left > 0)
                Text(
                  s.pace(pace),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              if (left == null || left < 0)
                Icon(Icons.chevron_right_rounded, color: pal.muted),
            ],
          ),
        ),
      ),
    );
  }
}
