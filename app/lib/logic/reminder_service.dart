import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminders.dart';

/// Schedules the daily reminders as local notifications (Android / iOS only).
/// Everything stays on the phone: no push server.
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (!supported) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          // white silhouette of Feu (adaptive icon foreground) for the status bar
          android: AndroidInitializationSettings('ic_launcher_foreground'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('ReminderService: unavailable ($e)');
    }
  }

  /// Asks the system permission (Android 13+, iOS). Returns false if refused.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final ok =
        await android?.requestNotificationsPermission() ??
        await ios?.requestPermissions(alert: true, sound: true);
    return ok ?? false;
  }

  /// Replaces every scheduled reminder by [plan] (empty = none).
  Future<void> schedule(List<Reminder> plan) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      for (final r in plan) {
        await scheduleOne(r);
      }
    } catch (e) {
      debugPrint('ReminderService: $e');
    }
  }

  Future<void> scheduleOne(Reminder r) async {
    if (!_ready) return;
    try {
      await _plugin.zonedSchedule(
        id: r.id,
        title: 'Green Light',
        body: r.body,
        // shortcut: one-off dates converted to UTC instants, so no local
        // time-zone lookup is needed; add flutter_timezone for repeating ones
        scheduledDate: tz.TZDateTime.from(r.when, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'reminders',
            'Rappels / Reminders',
            channelDescription: 'Rappels de révision du G1',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('ReminderService: $e');
    }
  }

  Future<void> cancel(int id) async {
    if (_ready) await _plugin.cancel(id: id);
  }
}
