// Listens to the room and raises an alert when it hears one of the six
// sounds. It is one shared service, not part of the Alerts page, so it keeps
// listening while the user is on any tab; HomeShell receives onDetection and
// opens the flashing alert screen over whatever is on screen.
//
//   microphone (16 kHz, 16-bit PCM)
//     → samples from -1 to 1, a meter level per chunk
//     → 0.975 s windows, half a second apart
//     → YamnetClassifier.score   (521 AudioSet scores)
//     → SoundEventDetector       (our 6 categories, streaks, cool-down)
//     → onDetection
//
// Android only lets an app record while it is on screen (background
// recording needs a foreground service, which is out of scope), so the
// microphone is closed when the app goes to the background and opened
// again when it returns. Speech to text and calls need the microphone too,
// so they borrow it with suspend() and give it back with resume(). Borrows
// are counted: during a call with live captions both hold it, and the
// alerts only come back when the last one gives it back.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/services/audio_math.dart';
import 'package:final_project/services/sound_event_detector.dart';
import 'package:final_project/services/yamnet_classifier.dart';

/// How many bars the live meter shows.
const int meterBarCount = 20;

/// What the microphone is doing.
enum SoundListeningStatus {
  /// Not listening.
  off,

  /// Asking for permission, loading the model or opening the microphone.
  starting,

  /// Listening and scoring the room.
  listening,

  /// Lent to speech to text for a moment; it comes back by itself.
  paused,

  /// The user said no to the microphone permission.
  denied,

  /// The user said no for good; only Settings can change it.
  deniedForever,

  /// There is no microphone, or it or the model failed to start.
  unavailable,
}

/// Something that delivers raw microphone audio. The app uses
/// [RecordMicrophone]; the tests use a fake that plays prepared audio.
abstract class MicrophoneSource {
  /// Opens the microphone and returns 16 kHz mono 16-bit PCM chunks.
  Future<Stream<Uint8List>> start();

  /// Closes the microphone.
  Future<void> stop();
}

/// The real microphone, through the record package.
class RecordMicrophone implements MicrophoneSource {
  AudioRecorder? _recorder;

  @override
  Future<Stream<Uint8List>> start() async {
    AudioRecorder recorder = AudioRecorder();
    _recorder = recorder;
    return recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: yamnetSampleRate,
        numChannels: 1,
        // The room is what we want to hear, so the phone must not clean it
        // up the way it would for a phone call.
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
        androidConfig: AndroidRecordConfig(audioSource: AndroidAudioSource.mic),
      ),
    );
  }

  @override
  Future<void> stop() async {
    AudioRecorder? recorder = _recorder;
    _recorder = null;
    if (recorder == null) {
      return;
    }
    try {
      await recorder.stop();
    } finally {
      await recorder.dispose();
    }
  }
}

/// The one shared sound listener of the app.
class SoundDetectionService with WidgetsBindingObserver {
  // The one shared copy for the whole app.
  static final SoundDetectionService instance =
      SoundDetectionService._internal();
  SoundDetectionService._internal();

  /// Makes the microphone. The tests swap in a fake.
  MicrophoneSource Function() microphoneFactory = RecordMicrophone.new;

  /// When set, scores windows instead of YAMNet, so the tests can decide
  /// what the "model" hears. [labelsForTests] then names the scores.
  Future<List<double>> Function(Float32List window)? scorerForTests;
  List<String> labelsForTests = const [];

  /// What the microphone is doing.
  final ValueNotifier<SoundListeningStatus> status =
      ValueNotifier<SoundListeningStatus>(SoundListeningStatus.off);

  /// The last [meterBarCount] loudness levels, oldest first.
  final ValueNotifier<List<double>> levels = ValueNotifier<List<double>>(
    List<double>.filled(meterBarCount, minimumMeterLevel),
  );

  /// The loudest AudioSet sound of the last window with its score, for
  /// example 'Speech 62%'. The Alerts page shows it in developer mode.
  final ValueNotifier<String> loudestSound = ValueNotifier<String>('');

  /// Called when one of the six sounds is detected. HomeShell sets it.
  void Function(SoundDetection detection)? onDetection;

