// Unit tests for the frame converter: colour conversion, cropping, rotation
// and mirroring of camera frames into the model's input picture.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/camera_frame_converter.dart';

/// A BGRA frame whose left half is red and right half is blue.
CameraFrame halfRedHalfBlue(int width, int height) {
  Uint8List bytes = Uint8List(width * height * 4);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      int offset = (y * width + x) * 4;
      bool isLeft = x < width / 2;
      bytes[offset] = isLeft ? 0 : 255; // blue
      bytes[offset + 1] = 0; // green
      bytes[offset + 2] = isLeft ? 255 : 0; // red
      bytes[offset + 3] = 255; // alpha
    }
  }
  return CameraFrame(
    width: width,
    height: height,
    format: FrameFormat.bgra8888,
    planes: [FramePlane(bytes: bytes, bytesPerRow: width * 4)],
  );
}

/// A BGRA frame whose top half is red and bottom half is blue.
CameraFrame topRedBottomBlue(int width, int height) {
  Uint8List bytes = Uint8List(width * height * 4);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      int offset = (y * width + x) * 4;
      bool isTop = y < height / 2;
      bytes[offset] = isTop ? 0 : 255;
      bytes[offset + 2] = isTop ? 255 : 0;
      bytes[offset + 3] = 255;
    }
  }
  return CameraFrame(
    width: width,
    height: height,
    format: FrameFormat.bgra8888,
    planes: [FramePlane(bytes: bytes, bytesPerRow: width * 4)],
  );
}

/// Returns the red value of pixel (x, y) of a converted picture.
double redAt(Float32List pixels, int size, int x, int y) {
  return pixels[(y * size + x) * 3];
}

void main() {
  test('the output has size x size x 3 values', () {
    Float32List pixels = convertFrameToModelInput(
      halfRedHalfBlue(64, 48),
      rotationDegrees: 0,
      mirror: false,
      size: 16,
    );
    expect(pixels.length, 16 * 16 * 3);
  });

  test('BGRA becomes RGB in the 0 to 255 range', () {
    Float32List pixels = convertFrameToModelInput(
      halfRedHalfBlue(64, 64),
      rotationDegrees: 0,
      mirror: false,
      size: 16,
    );
    // Left edge red, right edge blue.
    expect(redAt(pixels, 16, 1, 8), 255);
    expect(pixels[(8 * 16 + 1) * 3 + 2], 0);
    expect(redAt(pixels, 16, 14, 8), 0);
    expect(pixels[(8 * 16 + 14) * 3 + 2], 255);
  });

  test('mirroring swaps left and right', () {
    Float32List pixels = convertFrameToModelInput(
      halfRedHalfBlue(64, 64),
      rotationDegrees: 0,
      mirror: true,
      size: 16,
    );
    expect(redAt(pixels, 16, 1, 8), 0);
    expect(redAt(pixels, 16, 14, 8), 255);
  });

  test('a 90 degree turn moves the top of the frame to the right', () {
    // Turning clockwise by 90 degrees: the top of the raw frame ends up on
    // the right of the upright picture.
    Float32List pixels = convertFrameToModelInput(
      topRedBottomBlue(64, 48),
      rotationDegrees: 90,
      mirror: false,
      size: 16,
    );
    expect(redAt(pixels, 16, 14, 8), 255);
    expect(redAt(pixels, 16, 1, 8), 0);
  });

  test('a 270 degree turn moves the top of the frame to the left', () {
    Float32List pixels = convertFrameToModelInput(
      topRedBottomBlue(64, 48),
      rotationDegrees: 270,
      mirror: false,
      size: 16,
    );
    expect(redAt(pixels, 16, 1, 8), 255);
    expect(redAt(pixels, 16, 14, 8), 0);
  });

  test('YUV frames are read through their three planes', () {
    // A flat grey frame: Y = 128 and neutral colour (U = V = 128).
    int width = 32;
    int height = 32;
    CameraFrame frame = CameraFrame(
      width: width,
      height: height,
      format: FrameFormat.yuv420,
      planes: [
        FramePlane(
          bytes: Uint8List(width * height)..fillRange(0, width * height, 128),
          bytesPerRow: width,
        ),
        FramePlane(
          bytes: Uint8List(width * height ~/ 2)
            ..fillRange(0, width * height ~/ 2, 128),
          bytesPerRow: width,
          bytesPerPixel: 2,
        ),
        FramePlane(
          bytes: Uint8List(width * height ~/ 2)
            ..fillRange(0, width * height ~/ 2, 128),
          bytesPerRow: width,
          bytesPerPixel: 2,
        ),
      ],
    );
    Float32List pixels = convertFrameToModelInput(
      frame,
      rotationDegrees: 270,
      mirror: true,
      size: 8,
    );
    for (double value in pixels) {
      expect(value, 128);
    }
  });

  test('yuvToRgb turns pure colours into their RGB values', () {
    expect(yuvToRgb(255, 128, 128), 0xFFFFFF);
    expect(yuvToRgb(0, 128, 128), 0x000000);
    // A strongly red YUV value has much more red than blue.
    int rgb = yuvToRgb(76, 85, 255);
    int red = (rgb >> 16) & 0xFF;
    int blue = rgb & 0xFF;
    expect(red, greaterThan(230));
    expect(blue, lessThan(30));
  });
}
