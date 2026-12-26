// Stand-ins for the phone features the widget tests cannot reach: the
// permission dialog, the text to speech voice and the speech recogniser.
//
// In a test there is no Android underneath, so a plugin call would never be
// answered and the page would wait for ever. These fakes answer straight
// away, and they write down what the app asked for, so a test can check for
// example that Speak really sent the message to the voice.
//
// flutter_test_config.dart installs them before every test.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The numbers permission_handler uses for a permission's status.
const int permissionDenied = 0;
const int permissionGranted = 1;
const int permissionDeniedForever = 4;

/// What the fakes answer and what they were asked.
class PlatformFakes {
  /// The answer to every permission request. Denied by default, so the
  /// camera box shows its calm "permission needed" message in tests.
  static int permissionAnswer = permissionDenied;

  /// Every call the app made to the text to speech plugin.
  static final List<MethodCall> ttsCalls = [];

  /// Whether the speech recogniser says it is ready.
  static bool isSpeechRecognitionAvailable = false;

  /// The texts the app asked the voice to speak, oldest first.
  static List<String> get spokenTexts {
    List<String> texts = [];
    for (MethodCall call in ttsCalls) {
      if (call.method == 'speak') {
        texts.add(call.arguments as String);
      }
    }
    return texts;
  }

  /// The last language the app gave the voice, or '' when none.
  static String get lastTtsLanguage {
    String language = '';
    for (MethodCall call in ttsCalls) {
      if (call.method == 'setLanguage') {
        language = call.arguments as String;
      }
    }
    return language;
  }
}

/// Puts the fakes in place and resets what they remember.
void installPlatformFakes() {
  PlatformFakes.permissionAnswer = permissionDenied;
  PlatformFakes.ttsCalls.clear();
  PlatformFakes.isSpeechRecognitionAvailable = false;

  TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  messenger.setMockMethodCallHandler(
    const MethodChannel('flutter.baseflow.com/permissions/methods'),
    (MethodCall call) async {
      if (call.method == 'requestPermissions') {
        Map<int, int> answers = {};
        for (dynamic permission in call.arguments as List<dynamic>) {
          answers[permission as int] = PlatformFakes.permissionAnswer;
        }
        return answers;
      }
      if (call.method == 'checkPermissionStatus') {
        return PlatformFakes.permissionAnswer;
      }
      if (call.method == 'openAppSettings') {
        return true;
      }
      return null;
    },
  );

  messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
    MethodCall call,
  ) async {
    PlatformFakes.ttsCalls.add(call);
    return 1;
  });

  messenger.setMockMethodCallHandler(
    const MethodChannel('plugin.csdcorp.com/speech_to_text'),
    (MethodCall call) async {
      if (call.method == 'initialize' || call.method == 'has_permission') {
        return PlatformFakes.isSpeechRecognitionAvailable;
      }
      if (call.method == 'listen') {
        return PlatformFakes.isSpeechRecognitionAvailable;
      }
      return null;
    },
  );
}
