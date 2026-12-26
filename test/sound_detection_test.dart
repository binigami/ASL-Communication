// Unit tests for the sound alert pipeline: the audio sums, the rules that
// turn YAMNet scores into our six categories, the vibration numbers, the
// microphone hand-over to speech to text, and the real YAMNet model hearing
// a synthetic smoke alarm.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/alert_feedback_service.dart';
import 'package:final_project/services/audio_math.dart';
import 'package:final_project/services/sound_detection_service.dart';
import 'package:final_project/services/sound_event_detector.dart';
import 'package:final_project/services/speech_to_text_service.dart';
import 'package:final_project/services/yamnet_classifier.dart';

import 'platform_fakes.dart';
import 'test_helpers.dart';

/// The labels a small fake YAMNet knows, in output order.
const List<String> fakeLabels = [
  'Silence',
  'Smoke detector, smoke alarm',
  'Doorbell',
  'Siren',
];

/// Scores for [fakeLabels], all zero except [label] at [score].
List<double> scoresWith(String label, double score) {
  List<double> scores = List<double>.filled(fakeLabels.length, 0);
  scores[fakeLabels.indexOf(label)] = score;
  return scores;
}

bool allEnabled(String categoryId) => true;

void main() {
  setUp(clearAllStores);

  group('audio math', () {
    test('16-bit PCM becomes samples from -1 to 1', () {
      ByteData data = ByteData(6)
        ..setInt16(0, 32767, Endian.little)
        ..setInt16(2, -32768, Endian.little)
        ..setInt16(4, 0, Endian.little);
      List<double> samples = pcm16ToSamples(data.buffer.asUint8List());
      expect(samples.length, 3);
      expect(samples[0], closeTo(1, 0.001));
      expect(samples[1], -1);
      expect(samples[2], 0);
    });

    test('an odd last byte is ignored', () {
      expect(pcm16ToSamples(Uint8List(5)).length, 2);
    });

    test('the meter is quiet for silence and full for a loud tone', () {
      expect(meterLevel(List<double>.filled(100, 0)), minimumMeterLevel);
      expect(meterLevel(List<double>.filled(100, 1)), 1);
      // -20 dB sits two thirds of the way up the -60..0 dB scale.
      expect(meterLevel(List<double>.filled(100, 0.1)), closeTo(2 / 3, 0.01));
    });
  });

  group('sound event detector', () {
    test('a long sound needs two windows in a row', () {
      SoundEventDetector detector = SoundEventDetector(labels: fakeLabels);
      DateTime now = DateTime(2026, 1, 1, 12);
      List<double> alarm = scoresWith('Smoke detector, smoke alarm', 0.8);
      expect(detector.add(alarm, now, allEnabled), isNull);
      SoundDetection? detection = detector.add(alarm, now, allEnabled);
      expect(detection?.categoryId, 'smoke');
      expect(detection?.score, 0.8);
    });

    test('a short sound fires in one window', () {
      SoundEventDetector detector = SoundEventDetector(labels: fakeLabels);
      SoundDetection? detection = detector.add(
        scoresWith('Doorbell', 0.6),
        DateTime(2026),
        allEnabled,
      );
      expect(detection?.categoryId, 'doorbell');
    });

    test('a quiet score or a broken streak does not fire', () {
      SoundEventDetector detector = SoundEventDetector(labels: fakeLabels);
      DateTime now = DateTime(2026);
      expect(detector.add(scoresWith('Siren', 0.1), now, allEnabled), isNull);
      expect(detector.add(scoresWith('Siren', 0.9), now, allEnabled), isNull);
      expect(detector.add(scoresWith('Silence', 1), now, allEnabled), isNull);
      expect(detector.add(scoresWith('Siren', 0.9), now, allEnabled), isNull);
    });

    test('a fired sound waits for the cool-down before firing again', () {
      SoundEventDetector detector = SoundEventDetector(
        labels: fakeLabels,
        cooldown: const Duration(seconds: 15),
      );
      DateTime start = DateTime(2026, 1, 1, 12);
      List<double> bell = scoresWith('Doorbell', 0.9);
      expect(detector.add(bell, start, allEnabled), isNotNull);
      expect(
        detector.add(bell, start.add(const Duration(seconds: 5)), allEnabled),
        isNull,
      );
      expect(
        detector.add(bell, start.add(const Duration(seconds: 16)), allEnabled),
        isNotNull,
      );
    });

    test('a switched-off category is ignored', () {
      SoundEventDetector detector = SoundEventDetector(labels: fakeLabels);
      SoundDetection? detection = detector.add(
        scoresWith('Doorbell', 0.9),
        DateTime(2026),
        (String categoryId) => categoryId != 'doorbell',
      );
      expect(detection, isNull);
    });

    test('labels missing from the model are skipped, not a crash', () {
      SoundEventDetector detector = SoundEventDetector(labels: const ['Only']);
      expect(detector.categoryScore('smoke', [0.9]), 0);
    });

    test('every rule names labels that exist in the bundled YAMNet', () async {
      await YamnetClassifier.instance.load();
      List<String> labels = YamnetClassifier.instance.labels;
      for (SoundRule rule in soundRules) {
        for (String name in rule.labels) {
          expect(labels, contains(name), reason: '${rule.categoryId}: $name');
        }
      }
    });
  });

  group('vibration numbers', () {
    test('the strength becomes a motor amplitude from 1 to 255', () {
      expect(vibrationAmplitude(0), 1);
      expect(vibrationAmplitude(1), 255);
      expect(vibrationAmplitude(2), 255);
    });

    test('without amplitude control a stronger buzz lasts longer', () {
      Duration beat = const Duration(milliseconds: 700);
      expect(
        vibrationMilliseconds(1, beat),
        greaterThan(vibrationMilliseconds(0, beat)),
      );
      // A buzz never runs into the next beat.
      expect(
        vibrationMilliseconds(1, const Duration(milliseconds: 250)),
        lessThanOrEqualTo(200),
      );
    });
  });

  test('speech to text borrows the microphone and gives it back', () async {
    PlatformFakes.permissionAnswer = permissionGranted;
    SoundDetectionService service = SoundDetectionService.instance;
    await service.start();
    expect(service.status.value, SoundListeningStatus.listening);

    // The fake recogniser is unavailable, so listening fails at once and
    // the sound alerts must be listening again afterwards.
    bool isListening = await SpeechToTextService.instance.start(
      onWords: (String words) {},
      onDone: () {},
    );
    expect(isListening, isFalse);
    expect(service.status.value, SoundListeningStatus.listening);
    expect(PlatformFakes.microphone.isOpen, isTrue);
    await service.stop();
  });

  test('the real YAMNet hears a synthetic smoke alarm', () async {
    await YamnetClassifier.instance.load();
    YamnetClassifier yamnet = YamnetClassifier.instance;
    expect(yamnet.labels.length, 521);
    expect(yamnet.windowLength, yamnetWindowLength);

    // A smoke alarm: a loud 3.15 kHz tone, a quarter second on and off.
    Float32List alarm = Float32List(yamnet.windowLength);
    for (int index = 0; index < alarm.length; index++) {
      double time = index / yamnetSampleRate;
      bool isOn = (time % 0.5) < 0.25;
      alarm[index] = isOn ? 0.6 * sin(2 * pi * 3150 * time) : 0;
    }
    List<double> scores = await yamnet.score(alarm);

    SoundEventDetector detector = SoundEventDetector(labels: yamnet.labels);
    DateTime now = DateTime(2026);
    expect(detector.categoryScore('smoke', scores), greaterThan(0.5));
    detector.add(scores, now, allEnabled);
    SoundDetection? detection = detector.add(scores, now, allEnabled);
    expect(detection?.categoryId, 'smoke');

    // Silence wakes no category at all.
    List<double> quiet = await yamnet.score(Float32List(yamnet.windowLength));
    for (SoundRule rule in soundRules) {
      expect(detector.categoryScore(rule.categoryId, quiet), lessThan(0.1));
    }
    await yamnet.close();
  });
}