  /// True while the user wants the app to listen.
  bool _isWanted = false;

  /// How many features have borrowed the microphone right now.
  int _borrowers = 0;

  /// True while somebody has borrowed the microphone.
  bool get _isSuspended => _borrowers > 0;

  bool _isObservingLifecycle = false;
  MicrophoneSource? _microphone;
  StreamSubscription<Uint8List>? _subscription;
  SoundEventDetector? _detector;
  List<String> _labels = const [];
  int _windowLength = yamnetWindowLength;

  /// Samples heard but not yet scored.
  final List<double> _pending = [];

  /// True while one window is with the model; windows arriving meanwhile
  /// are skipped instead of queueing up.
  bool _isScoring = false;

  DateTime _lastLevelUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  final List<double> _levelHistory = List<double>.filled(
    meterBarCount,
    minimumMeterLevel,
    growable: true,
  );

  /// Counts openings, so a slow start overtaken by a stop gives up.
  int _generation = 0;

  /// True while the user wants the app to listen.
  bool get isWanted => _isWanted;

  /// Starts listening (asks for the microphone the first time).
  Future<void> start() async {
    _isWanted = true;
    if (!_isObservingLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _isObservingLifecycle = true;
    }
    if (_isSuspended) {
      // A call or speech to text has the microphone; listening starts
      // when it is given back.
      status.value = SoundListeningStatus.paused;
      return;
    }
    await _open();
  }

  /// Stops listening.
  Future<void> stop() async {
    _isWanted = false;
    await _close(SoundListeningStatus.off);
  }

  /// Borrows the microphone, for speech to text or a call. Every suspend()
  /// must be matched by one resume().
  Future<void> suspend() async {
    _borrowers++;
    bool isOpen =
        status.value == SoundListeningStatus.listening ||
        status.value == SoundListeningStatus.starting;
    if (_isWanted && isOpen) {
      await _close(SoundListeningStatus.paused);
    }
  }

  /// Gives the microphone back. Listening starts again once nobody else
  /// holds it.
  Future<void> resume() async {
    if (_borrowers == 0) {
      return;
    }
    _borrowers--;
    if (_borrowers == 0 &&
        _isWanted &&
        status.value == SoundListeningStatus.paused) {
      await _open();
    }
  }

