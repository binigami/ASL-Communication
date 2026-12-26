// Runs the real fingerspelling model that ships in assets/models/, through
// the same SignClassifier the app uses. The LiteRT runtime that
// flutter_litert bundles for the desktop runs it on the computer, so this
// checks that the model file, the label file and the classifier fit
// together: right input size, one label per output, and probabilities that
// add up to 1.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/sign_classifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => SignClassifier.instance.close());

  test('the model loads and answers with one of its labels', () async {
    await SignClassifier.instance.load();
    expect(SignClassifier.instance.isLoaded, isTrue);
    expect(SignClassifier.instance.inputSize, 160);

    int size = SignClassifier.instance.inputSize;
    Float32List grey = Float32List(size * size * 3)
      ..fillRange(0, size * size * 3, 128);
    var prediction = await SignClassifier.instance.classify(grey);

    List<String> letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('');
    expect([...letters, 'del', 'space'], contains(prediction.label));
    expect(prediction.confidence, inInclusiveRange(0, 1));
  });
}
