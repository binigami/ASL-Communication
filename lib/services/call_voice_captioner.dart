// Turns the user's own voice into captions during a call, for a hearing
// user talking to a deaf one. Speech to text runs on the speaker's phone,
// where the voice is clearest, and every sentence is sent to the other
// phone as it grows (partial results), then once more when it is complete.
//
// Android's recogniser stops after a short pause, so the captioner simply
// starts it again until the user switches captions off.

import 'dart:async';

import 'package:final_project/services/speech_to_text_service.dart';

/// Keeps speech to text running for the length of a call.
class CallVoiceCaptioner {
  CallVoiceCaptioner({required this.onCaption, this.onStopped});

  /// Called with a sentence id, the words so far, and whether it is done.
  final void Function(String id, String text, bool isFinal) onCaption;

  /// Called if speech to text is not available, so the screen can say so.
  final void Function()? onStopped;

  bool _isOn = false;
  int _sentence = 0;
  String _words = '';
  Timer? _restart;

  /// True while captions are being made.
  bool get isOn => _isOn;

  /// Starts captioning. Returns false when speech to text is not available.
  Future<bool> start() async {
    if (_isOn) {
      return true;
    }
    _isOn = true;
    bool isListening = await _listen();
    if (!isListening) {
      _isOn = false;
    }
    return isListening;
  }

  /// Stops captioning.
  Future<void> stop() async {
    _isOn = false;
    _restart?.cancel();
    _restart = null;
    await SpeechToTextService.instance.stop();
  }

  Future<bool> _listen() async {
    _sentence++;
    String id = 'v$_sentence';
    _words = '';
    bool isListening = await SpeechToTextService.instance.start(
      onWords: (String words) {
        if (words.trim().isEmpty || words == _words) {
          return;
        }
        _words = words;
        onCaption(id, words, false);
      },
      onDone: () {
        if (_words.trim().isNotEmpty) {
          onCaption(id, _words, true);
        }
        if (!_isOn) {
          return;
        }
        _restart = Timer(const Duration(milliseconds: 300), () async {
          if (!_isOn) {
            return;
          }
          bool again = await _listen();
          if (!again) {
            _isOn = false;
            onStopped?.call();
          }
        });
      },
    );
    return isListening;
  }
}
