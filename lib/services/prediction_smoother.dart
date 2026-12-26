// Turns the jumpy frame-by-frame guesses of the sign model into calm,
// deliberate letters. The camera sees about seven frames a second, and a
// hand moving from one letter to the next passes through shapes that look
// like other letters for a frame or two. A letter is only "committed" when
// the model has seen the same thing several frames in a row, sure enough
// each time.
//
// This file has no Flutter or plugin code in it, so it is tested with plain
// unit tests in test/prediction_smoother_test.dart.

/// The label the model gives for a word break.
const String spaceLabel = 'space';

/// The label the model gives for "delete the last letter".
const String deleteLabel = 'del';

/// The label a 29-class model gives when no hand is in view. The model we
/// ship has 28 classes and no such label, so a guess below the confidence
/// floor plays the same part.
const String nothingLabel = 'nothing';

/// One guess of the sign model for one camera frame.
class SignPrediction {
  const SignPrediction({
    required this.label,
    required this.confidence,
    required this.latencyMs,
  });

  /// The most likely label, for example 'A', 'space' or 'del'.
  final String label;

  /// How sure the model is, from 0 to 1.
  final double confidence;

  /// How long turning the frame into this guess took, in milliseconds.
  final int latencyMs;

  /// True for the 26 letters, false for space, del and nothing.
  bool get isLetter => label.length == 1;
}

/// Counts agreeing frames and says when a label should be committed.
class PredictionSmoother {
  PredictionSmoother({this.requiredFrames = 4, this.minimumConfidence = 0.85});

  /// How many frames in a row must agree before a label is committed.
  final int requiredFrames;

  /// A guess less sure than this counts as "no hand".
  final double minimumConfidence;

  /// The label of the current streak, or '' when there is none.
  String _streakLabel = '';

  /// How many frames in a row have shown [_streakLabel].
  int _streakLength = 0;

  /// The label committed last. It cannot be committed again until the hand
  /// changes, so holding one letter still types it once, not over and over.
  /// To spell a double letter such as the LL of HELLO, the user relaxes the
  /// hand for a moment between the two.
  String _lockedLabel = '';

  /// Takes one frame's guess and returns the label to commit, or null when
  /// nothing should happen yet.
  String? add(SignPrediction prediction) {
    bool isSure = prediction.confidence >= minimumConfidence;
    if (!isSure || prediction.label == nothingLabel) {
      // No clear hand: the streak ends and the lock opens.
      _streakLabel = '';
      _streakLength = 0;
      _lockedLabel = '';
      return null;
    }

    if (prediction.label != _lockedLabel) {
      // The hand changed, so the last committed letter may be typed again.
      _lockedLabel = '';
    }

    if (prediction.label == _streakLabel) {
      _streakLength = _streakLength + 1;
    } else {
      _streakLabel = prediction.label;
      _streakLength = 1;
    }

    if (_streakLength < requiredFrames || _streakLabel == _lockedLabel) {
      return null;
    }

    _lockedLabel = _streakLabel;
    _streakLength = 0;
    return _streakLabel;
  }

  /// How far the current streak is towards a commit, from 0 to 1. The
  /// camera view draws it as a small progress ring.
  double get progress {
    if (_streakLabel.isEmpty || _streakLabel == _lockedLabel) {
      return 0;
    }
    return _streakLength / requiredFrames;
  }

  /// Forgets everything, for example when the camera is paused.
  void reset() {
    _streakLabel = '';
    _streakLength = 0;
    _lockedLabel = '';
  }
}
