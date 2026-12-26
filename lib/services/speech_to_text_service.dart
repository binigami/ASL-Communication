// Listens to the hearing person and writes down what they say
// (speech_to_text). The Translate page uses it for the reply box, so the
// hearing person can answer by talking instead of typing.
//
// The words arrive while the person is still talking (partial results), so
// the reply box fills in live, and listening stops by itself after a short
// pause.
//
// The sound alerts listen to the same microphone, and Android gives it to
// one listener at a time, so the sound alerts are paused while the reply is
// being heard and resumed afterwards.

import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:final_project/data/profile_store.dart';
import 'package:final_project/services/sound_detection_service.dart';
import 'package:final_project/services/text_to_speech_service.dart';

/// Turns 'en-US' into 'en_US', the form speech_to_text uses for locales.
String localeIdFromLanguageCode(String code) {
  return code.replaceAll('-', '_');
}

/// The one shared listener of the app.
class SpeechToTextService {
  // The one shared copy for the whole app.
  static final SpeechToTextService instance = SpeechToTextService._internal();
  SpeechToTextService._internal();

  /// Created on the first microphone tap.
  SpeechToText? _speech;

  /// Called once when listening ends, whatever the reason.
  void Function()? _onDone;

  /// True while the microphone is open.
  bool get isListening => _speech?.isListening ?? false;

  /// Opens the microphone. [onWords] gets the words heard so far, again and
  /// again as more arrive. [onDone] is called once when listening stops.
  /// Returns false when speech recognition is not available or the
  /// microphone permission was refused.
  Future<bool> start({
    required void Function(String words) onWords,
    required void Function() onDone,
  }) async {
    try {
      SpeechToText speech = _speech ??= SpeechToText();
      _onDone = onDone;
      await SoundDetectionService.instance.suspend();
      // initialize() asks for the microphone permission the first time.
      bool isReady = await speech.initialize(
        onStatus: _onStatus,
        onError: (error) => _finish(),
      );
      if (!isReady) {
        _onDone = null;
        await SoundDetectionService.instance.resume();
        return false;
      }
      String language = languageCodeFromOption(
        ProfileStore.instance.currentProfile.speechLanguage,
      );
      await speech.listen(
        onResult: (SpeechRecognitionResult result) {
          onWords(result.recognizedWords);
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          localeId: localeIdFromLanguageCode(language),
          pauseFor: const Duration(seconds: 3),
          listenFor: const Duration(seconds: 30),
        ),
      );
      return true;
    } catch (error) {
      _onDone = null;
      await SoundDetectionService.instance.resume();
      return false;
    }
  }

  /// Closes the microphone. The words heard so far are kept.
  Future<void> stop() async {
    try {
      await _speech?.stop();
    } catch (error) {
      // Already stopped.
    }
    _finish();
  }

  void _onStatus(String status) {
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      _finish();
    }
  }

  /// Tells the screen, once, that listening has ended.
  void _finish() {
    void Function()? done = _onDone;
    if (done == null) {
      return;
    }
    _onDone = null;
    SoundDetectionService.instance.resume();
    done();
  }
}
