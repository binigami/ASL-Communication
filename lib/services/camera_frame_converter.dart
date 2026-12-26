// Turns one raw camera frame into the 160 x 160 RGB picture the sign model
// reads. Three things happen in a single pass over the output pixels:
//
//  1. Crop: only the square in the middle of the picture is used. The
//     camera view draws the same square as a guide, so the user knows where
//     to hold their hand. The model was trained on tight pictures of a
//     hand, so a hand far away in a wide picture would be read badly.
//  2. Rotate and mirror: phone cameras deliver frames sideways (in the
//     sensor's orientation), so each output pixel is looked up in the
//     rotated position. The front camera is mirrored, like a mirror.
//  3. Colour: Android frames are YUV 4:2:0, iPhone frames are BGRA, and a
//     frame captured from a video call is decoded to RGBA. All of them
//     become RGB numbers from 0 to 255, which is what the model expects (it
//     rescales them itself).
//
// The frame is described by the plain CameraFrame class below instead of
// the camera plugin's CameraImage, so this whole file is plain Dart and is
// unit tested in test/camera_frame_converter_test.dart.

import 'dart:typed_data';

/// The pixel layouts the converter understands.
enum FrameFormat {
  /// Android: three planes, Y at full size and U and V at half size.
  yuv420,

  /// Android NV21: one plane, Y followed by interleaved V and U.
  nv21,

  /// iPhone: one plane, four bytes per pixel in B, G, R, A order.
  bgra8888,

  /// A decoded picture (for example a frame captured from a video call):
  /// one plane, four bytes per pixel in R, G, B, A order.
  rgba8888,
}

/// One plane of a camera frame.
class FramePlane {
  const FramePlane({
    required this.bytes,
    required this.bytesPerRow,
    this.bytesPerPixel = 1,
  });

  /// The raw bytes of the plane.
  final Uint8List bytes;

  /// How many bytes one row takes, which can be more than the width.
  final int bytesPerRow;

  /// How many bytes apart two pixels of one row are. U and V planes on
  /// many Android phones are interleaved, which makes this 2.
  final int bytesPerPixel;
}

/// One camera frame, as the sensor delivered it.
class CameraFrame {
  const CameraFrame({
    required this.width,
    required this.height,
    required this.format,
    required this.planes,
  });

  /// Width of the frame in the sensor's orientation.
  final int width;

  /// Height of the frame in the sensor's orientation.
  final int height;

  /// How the pixels are stored.
  final FrameFormat format;

  /// The planes, in the order the camera plugin gives them.
  final List<FramePlane> planes;
}

/// The side of the square picture the model reads.
const int modelInputSize = 160;

/// How much of the short side of the picture the crop square covers. The
/// camera view draws its guide square with the same number.
const double cropFraction = 0.8;

