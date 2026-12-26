// Unit tests for reading signs and voice during a call: RGBA frames, the
// decoder for pictures taken from the call camera, the sign reader running
// the real model on such pictures, and the voice captioner falling back
// when speech to text is missing.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/call_sign_reader.dart';
import 'package:final_project/services/call_voice_captioner.dart';
import 'package:final_project/services/camera_frame_converter.dart';
import 'package:final_project/services/prediction_smoother.dart';
import 'package:final_project/services/sign_classifier.dart';

import 'test_helpers.dart';

/// Draws a picture whose left half is red and right half blue, and
/// returns it encoded as PNG, like a frame captured from the call camera.
Future<Uint8List> redBluePng(int width, int height) async {
  ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width / 2, height.toDouble()),
    Paint()..color = const Color(0xFFFF0000),
  );
  canvas.drawRect(
    Rect.fromLTWH(width / 2, 0, width / 2, height.toDouble()),
    Paint()..color = const Color(0xFF0000FF),
  );
  ui.Image image = await recorder.endRecording().toImage(width, height);
  ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(clearAllStores);

  test('RGBA frames are read in R, G, B order', () {
    Uint8List bytes = Uint8List(4 * 4 * 4);
    for (int index = 0; index < 16; index++) {
      bytes[index * 4] = 10;
      bytes[index * 4 + 1] = 20;
      bytes[index * 4 + 2] = 30;
      bytes[index * 4 + 3] = 255;
    }
    Float32List pixels = convertFrameToModelInput(
      CameraFrame(
        width: 4,
        height: 4,
        format: FrameFormat.rgba8888,
        planes: [FramePlane(bytes: bytes, bytesPerRow: 16)],
      ),
      rotationDegrees: 0,
      mirror: false,
      size: 2,
    );
    expect(pixels.sublist(0, 3), [10, 20, 30]);
  });

  test('a captured picture is decoded upright into the model input', () async {
    Uint8List png = await redBluePng(400, 300);
    Float32List pixels = await decodeFrameForModel(png, 16);
    expect(pixels.length, 16 * 16 * 3);
    // Left is red, right is blue: the picture was not turned or mirrored.
    expect(pixels[(8 * 16 + 1) * 3], greaterThan(200));
    expect(pixels[(8 * 16 + 14) * 3 + 2], greaterThan(200));
  });

  test('the sign reader runs the real model on call pictures', () async {
    Uint8List png = await redBluePng(320, 240);
    List<SignPrediction> predictions = [];
    Completer<void> gotTwo = Completer<void>();
    CallSignReader reader = CallSignReader(
      capture: () async => png,
      interval: const Duration(milliseconds: 30),
      onCommitted: (String label) {},
      onPrediction: (SignPrediction prediction) {
        predictions.add(prediction);
        if (predictions.length == 2 && !gotTwo.isCompleted) {
          gotTwo.complete();
        }
      },
    );
    reader.start();
    await gotTwo.future.timeout(const Duration(seconds: 20));
    reader.stop();
    expect(reader.isRunning, isFalse);
    // A red and blue picture is no sign, but the model still answers with
    // one of its labels and a probability.
    expect(predictions.first.confidence, inInclusiveRange(0, 1));
    await SignClassifier.instance.close();
  });

  test('the sign reader skips when there is no picture', () async {
    int captures = 0;
    CallSignReader reader = CallSignReader(
      capture: () async {
        captures++;
        return null;
      },
      interval: const Duration(milliseconds: 10),
      onCommitted: (String label) => fail('nothing should commit'),
    );
    reader.start();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    reader.stop();
    expect(captures, greaterThan(1));
  });

  test('voice captions report that speech to text is missing', () async {
    bool stopped = false;
    CallVoiceCaptioner captioner = CallVoiceCaptioner(
      onCaption: (String id, String text, bool isFinal) {},
      onStopped: () => stopped = true,
    );
    expect(await captioner.start(), isFalse);
    expect(captioner.isOn, isFalse);
    expect(stopped, isFalse, reason: 'start() itself returns false');
  });
}
