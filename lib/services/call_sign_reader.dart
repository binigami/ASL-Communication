// Reads the user's fingerspelling during a call. The call's own camera
// (WebRTC) holds the camera, so the camera plugin of Phase 2 cannot open
// it; instead a still picture is taken from the call's video track about
// three times a second, decoded with Flutter's own image decoder, and sent
// through the same model and smoother as on the Translate page.
//
// The committed letters go into the call's draft. The user still taps
// "Confirm & Share" before the other person sees them, so a misread
// letter can be fixed first.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:final_project/services/camera_frame_converter.dart';
import 'package:final_project/services/prediction_smoother.dart';
import 'package:final_project/services/sign_classifier.dart';

/// Decodes a JPEG or PNG picture and turns it into the model's input.
/// The picture from a call is already upright, so it is not rotated.
Future<Float32List> decodeFrameForModel(Uint8List encoded, int size) async {
  // Decoding straight to 320 pixels wide is much faster than full size and
  // still leaves the 80% crop well above the model's 160 pixels.
  ui.Codec codec = await ui.instantiateImageCodec(encoded, targetWidth: 320);
  ui.FrameInfo frameInfo = await codec.getNextFrame();
  ui.Image image = frameInfo.image;
  try {
    ByteData? data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) {
      throw StateError('The picture could not be read');
    }
    CameraFrame frame = CameraFrame(
      width: image.width,
      height: image.height,
      format: FrameFormat.rgba8888,
      planes: [
        FramePlane(
          bytes: data.buffer.asUint8List(),
          bytesPerRow: image.width * 4,
        ),
      ],
    );
    return convertFrameToModelInput(
      frame,
      rotationDegrees: 0,
      mirror: false,
      size: size,
    );
  } finally {
    image.dispose();
    codec.dispose();
  }
}

/// Takes pictures from the call camera and reports the signs it sees.
class CallSignReader {
  CallSignReader({
    required this.capture,
    required this.onCommitted,
    this.onPrediction,
    this.interval = const Duration(milliseconds: 350),
  });

  /// Returns one encoded picture of the user's camera, or null.
  final Future<Uint8List?> Function() capture;

  /// Called with each committed label: a letter, 'space' or 'del'.
  final void Function(String label) onCommitted;

  /// Called with every guess, for the live letter on screen.
  final void Function(SignPrediction prediction)? onPrediction;

  /// How often a picture is taken.
  final Duration interval;

  /// Fewer agreeing pictures than on Translate, because there are fewer
  /// pictures a second.
  final PredictionSmoother _smoother = PredictionSmoother(requiredFrames: 3);

  Timer? _timer;
  bool _isBusy = false;

  /// True while pictures are being taken.
  bool get isRunning => _timer != null;

  /// Starts taking pictures.
  void start() {
    if (_timer != null) {
      return;
    }
    _smoother.reset();
    _timer = Timer.periodic(interval, (Timer timer) => _readOnce());
  }

  /// Stops taking pictures.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _smoother.reset();
  }

  Future<void> _readOnce() async {
    if (_isBusy) {
      return;
    }
    _isBusy = true;
    try {
      Uint8List? picture = await capture();
      if (picture == null || _timer == null) {
        return;
      }
      await SignClassifier.instance.load();
      Float32List pixels = await decodeFrameForModel(
        picture,
        SignClassifier.instance.inputSize,
      );
      SignPrediction prediction = await SignClassifier.instance.classify(
        pixels,
      );
      if (_timer == null) {
        return;
      }
      onPrediction?.call(prediction);
      String? committed = _smoother.add(prediction);
      if (committed != null) {
        onCommitted(committed);
      }
    } catch (error) {
      // A picture that could not be taken or read is skipped.
    } finally {
      _isBusy = false;
    }
  }
}