  /// Puts the service back to "off" at once, without waiting for the
  /// microphone. Only the tests use this, between one test and the next.
  void forgetForTests() {
    _generation++;
    _isWanted = false;
    _borrowers = 0;
    _subscription = null;
    _microphone = null;
    _pending.clear();
    _isScoring = false;
    _detector = null;
    onDetection = null;
    status.value = SoundListeningStatus.off;
    _levelHistory.fillRange(0, meterBarCount, minimumMeterLevel);
    levels.value = List<double>.of(_levelHistory);
    loudestSound.value = '';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isWanted) {
      return;
    }
    // "inactive" is not enough: the permission dialog itself makes the app
    // inactive, and closing the microphone then would undo the request.
    bool isOpen =
        status.value == SoundListeningStatus.listening ||
        status.value == SoundListeningStatus.starting;
    if (state == AppLifecycleState.paused && isOpen) {
      _close(SoundListeningStatus.paused);
    } else if (state == AppLifecycleState.resumed && !_isSuspended) {
      SoundListeningStatus current = status.value;
      if (current == SoundListeningStatus.paused ||
          current == SoundListeningStatus.deniedForever) {
        _open();
      }
    }
  }

  Future<void> _open() async {
    int generation = ++_generation;
    await _closeMicrophone();
    status.value = SoundListeningStatus.starting;
    try {
      PermissionStatus permission = await Permission.microphone.request();
      if (generation != _generation) {
        return;
      }
      if (permission.isPermanentlyDenied) {
        status.value = SoundListeningStatus.deniedForever;
        return;
      }
      if (!permission.isGranted) {
        status.value = SoundListeningStatus.denied;
        return;
      }

      if (scorerForTests == null) {
        await YamnetClassifier.instance.load();
        _labels = YamnetClassifier.instance.labels;
        _windowLength = YamnetClassifier.instance.windowLength;
      } else {
        _labels = labelsForTests;
        _windowLength = yamnetWindowLength;
      }
      _detector = SoundEventDetector(labels: _labels);

      MicrophoneSource microphone = microphoneFactory();
      Stream<Uint8List> audio = await microphone.start();
      if (generation != _generation) {
        await microphone.stop();
        return;
      }
      _microphone = microphone;
      _pending.clear();
      _subscription = audio.listen(
        _onAudio,
        onError: (Object error) {
          _close(SoundListeningStatus.unavailable);
        },
      );
      status.value = SoundListeningStatus.listening;
    } catch (error) {
      if (generation != _generation) {
        return;
      }
      await _closeMicrophone();
      status.value = SoundListeningStatus.unavailable;
    }
  }

  Future<void> _close(SoundListeningStatus newStatus) async {
    _generation++;
    // The page is told straight away; closing the microphone itself can
    // take a moment and must not keep the button saying "Stop listening".
    _pending.clear();
    _detector?.reset();
    _levelHistory.fillRange(0, meterBarCount, minimumMeterLevel);
    levels.value = List<double>.of(_levelHistory);
    loudestSound.value = '';
    status.value = newStatus;
    await _closeMicrophone();
  }

  Future<void> _closeMicrophone() async {
    StreamSubscription<Uint8List>? subscription = _subscription;
    MicrophoneSource? microphone = _microphone;
    _subscription = null;
    _microphone = null;
    try {
      // The microphone is closed first, then the listener is dropped; the
      // cancel is not waited for, because nothing more can arrive anyway.
      await microphone?.stop();
      unawaited(subscription?.cancel());
    } catch (error) {
      // The microphone was already closed.
    }
  }

  /// Gets every chunk of audio from the microphone.
  void _onAudio(Uint8List bytes) {
    List<double> samples = pcm16ToSamples(bytes);
    _pushLevel(meterLevel(samples));

    _pending.addAll(samples);
    if (_pending.length < _windowLength) {
      return;
    }
    Float32List window = Float32List.fromList(
      _pending.sublist(0, _windowLength),
    );
    _pending.removeRange(0, yamnetHopLength.clamp(1, _windowLength));
    // If the phone falls behind, old audio is dropped so alerts stay about
    // what is happening now.
    if (_pending.length > _windowLength * 2) {
      _pending.removeRange(0, _pending.length - _windowLength);
    }
    if (!_isScoring) {
      _scoreWindow(window);
    }
  }

  /// Adds one loudness level to the meter, at most about 12 times a second.
  void _pushLevel(double level) {
    _levelHistory.removeAt(0);
    _levelHistory.add(level);
    DateTime now = DateTime.now();
    if (now.difference(_lastLevelUpdate) < const Duration(milliseconds: 80)) {
      return;
    }
    _lastLevelUpdate = now;
    levels.value = List<double>.of(_levelHistory);
  }

  Future<void> _scoreWindow(Float32List window) async {
    _isScoring = true;
    try {
      Future<List<double>> Function(Float32List) scorer =
          scorerForTests ?? YamnetClassifier.instance.score;
      List<double> scores = await scorer(window);
      if (status.value != SoundListeningStatus.listening) {
        return;
      }
      _updateLoudestSound(scores);
      SoundDetection? detection = _detector?.add(
        scores,
        DateTime.now(),
        AlertStore.instance.isCategoryEnabled,
      );
      if (detection != null) {
        onDetection?.call(detection);
      }
    } catch (error) {
      // One bad window is skipped; the next one gets a fresh try.
    } finally {
      _isScoring = false;
    }
  }

  void _updateLoudestSound(List<double> scores) {
    int best = -1;
    for (int index = 0; index < scores.length; index++) {
      if (best < 0 || scores[index] > scores[best]) {
        best = index;
      }
    }
    if (best < 0 || best >= _labels.length) {
      return;
    }
    int percent = (scores[best] * 100).round();
    loudestSound.value = '${_labels[best]} $percent%';
  }
}
