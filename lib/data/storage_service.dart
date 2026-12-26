// The one place that talks to shared_preferences.
// Every store goes through this service instead of calling
// SharedPreferences itself, so there is a single instance, a single list of
// storage keys, and one spot to look when something is not being saved.
//
// The service is deliberately safe to use before init() has run. Reading
// then gives the fallback and writing does nothing, which is what the widget
// tests rely on: a test that only checks layout does not have to set up
// storage first.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The storage key of each saved value. They are listed together so two
/// stores can never pick the same name by accident.
class StorageKeys {
  // This class only holds constants, so it is never created.
  StorageKeys._();

  /// The profile from the Profile page.
  static const String profile = 'profile';

  /// Who is signed in on the Connect tab.
  static const String auth = 'auth';

  /// The ids of the favorite signs.
  static const String favorites = 'favorites';

  /// The phrases the user saved themselves.
  static const String savedPhrases = 'saved_phrases';

  /// The finished quizzes.
  static const String quizAttempts = 'quiz_attempts';

  /// How many times each sign was answered wrongly.
  static const String signMistakes = 'sign_mistakes';

  /// The switches and sliders of the Alerts page.
  static const String alertSettings = 'alert_settings';

  /// The recent sounds log.
  static const String soundLog = 'sound_log';

  /// The phone's copy of the contacts the server sent.
  static const String contacts = 'contacts';

  /// The messages of every chat.
  static const String messages = 'messages';

  /// The finished calls.
  static const String callRecords = 'call_records';

  /// Whose account the saved contacts, messages and calls belong to, so a
  /// different account signing in on the same phone starts empty.
  static const String chatOwner = 'chat_owner';
}

/// Reads and writes the saved values of the app.
class StorageService {
  // The one shared copy of the storage service for the whole app.
  static final StorageService instance = StorageService._internal();
  StorageService._internal();

  /// The open shared_preferences box, or null before init() has run.
  SharedPreferences? _preferences;

  /// True once init() has finished, which means reads and writes are real.
  bool get isReady {
    return _preferences != null;
  }

  /// Opens shared_preferences. main() awaits this before the app starts, and
  /// a test that checks saving calls it after setMockInitialValues.
  Future<void> init() async {
    _preferences = await SharedPreferences.getInstance();
  }

  /// Forgets the open box again, which the tests use to go back to the
  /// "nothing is set up" state the layout tests expect.
  void reset() {
    _preferences = null;
  }

  /// Reads one text value, or the fallback when nothing is saved.
  String readString(String key, String fallback) {
    SharedPreferences? preferences = _preferences;
    if (preferences == null) {
      return fallback;
    }
    String? value = preferences.getString(key);
    if (value == null) {
      return fallback;
    }
    return value;
  }

  /// Saves one text value.
  Future<void> writeString(String key, String value) async {
    SharedPreferences? preferences = _preferences;
    if (preferences == null) {
      return;
    }
    await preferences.setString(key, value);
  }

  /// Reads a list of text values, or an empty list when nothing is saved.
  List<String> readStringList(String key) {
    SharedPreferences? preferences = _preferences;
    if (preferences == null) {
      return [];
    }
    List<String>? values = preferences.getStringList(key);
    if (values == null) {
      return [];
    }
    return values;
  }

  /// Saves a list of text values.
  Future<void> writeStringList(String key, List<String> values) async {
    SharedPreferences? preferences = _preferences;
    if (preferences == null) {
      return;
    }
    await preferences.setStringList(key, values);
  }

  /// Reads a saved JSON object. A missing value, or text that is not valid
  /// JSON any more, gives back an empty map, so the store keeps its
  /// defaults instead of crashing the app on launch.
  Map<String, dynamic> readJsonObject(String key) {
    String text = readString(key, '');
    if (text.isEmpty) {
      return {};
    }
    try {
      Object? decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      // The saved text is damaged, so the defaults are used instead.
      return {};
    }
    return {};
  }

  /// Saves one JSON object.
  Future<void> writeJsonObject(String key, Map<String, dynamic> value) async {
    await writeString(key, jsonEncode(value));
  }

  /// Reads a saved JSON array, with the same fallback as readJsonObject.
  List<dynamic> readJsonArray(String key) {
    String text = readString(key, '');
    if (text.isEmpty) {
      return [];
    }
    try {
      Object? decoded = jsonDecode(text);
      if (decoded is List) {
        return decoded;
      }
    } on FormatException {
      // The saved text is damaged, so an empty list is used instead.
      return [];
    }
    return [];
  }

  /// Saves one JSON array.
  Future<void> writeJsonArray(String key, List<dynamic> values) async {
    await writeString(key, jsonEncode(values));
  }

  /// Removes one saved value.
  Future<void> remove(String key) async {
    SharedPreferences? preferences = _preferences;
    if (preferences == null) {
      return;
    }
    await preferences.remove(key);
  }

  /// Removes everything this app saved. The Profile page uses it behind
  /// "Reset progress", and the tests use it between round-trip checks.
  Future<void> clear() async {
    SharedPreferences? preferences = _preferences;
    if (preferences == null) {
      return;
    }
    await preferences.clear();
  }
}
