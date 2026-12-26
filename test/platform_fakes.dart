// Stand-ins for the phone features the widget tests cannot reach: the
// permission dialog, the text to speech voice, the speech recogniser, the
// vibration motor, the torch, the microphone, the dialler and SMS app, and
// the server connection (which is unreachable unless a test installs a
// TestServer from server_harness.dart).
//
// In a test there is no Android underneath, so a plugin call would never be
// answered and the page would wait for ever. These fakes answer straight
// away, and they write down what the app asked for, so a test can check for
// example that Speak really sent the message to the voice.
//
// flutter_test_config.dart installs them before every test.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/alert_feedback_service.dart';
import 'package:final_project/services/call_service.dart';
import 'package:final_project/services/connect_service.dart';
import 'package:final_project/services/phone_actions.dart';
import 'package:final_project/services/socket_service.dart';

import 'call_fakes.dart';

import 'package:final_project/services/sound_detection_service.dart';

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

  /// Whether the phone has a vibration motor with strength control. Off by
  /// default, so alerts fall back to Flutter's HapticFeedback in tests.
  static bool hasVibrator = false;

  /// Every call the app made to the vibration plugin.
  static final List<MethodCall> vibrationCalls = [];

  /// Every call the app made to the torch plugin.
  static final List<MethodCall> torchCalls = [];

  /// The fake microphone the sound service opens in tests.
  static FakeMicrophone microphone = FakeMicrophone();

  /// Every link handed to the dialler or the SMS app.
  static final List<Uri> openedLinks = [];

  /// Whether the fake phone can open tel: and sms: links.
  static bool canOpenLinks = true;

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

/// A microphone that plays whatever audio the test hands it.
class FakeMicrophone implements MicrophoneSource {
  StreamController<Uint8List>? _controller;

  /// True while the sound service has it open.
  bool get isOpen => _controller != null;

  @override
  Future<Stream<Uint8List>> start() async {
    _controller = StreamController<Uint8List>();
    return _controller!.stream;
  }

  @override
  Future<void> stop() async {
    StreamController<Uint8List>? controller = _controller;
    _controller = null;
    // Not awaited: close() only completes once a listener sees the end, and
    // the service has already cancelled its subscription.
    unawaited(controller?.close());
  }

  /// Plays [seconds] of a steady tone at [loudness] (0 to 1) as 16 kHz
  /// 16-bit PCM, in 0.1 second chunks.
  void play({required double seconds, double loudness = 0.5}) {
    int chunkSamples = 1600;
    int chunks = (seconds * 10).round();
    for (int chunk = 0; chunk < chunks; chunk++) {
      ByteData data = ByteData(chunkSamples * 2);
      for (int index = 0; index < chunkSamples; index++) {
        // A square wave is enough: only the loudness matters to the meter.
        int value = (index ~/ 8).isEven ? 1 : -1;
        data.setInt16(
          index * 2,
          (value * loudness * 32767).round(),
          Endian.little,
        );
      }
      _controller?.add(data.buffer.asUint8List());
    }
  }
}

/// Puts the fakes in place and resets what they remember.
void installPlatformFakes() {
  PlatformFakes.permissionAnswer = permissionDenied;
  PlatformFakes.ttsCalls.clear();
  PlatformFakes.isSpeechRecognitionAvailable = false;
  PlatformFakes.hasVibrator = false;
  PlatformFakes.vibrationCalls.clear();
  PlatformFakes.torchCalls.clear();
  PlatformFakes.microphone = FakeMicrophone();
  PlatformFakes.openedLinks.clear();
  PlatformFakes.canOpenLinks = true;
  AlertFeedbackService.instance.resetForTests();
  resetSoundDetectionForTests();
  PhoneActions.instance.opener = (Uri uri) async {
    PlatformFakes.openedLinks.add(uri);
    return PlatformFakes.canOpenLinks;
  };
  SocketService.instance.forgetForTests();
  ConnectService.instance.forgetForTests();
  CallService.instance.forgetForTests();
  CallService.instance.mediaFactory = FakeCallMedia.new;
  lastFakeMedia = null;
  // No real network in tests: a test that needs the server installs one.
  SocketService.instance.transportFactory = (Uri uri) async {
    throw StateError('No test server installed');
  };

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

  messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
    MethodCall call,
  ) async {
    PlatformFakes.vibrationCalls.add(call);
    if (call.method == 'hasVibrator' ||
        call.method == 'hasAmplitudeControl' ||
        call.method == 'hasCustomVibrationsSupport') {
      return PlatformFakes.hasVibrator;
    }
    return null;
  });

  messenger.setMockMethodCallHandler(
    const MethodChannel('com.svprdga.torchlight/main'),
    (MethodCall call) async {
      PlatformFakes.torchCalls.add(call);
      if (call.method == 'torch_available') {
        return true;
      }
      return null;
    },
  );
}

/// Puts the shared sound listener back to "off", and makes it open the fake
/// microphone and score windows with silence unless a test says otherwise.
void resetSoundDetectionForTests() {
  SoundDetectionService service = SoundDetectionService.instance;
  service.forgetForTests();
  service.microphoneFactory = () => PlatformFakes.microphone;
  service.labelsForTests = const ['Silence'];
  service.scorerForTests = (Float32List window) async => [1.0];
}
