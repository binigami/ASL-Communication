// Small sums on raw microphone audio, kept apart from the plugins so they
// are unit tested in test/sound_detection_test.dart.
//
// The microphone delivers 16-bit PCM: two bytes per sample, little-endian,
// from -32768 to 32767. YAMNet wants the same audio as numbers from -1 to 1.

import 'dart:math';
import 'dart:typed_data';

/// The sample rate YAMNet was trained on, in samples per second.
const int yamnetSampleRate = 16000;

/// How many samples YAMNet reads at once: 0.975 seconds.
const int yamnetWindowLength = 15600;

/// How far the window moves between two looks: half a second. Windows
/// overlap, so a short sound is never cut in half by the edge of a window.
const int yamnetHopLength = 8000;

/// The quietest level the meter shows, so the bars never disappear.
const double minimumMeterLevel = 0.05;

/// Turns 16-bit little-endian PCM bytes into samples from -1 to 1. An odd
/// last byte (half a sample) is ignored.
List<double> pcm16ToSamples(Uint8List bytes) {
  ByteData data = ByteData.sublistView(bytes);
  int count = bytes.length ~/ 2;
  List<double> samples = List<double>.filled(count, 0);
  for (int index = 0; index < count; index++) {
    samples[index] = data.getInt16(index * 2, Endian.little) / 32768.0;
  }
  return samples;
}

/// Returns how loud [samples] are for the meter, from [minimumMeterLevel]
/// to 1. The loudness is the RMS in decibels, with -60 dB (a quiet room)
/// at the bottom and 0 dB (the loudest the microphone can record) at the
/// top, because that is how ears judge loudness too.
double meterLevel(List<double> samples) {
  if (samples.isEmpty) {
    return minimumMeterLevel;
  }
  double sumOfSquares = 0;
  for (double sample in samples) {
    sumOfSquares += sample * sample;
  }
  double rms = sqrt(sumOfSquares / samples.length);
  if (rms <= 0) {
    return minimumMeterLevel;
  }
  double decibels = 20 * log(rms) / ln10;
  double level = (decibels + 60) / 60;
  if (level < minimumMeterLevel) {
    return minimumMeterLevel;
  }
  if (level > 1) {
    return 1;
  }
  return level;
}
