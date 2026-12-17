import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/question.dart';
import '../../l10n/strings.dart';
import '../../logic/app_state.dart';
import '../../logic/reminder_service.dart';
import '../theme.dart';
import '../widgets/exam_date.dart';
import '../widgets/feu.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _reset(BuildContext context, S s) async {
    final app = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.resetProgress),
        content: Text(s.resetConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.pal.danger,
              minimumSize: const Size(80, 44),
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(s.reset),
          ),
        ],
      ),
    );
    if (ok == true) await app.resetProgress();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = S(app.lang);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text(
                s.settings,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.language,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<Lang>(
                          segments: const [
                            ButtonSegment(
                              value: Lang.fr,
                              label: Text('Français'),
                            ),
                            ButtonSegment(
                              value: Lang.en,
                              label: Text('English'),
                            ),
                          ],
                          selected: {app.lang},
                          onSelectionChanged: (v) => app.setLang(v.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text(
                        s.sounds,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      secondary: const Icon(Icons.volume_up_rounded),
                      value: app.settings.sounds,
                      onChanged: app.setSounds,
                    ),
                    if (!kIsWeb)
                      SwitchListTile(
                        title: Text(
                          s.haptics,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        secondary: const Icon(Icons.vibration_rounded),
                        value: app.settings.haptics,
                        onChanged: app.setHaptics,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.flag_rounded),
                      title: Text(
                        s.examDateLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        app.settings.examDate == null
                            ? s.notSet
                            : MaterialLocalizations.of(context)
                                  .formatMediumDate(app.settings.examDate!),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => pickExamDate(context),
                    ),
                    if (ReminderService.supported) ...[
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.notifications_active_outlined,
                        ),
                        title: Text(
                          s.remindersLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        value: app.settings.reminders,
                        onChanged: app.setReminders,
                      ),
                      if (app.settings.reminders)
                        ListTile(
                          leading: const Icon(Icons.schedule_rounded),
                          title: Text(s.reminderTime),
                          trailing: Text(
                            '${app.settings.reminderHour}:00',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          onTap: () async {
                            final t = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(
                                hour: app.settings.reminderHour,
                                minute: 0,
                              ),
                            );
                            if (t != null) app.setReminderHour(t.hour);
                          },
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.restart_alt_rounded,
                    color: context.pal.danger,
                  ),
                  title: Text(
                    s.resetProgress,
                    style: TextStyle(
                      color: context.pal.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => _reset(context, s),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(
                    s.about,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "About" page: what the app is, privacy, question source, author.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S(AppScope.of(context).lang);
    final pal = context.pal;
    return Scaffold(
      appBar: AppBar(title: Text(s.about)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              // ---- header
              const Center(child: Feu(mood: FeuMood.happy, height: 120)),
              const SizedBox(height: 6),
              const Text(
                'Green Light',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              Text(
                s.slogan,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: pal.warning,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              FutureBuilder<int?>(
                future: _patchNumber,
                builder: (context, snap) => Text(
                  snap.data == null
                      ? 'Version $_version'
                      : 'Version $_version · ${s.patch} ${snap.data}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: pal.muted, fontSize: 13),
                ),
              ),
              const SizedBox(height: 20),

              _Section(
                icon: Icons.shield_outlined,
                title: s.privacyTitle,
                child: Column(
                  children: [
                    for (final point in s.privacyPoints)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: pal.success,
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(point)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Section(
                icon: Icons.menu_book_rounded,
                title: s.sourceTitle,
                child: Text(s.aboutBody),
              ),
              const SizedBox(height: 12),
              _Section(
                icon: Icons.person_rounded,
                title: s.creatorTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.yellow,
                          child: Text(
                            'YK',
                            style: TextStyle(
                              color: AppColors.asphalt,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Yannik KADJIE',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _open('https://yannik-kadjie.vercel.app/'),
                            icon: const Icon(Icons.public_rounded),
                            label: Text(s.portfolio),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _open('mailto:yannik.kadjie@gmail.com'),
                            icon: const Icon(Icons.mail_outline_rounded),
                            label: Text(s.contact),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'Green Light',
                    applicationVersion: _version,
                  ),
                  child: Text(
                    s.licenses,
                    style: TextStyle(
                      color: pal.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// A card with an icon + title header, as used on the About page.
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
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
                Icon(icon, size: 20, color: context.pal.muted),
                const SizedBox(width: 8),
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                    color: context.pal.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

// Must match pubspec.yaml's version (checked by a test); bump it with each Play release.
const appVersion = '1.0.1+2';
final _version = '${appVersion.replaceFirst('+', ' (')})';

/// Shorebird patch running now (null outside a Shorebird release build).
final Future<int?> _patchNumber = () async {
  final updater = ShorebirdUpdater();
  if (!updater.isAvailable) return null;
  try {
    return (await updater.readCurrentPatch())?.number;
  } catch (_) {
    return null;
  }
}();
