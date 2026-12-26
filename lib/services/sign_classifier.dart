// Runs the fingerspelling model. It is loaded once, the first time a
// camera screen needs it, and then shared by Translate, Camera Practice and
// Find by Camera.
//
// The model is a MobileNetV2 trained on photos of the ASL alphabet. It reads
// a 160 x 160 RGB picture and answers with one probability per label in
// assets/models/asl_labels.txt (A to Z, del and space). Inference runs on a
// background isolate through flutter_litert's IsolateInterpreter, so the
// camera preview never stutters while the model is thinking.
//
// The class count and the input size are read from the model and the label
// file, never typed in here, so a different model (for example one with a
// 29th "nothing" class) can be dropped into assets/models/ without changing
// any code.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';

import 'package:final_project/services/prediction_smoother.dart';

/// Where the model file lives in the app bundle.
const String signModelAsset =
    'assets/models/asl_fingerspelling_mobilenet_v2.tflite';

/// Where the label file lives in the app bundle.
const String signLabelsAsset = 'assets/models/asl_labels.txt';

/// Loads the sign model once and classifies pictures with it.
class SignClassifier {
  // The one shared copy for the whole app.
  static final SignClassifier instance = SignClassifier._internal();
  SignClassifier._internal();

  /// The model, kept on this isolate so its tensors can be read.
  Interpreter? _interpreter;

  /// Runs the model on a background isolate.
  IsolateInterpreter? _isolateInterpreter;

  /// The labels, in the order of the model's outputs.
  List<String> _labels = [];

  /// The loading that is in progress or finished, so two screens asking at
  /// the same time share one load.
  Future<void>? _loading;

  /// The side of the square picture the model reads.
  int inputSize = 160;

  /// True once the model is ready.
  bool get isLoaded => _isolateInterpreter != null;

  /// Loads the model and labels. Safe to call many times.
  Future<void> load() {
    _loading ??= _loadModel();
    return _loading!;
  }

  Future<void> _loadModel() async {
    try {
      String labelText = await rootBundle.loadString(signLabelsAsset);
      _labels = labelText
          .split('\n')
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList();

      Interpreter interpreter = await Interpreter.fromAsset(signModelAsset);
      List<int> inputShape = interpreter.getInputTensor(0).shape;
      List<int> outputShape = interpreter.getOutputTensor(0).shape;
      if (outputShape.last != _labels.length) {
        interpreter.close();
        throw StateError(
          'The model has ${outputShape.last} outputs but the label file has '
          '${_labels.length} labels.',
        );
      }
      // The shape is [1, height, width, 3].
      inputSize = inputShape[1];
      _interpreter = interpreter;
      _isolateInterpreter = await IsolateInterpreter.create(
        address: interpreter.address,
      );
    } catch (error) {
      // Let the next screen try again instead of remembering the failure.
      _loading = null;
      rethrow;
    }
  }

  /// Classifies one picture of [inputSize] x [inputSize] x 3 RGB values
  /// from 0 to 255 and returns the most likely label.
  Future<SignPrediction> classify(Float32List pixels) async {
    IsolateInterpreter? runner = _isolateInterpreter;
    if (runner == null) {
      throw StateError('Call load() before classify().');
    }
    Stopwatch stopwatch = Stopwatch()..start();
    Float32List scores = Float32List(_labels.length);
    await runner.run(pixels, scores);
    stopwatch.stop();

    List<double> probabilities = _asProbabilities(scores);
    int best = 0;
    for (int index = 1; index < probabilities.length; index++) {
      if (probabilities[index] > probabilities[best]) {
        best = index;
      }
    }
    return SignPrediction(
      label: _labels[best],
      confidence: probabilities[best],
      latencyMs: stopwatch.elapsedMilliseconds,
    );
  }

  /// Returns the scores as probabilities. Our model already ends in a
  /// softmax, but a model that outputs raw scores (logits) is turned into
  /// probabilities here, so the confidence floor means the same thing.
  List<double> _asProbabilities(Float32List scores) {
    double sum = 0;
    bool allInRange = true;
    for (double score in scores) {
      sum += score;
      if (score < 0 || score > 1) {
        allInRange = false;
      }
    }
    if (allInRange && (sum - 1).abs() < 0.01) {
      return scores.toList();
    }
    double highest = scores.reduce(max);
    List<double> exponents = scores
        .map((double score) => exp(score - highest))
        .toList();
    double total = exponents.reduce((double a, double b) => a + b);
    return exponents.map((double value) => value / total).toList();
  }

  /// Frees the model. The app never needs this, because the model is shared
  /// for the whole run, but tests can call it.
  Future<void> close() async {
    await _isolateInterpreter?.close();
    _interpreter?.close();
    _isolateInterpreter = null;
    _interpreter = null;
    _loading = null;
  }
}