/// Converts [frame] into [modelInputSize] x [modelInputSize] x 3 RGB values.
///
/// [rotationDegrees] is how far the frame has to be turned clockwise to be
/// upright (0, 90, 180 or 270). [mirror] flips it left to right afterwards.
/// [size] is the side of the output square.
Float32List convertFrameToModelInput(
  CameraFrame frame, {
  required int rotationDegrees,
  required bool mirror,
  int size = modelInputSize,
}) {
  Float32List output = Float32List(size * size * 3);
  int rotation = ((rotationDegrees % 360) + 360) % 360;

  // The size of the picture once it is upright.
  bool isSideways = rotation == 90 || rotation == 270;
  int uprightWidth = isSideways ? frame.height : frame.width;
  int uprightHeight = isSideways ? frame.width : frame.height;

  // The crop square, in upright coordinates.
  int shortSide = uprightWidth < uprightHeight ? uprightWidth : uprightHeight;
  double cropSide = shortSide * cropFraction;
  double cropLeft = (uprightWidth - cropSide) / 2;
  double cropTop = (uprightHeight - cropSide) / 2;
  double step = cropSide / size;

  // Each output pixel is the average of four samples inside its patch of
  // the crop. That smooths the picture the way a proper resize would and is
  // still cheap: 4 x 160 x 160 lookups per frame.
  List<double> sampleOffsets = [0.25, 0.75];

  int index = 0;
  for (int outY = 0; outY < size; outY++) {
    for (int outX = 0; outX < size; outX++) {
      double red = 0;
      double green = 0;
      double blue = 0;
      for (double offsetY in sampleOffsets) {
        for (double offsetX in sampleOffsets) {
          int uprightX = (cropLeft + (outX + offsetX) * step).floor();
          int uprightY = (cropTop + (outY + offsetY) * step).floor();
          if (mirror) {
            uprightX = uprightWidth - 1 - uprightX;
          }
          // Turn the upright position back into a position in the raw
          // sideways frame.
          int rawX;
          int rawY;
          if (rotation == 90) {
            rawX = uprightY;
            rawY = frame.height - 1 - uprightX;
          } else if (rotation == 180) {
            rawX = frame.width - 1 - uprightX;
            rawY = frame.height - 1 - uprightY;
          } else if (rotation == 270) {
            rawX = frame.width - 1 - uprightY;
            rawY = uprightX;
          } else {
            rawX = uprightX;
            rawY = uprightY;
          }
          int rgb = _readPixel(frame, rawX, rawY);
          red += (rgb >> 16) & 0xFF;
          green += (rgb >> 8) & 0xFF;
          blue += rgb & 0xFF;
        }
      }
      output[index] = red / 4;
      output[index + 1] = green / 4;
      output[index + 2] = blue / 4;
      index += 3;
    }
  }
  return output;
}

/// Reads one pixel of the raw frame as 0xRRGGBB.
int _readPixel(CameraFrame frame, int x, int y) {
  if (frame.format == FrameFormat.rgba8888) {
    FramePlane plane = frame.planes[0];
    int offset = y * plane.bytesPerRow + x * 4;
    int red = plane.bytes[offset];
    int green = plane.bytes[offset + 1];
    int blue = plane.bytes[offset + 2];
    return (red << 16) | (green << 8) | blue;
  }
  if (frame.format == FrameFormat.bgra8888) {
    FramePlane plane = frame.planes[0];
    int offset = y * plane.bytesPerRow + x * 4;
    int blue = plane.bytes[offset];
    int green = plane.bytes[offset + 1];
    int red = plane.bytes[offset + 2];
    return (red << 16) | (green << 8) | blue;
  }

  FramePlane yPlane = frame.planes[0];
  int luma = yPlane.bytes[y * yPlane.bytesPerRow + x * yPlane.bytesPerPixel];
  int u;
  int v;
  if (frame.format == FrameFormat.nv21) {
    // After the Y rows come rows of V, U pairs, one pair per 2 x 2 block.
    int chromaStart = yPlane.bytesPerRow * frame.height;
    int offset = chromaStart + (y ~/ 2) * yPlane.bytesPerRow + (x ~/ 2) * 2;
    v = yPlane.bytes[offset];
    u = yPlane.bytes[offset + 1];
  } else {
    FramePlane uPlane = frame.planes[1];
    FramePlane vPlane = frame.planes[2];
    u = uPlane
        .bytes[(y ~/ 2) * uPlane.bytesPerRow + (x ~/ 2) * uPlane.bytesPerPixel];
    v = vPlane
        .bytes[(y ~/ 2) * vPlane.bytesPerRow + (x ~/ 2) * vPlane.bytesPerPixel];
  }
  return yuvToRgb(luma, u, v);
}

/// Converts one YUV pixel (full range, as phone cameras produce) to
/// 0xRRGGBB, using the standard BT.601 numbers.
int yuvToRgb(int luma, int u, int v) {
  double uShift = u - 128.0;
  double vShift = v - 128.0;
  int red = _clampByte(luma + 1.402 * vShift);
  int green = _clampByte(luma - 0.344136 * uShift - 0.714136 * vShift);
  int blue = _clampByte(luma + 1.772 * uShift);
  return (red << 16) | (green << 8) | blue;
}

/// Rounds a colour value and keeps it inside 0 to 255.
int _clampByte(double value) {
  int rounded = value.round();
  if (rounded < 0) {
    return 0;
  }
  if (rounded > 255) {
    return 255;
  }
  return rounded;
}
