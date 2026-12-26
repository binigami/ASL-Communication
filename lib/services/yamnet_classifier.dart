// Runs YAMNet, Google's sound classifier, on the phone. It hears 0.975
// seconds of 16 kHz audio at a time and gives a score from 0 to 1 for each
// of 521 AudioSet sounds (speech, music, doorbell, siren, …). Several
// scores can be high at once: a fire alarm is also an "Alarm" and a
// "Beep, bleep".
//
// It works like SignClassifier: loaded once on first use, run on a
// background isolate so the meter never stutters.

import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';

/// Where the model lives in the app bundle.
const String yamnetModelAsset = 'assets/models/yamnet.tflite';

/// The 521 AudioSet names, in YAMNet's output order.
const String yamnetLabelsAsset = 'assets/models/yamnet_labels.txt';

/// Loads YAMNet once and scores audio windows with it.
class YamnetClassifier {
  // The one shared copy for the whole app.
  static final YamnetClassifier instance = YamnetClassifier._internal();
  YamnetClassifier._internal();

  Interpreter? _interpreter;
  IsolateInterpreter? _isolateInterpreter;
  Future<void>? _loading;

  /// The AudioSet names, in output order.
  List<String> labels = [];

  /// How many samples one window holds, read from the model.
  int windowLength = 15600;

  /// True once the model is ready.
  bool get isLoaded => _isolateInterpreter != null;

  /// Loads the model and labels. Safe to call many times.
  Future<void> load() {
    _loading ??= _loadModel();
    return _loading!;
  }

  Future<void> _loadModel() async {
    try {
      String labelText = await rootBundle.loadString(yamnetLabelsAsset);
      labels = labelText
          .split('\n')
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList();

      Interpreter interpreter = await Interpreter.fromAsset(yamnetModelAsset);
      int outputs = interpreter.getOutputTensor(0).shape.last;
      if (outputs != labels.length) {
        interpreter.close();
        throw StateError(
          'YAMNet has $outputs outputs but the label file has '
          '${labels.length} labels.',
        );
      }
      // The input is a flat list of samples: [15600].
      windowLength = interpreter.getInputTensor(0).shape.last;
      _interpreter = interpreter;
      _isolateInterpreter = await IsolateInterpreter.create(
        address: interpreter.address,
      );
    } catch (error) {
      _loading = null;
      rethrow;
    }
  }

  /// Scores one window of [windowLength] samples from -1 to 1.
  Future<List<double>> score(Float32List samples) async {
    IsolateInterpreter? runner = _isolateInterpreter;
    if (runner == null) {
      throw StateError('Call load() before score().');
    }
    Float32List scores = Float32List(labels.length);
    await runner.run(samples, scores);
    return scores;
  }

  /// Frees the model. Only the tests need this.
  Future<void> close() async {
    await _isolateInterpreter?.close();
    _interpreter?.close();
    _isolateInterpreter = null;
    _interpreter = null;
    _loading = null;
  }
}
