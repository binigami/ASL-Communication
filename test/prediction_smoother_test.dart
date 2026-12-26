// Unit tests for the PredictionSmoother, which decides when the camera's
// frame-by-frame guesses become a typed letter.

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/prediction_smoother.dart';

/// A sure guess of [label].
SignPrediction sure(String label) {
  return SignPrediction(label: label, confidence: 0.97, latencyMs: 20);
}

/// A guess too unsure to count.
SignPrediction unsure(String label) {
  return SignPrediction(label: label, confidence: 0.40, latencyMs: 20);
}

/// Feeds [frames] guesses and returns every committed label.
List<String> feed(PredictionSmoother smoother, List<SignPrediction> frames) {
  List<String> committed = [];
  for (SignPrediction frame in frames) {
    String? label = smoother.add(frame);
    if (label != null) {
      committed.add(label);
    }
  }
  return committed;
}

void main() {
  test('a letter commits after the required frames in a row', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 4);
    expect(smoother.add(sure('A')), isNull);
    expect(smoother.add(sure('A')), isNull);
    expect(smoother.add(sure('A')), isNull);
    expect(smoother.add(sure('A')), 'A');
  });

  test('holding the letter still types it once, not over and over', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 3);
    List<String> committed = feed(smoother, List.filled(20, sure('L')));
    expect(committed, ['L']);
  });

  test('relaxing the hand between two letters allows a double letter', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 3);
    List<String> committed = feed(smoother, [
      sure('L'),
      sure('L'),
      sure('L'),
      unsure('L'),
      sure('L'),
      sure('L'),
      sure('L'),
    ]);
    expect(committed, ['L', 'L']);
  });

  test('a flicker of another letter restarts the count', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 3);
    List<String> committed = feed(smoother, [
      sure('M'),
      sure('M'),
      sure('N'),
      sure('M'),
      sure('M'),
    ]);
    expect(committed, isEmpty);
  });

  test('unsure guesses and nothing never commit', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 2);
    List<String> committed = feed(smoother, [
      unsure('A'),
      unsure('A'),
      unsure('A'),
      sure(nothingLabel),
      sure(nothingLabel),
      sure(nothingLabel),
    ]);
    expect(committed, isEmpty);
  });

  test('space and del commit like letters', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 2);
    List<String> committed = feed(smoother, [
      sure(spaceLabel),
      sure(spaceLabel),
      sure(deleteLabel),
      sure(deleteLabel),
    ]);
    expect(committed, [spaceLabel, deleteLabel]);
  });

  test('progress climbs towards a commit and resets', () {
    PredictionSmoother smoother = PredictionSmoother(requiredFrames: 4);
    expect(smoother.progress, 0);
    smoother.add(sure('B'));
    smoother.add(sure('B'));
    expect(smoother.progress, 0.5);
    smoother.reset();
    expect(smoother.progress, 0);
  });

  test('isLetter is true only for single letters', () {
    expect(sure('A').isLetter, isTrue);
    expect(sure(spaceLabel).isLetter, isFalse);
    expect(sure(deleteLabel).isLetter, isFalse);
  });
}
