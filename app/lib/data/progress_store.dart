import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logic/profile.dart';
import '../logic/srs.dart';
import 'question.dart';

/// User settings.
class Settings {
  Lang lang;
  bool haptics;
  bool sounds;
  DateTime? examDate; // the day the player takes the G1
  bool examDateAsked; // first-launch question already shown
  bool reminders;
  int reminderHour;
  Settings({
    this.lang = Lang.fr,
    this.haptics = true,
    this.sounds = true,
    this.examDate,
    this.examDateAsked = false,
    this.reminders = true,
    this.reminderHour = 19,
  });

  Map<String, dynamic> toJson() => {
    'lang': lang.name,
    'haptics': haptics,
    'sounds': sounds,
    if (examDate != null) 'exam': examDate!.millisecondsSinceEpoch,
    'examAsked': examDateAsked,
    'reminders': reminders,
    'reminderHour': reminderHour,
  };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    lang: j['lang'] == 'en' ? Lang.en : Lang.fr,
    haptics: j['haptics'] as bool? ?? true,
    sounds: j['sounds'] as bool? ?? true,
    examDate: j['exam'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(j['exam'] as int),
    examDateAsked: j['examAsked'] as bool? ?? false,
    reminders: j['reminders'] as bool? ?? true,
    reminderHour: j['reminderHour'] as int? ?? 19,
  );
}

/// Saves everything on the device (no account, no server).
class ProgressStore {
  static const _kCards = 'cards_v1';
  static const _kProfile = 'profile_v1';
  static const _kSettings = 'settings_v1';

  final SharedPreferences _prefs;
  ProgressStore(this._prefs);

  static Future<ProgressStore> open() async =>
      ProgressStore(await SharedPreferences.getInstance());

  T _read<T>(String key, T Function(Map<String, dynamic>) parse, T fallback) {
    final raw = _prefs.getString(key);
    if (raw == null) return fallback;
    try {
      return parse(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return fallback; // corrupted data: start fresh rather than crash
    }
  }

  Map<String, CardState> loadCards() => _read(
    _kCards,
    (m) => m.map(
      (k, v) => MapEntry(k, CardState.fromJson(v as Map<String, dynamic>)),
    ),
    <String, CardState>{},
  );

  Profile loadProfile() => _read(_kProfile, Profile.fromJson, Profile());

  Settings loadSettings() => _read(_kSettings, Settings.fromJson, Settings());

  Future<void> saveCards(Map<String, CardState> cards) => _prefs.setString(
    _kCards,
    jsonEncode(cards.map((k, v) => MapEntry(k, v.toJson()))),
  );

  Future<void> saveProfile(Profile p) =>
      _prefs.setString(_kProfile, jsonEncode(p.toJson()));

  Future<void> saveSettings(Settings s) =>
      _prefs.setString(_kSettings, jsonEncode(s.toJson()));

  Future<void> resetProgress() async {
    await _prefs.remove(_kCards);
    await _prefs.remove(_kProfile);
  }
}
