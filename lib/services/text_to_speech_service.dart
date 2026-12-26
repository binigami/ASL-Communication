// Speaks a message aloud with the phone's own voice (flutter_tts). The
// language and the speed come from the Profile page, so a change there is
// heard on the very next Speak tap.
//
// Translate, the SOS board and the chat "Read aloud" action all go through
// this one service, so they always sound the same.

import 'package:flutter_tts/flutter_tts.dart';

import 'package:final_project/data/profile_store.dart';
import 'package:final_project/models/user_profile.dart';

/// Turns 'English (en-US)' into 'en-US'. A value without brackets is
/// returned trimmed, so 'en-US' also works.
String languageCodeFromOption(String option) {
  int open = option.indexOf('(');
  int close = option.indexOf(')');
  if (open < 0 || close <= open) {
    return option.trim();
  }
  return option.substring(open + 1, close).trim();
}

/// The one shared voice of the app.
class TextToSpeechService {
  // The one shared copy for the whole app.
  static final TextToSpeechService instance = TextToSpeechService._internal();
  TextToSpeechService._internal();

  /// Created on the first Speak tap, not when the app starts.
  FlutterTts? _tts;

  /// Speaks [text] with the language and speed from the profile. Returns
  /// false when the phone cannot speak (no voice installed, or a test run
  /// with no plugin), so the screen can say so.
  Future<bool> speak(String text) async {
    String message = text.trim();
    if (message.isEmpty) {
      return false;
    }
    try {
      FlutterTts tts = _tts ??= FlutterTts();
      UserProfile profile = ProfileStore.instance.currentProfile;
      // A new tap interrupts the sentence still being spoken.
      await tts.stop();
      await tts.setLanguage(languageCodeFromOption(profile.speechLanguage));
      await tts.setSpeechRate(profile.speechRate);
      dynamic result = await tts.speak(message);
      // Android answers 1 for "started speaking"; iOS answers 1 as well.
      return result == 1 || result == true;
    } catch (error) {
      return false;
    }
  }

  /// Stops speaking straight away.
  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (error) {
      // Nothing was speaking, or there is no plugin. Either way it is quiet.
    }
  }
}
