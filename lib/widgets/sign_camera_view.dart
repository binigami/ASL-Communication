// The live camera box shared by Translate, Camera Practice and Find by
// Camera. It owns everything between the lens and a committed letter:
//
//   permission -> camera preview -> frames -> SignClassifier -> smoother
//
// and hands the screen two things: every guess (onPrediction, for the live
// letter pill) and every committed label (onCommitted, for the message).
//
// The camera only runs while [active] is true and the app is in front. It
// is switched off when the app goes to the background and back on when it
// returns, so the camera light never stays on behind the user's back.
//
// Every plugin call is wrapped in try/catch. On a phone with no camera, in
// the emulator without one, or in a widget test with no plugins, the box
// shows a calm "camera not available" message and the rest of the page
// keeps working.

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:final_project/data/profile_store.dart';
import 'package:final_project/services/camera_frame_converter.dart';
import 'package:final_project/services/prediction_smoother.dart';
import 'package:final_project/services/sign_classifier.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_motion.dart';
import 'package:final_project/widgets/dashed_box.dart';

/// The shortest gap between two frames sent to the model. About seven
/// frames a second is plenty for fingerspelling and keeps the phone cool.
const Duration frameInterval = Duration(milliseconds: 140);

/// What the camera box is doing.
enum SignCameraStatus {
  /// Switched off by the screen.
  off,

  /// Asking for permission, opening the camera or loading the model.
  starting,

  /// The preview is live and frames go to the model.
  running,

  /// The user said no to the camera permission.
  denied,

  /// The user said no and asked not to be asked again, so only the phone's
  /// Settings app can turn the camera back on.
  deniedForever,

  /// There is no camera, or the camera or the model failed to start.
  unavailable,
}

/// The live sign camera.
class SignCameraView extends StatefulWidget {
  const SignCameraView({
    super.key,
    required this.active,
    required this.onCommitted,
    this.onPrediction,
    this.onStatusChanged,
    this.useFrontCamera = true,
    this.offMessage = 'Camera is off',
    this.requiredFrames = 4,
  });

  /// True while the screen wants the camera on.
  final bool active;

  /// Called with each committed label: a letter, 'space' or 'del'.
  final void Function(String label) onCommitted;

  /// Called with every guess, a few times a second.
  final void Function(SignPrediction prediction)? onPrediction;

  /// Called when the box changes [SignCameraStatus].
  final void Function(SignCameraStatus status)? onStatusChanged;

  /// True for the selfie camera, false for the back camera.
  final bool useFrontCamera;

  /// The line shown while the camera is off.
  final String offMessage;

  /// How many agreeing frames commit a label.
  final int requiredFrames;

  @override
  State<SignCameraView> createState() => _SignCameraViewState();
}

class _SignCameraViewState extends State<SignCameraView>
    with WidgetsBindingObserver {
  CameraController? _controller;
  SignCameraStatus _status = SignCameraStatus.off;
  String _problem = '';

  late PredictionSmoother _smoother;
  SignPrediction? _lastPrediction;

  /// True while one frame is being classified; frames arriving meanwhile are
  /// dropped instead of queueing up.
  bool _isBusy = false;
  DateTime _lastFrameTime = DateTime.fromMillisecondsSinceEpoch(0);

  /// Counts start attempts, so a slow start that is overtaken by a stop (or
  /// by a newer start) throws its camera away instead of showing it.
  int _startGeneration = 0;

  @override
  void initState() {
    super.initState();
    _smoother = PredictionSmoother(requiredFrames: widget.requiredFrames);
    WidgetsBinding.instance.addObserver(this);
  }

  /// True when the camera should be running: the screen asked for it, its
  /// tab is the one on screen, and no other page covers it. HomeShell turns
  /// TickerMode off for hidden tabs, and a pushed page makes this route stop
  /// being the current one, so the camera switches itself off in both cases
  /// without any screen having to remember to do it.
  bool _wantsCamera() {
    bool tabIsShown = TickerMode.valuesOf(context).enabled;
    bool routeIsOnTop = ModalRoute.of(context)?.isCurrent ?? true;
    return widget.active && tabIsShown && routeIsOnTop;
  }

  /// The answer of [_wantsCamera] the last time it was checked.
  bool _wasWanted = false;

  /// Starts or stops the camera when [_wantsCamera] changes.
  void _syncCamera({bool forceRestart = false}) {
    bool isWanted = _wantsCamera();
    if (isWanted && (!_wasWanted || forceRestart)) {
      _startCamera();
    } else if (!isWanted && _wasWanted) {
      _stopCamera(SignCameraStatus.off);
    }
    _wasWanted = isWanted;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCamera();
  }

  @override
  void didUpdateWidget(SignCameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCamera(
      forceRestart: oldWidget.useFrontCamera != widget.useFrontCamera,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_controller != null) {
        _stopCamera(SignCameraStatus.off);
      }
    } else if (state == AppLifecycleState.resumed) {
      // Turn back on what the lifecycle switched off, and try again after a
      // trip to Settings. A plain "denied" waits for the Allow button
      // instead, because the permission dialog itself pauses the app and an
      // automatic retry would ask twice.
      bool shouldRestart =
          _status == SignCameraStatus.off ||
          _status == SignCameraStatus.deniedForever;
      if (_wasWanted && shouldRestart) {
        _startCamera();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _startGeneration++;
    _disposeController();
    super.dispose();
  }

  void _setStatus(SignCameraStatus status, {String problem = ''}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _status = status;
      _problem = problem;
    });
    widget.onStatusChanged?.call(status);
  }

  /// Asks for permission, opens the camera, loads the model and starts the
  /// frame stream.
  Future<void> _startCamera() async {
    int generation = ++_startGeneration;
    await _disposeController();
    _smoother.reset();
    _lastPrediction = null;
    _setStatus(SignCameraStatus.starting);

    try {
      PermissionStatus permission = await Permission.camera.request();
      if (generation != _startGeneration) {
        return;
      }
      if (permission.isPermanentlyDenied) {
        _setStatus(SignCameraStatus.deniedForever);
        return;
      }
      if (!permission.isGranted) {
        _setStatus(SignCameraStatus.denied);
        return;
      }

      List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty) {
        _setStatus(
          SignCameraStatus.unavailable,
          problem: 'This phone has no camera.',
        );
        return;
      }
      CameraLensDirection wanted = widget.useFrontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      CameraDescription camera = cameras.firstWhere(
        (CameraDescription description) => description.lensDirection == wanted,
        orElse: () => cameras.first,
      );

      await SignClassifier.instance.load();

      CameraController controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (generation != _startGeneration || !mounted) {
        await controller.dispose();
        return;
      }
      _controller = controller;
      await controller.startImageStream(
        (CameraImage image) => _onFrame(image, camera),
      );
      _setStatus(SignCameraStatus.running);
    } catch (error) {
      if (generation != _startGeneration) {
        return;
      }
      await _disposeController();
      _setStatus(
        SignCameraStatus.unavailable,
        problem: 'The camera is not available on this device.',
      );
    }
  }

  Future<void> _stopCamera(SignCameraStatus status) async {
    _startGeneration++;
    await _disposeController();
    _smoother.reset();
    _lastPrediction = null;
    _setStatus(status);
  }

  Future<void> _disposeController() async {
    CameraController? controller = _controller;
    _controller = null;
    if (controller == null) {
      return;
    }
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (error) {
      // The stream was already closed.
    }
    try {
      await controller.dispose();
    } catch (error) {
      // The camera was already released.
    }
  }

  /// Gets every camera frame; sends one to the model when the last one is
  /// done and enough time has passed.
  void _onFrame(CameraImage image, CameraDescription camera) {
    DateTime now = DateTime.now();
    if (_isBusy || now.difference(_lastFrameTime) < frameInterval) {
      return;
    }
    _isBusy = true;
    _lastFrameTime = now;

    // The plugin may reuse the frame's memory once this callback returns,
    // so the picture is converted right here, before any await.
    Stopwatch stopwatch = Stopwatch()..start();
    Float32List pixels;
    try {
      pixels = convertFrameToModelInput(
        cameraFrameFromImage(image),
        rotationDegrees: camera.sensorOrientation,
        mirror: camera.lensDirection == CameraLensDirection.front,
        size: SignClassifier.instance.inputSize,
      );
    } catch (error) {
      _isBusy = false;
      return;
    }
    _classify(pixels, stopwatch);
  }

  Future<void> _classify(Float32List pixels, Stopwatch stopwatch) async {
    try {
      SignPrediction raw = await SignClassifier.instance.classify(pixels);
      stopwatch.stop();
      if (!mounted || _controller == null) {
        return;
      }
      // The latency shown to developers covers the whole trip: conversion
      // plus inference.
      SignPrediction prediction = SignPrediction(
        label: raw.label,
        confidence: raw.confidence,
        latencyMs: stopwatch.elapsedMilliseconds,
      );
      String? committed = _smoother.add(prediction);
      setState(() {
        _lastPrediction = prediction;
      });
      widget.onPrediction?.call(prediction);
      if (committed != null) {
        widget.onCommitted(committed);
      }
    } catch (error) {
      // One bad frame is skipped; the next one gets a fresh try.
    } finally {
      _isBusy = false;
    }
  }

  // ----- Building -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedSwitcher(
          duration: AppMotion.normal,
          child: _status == SignCameraStatus.running && _controller != null
              ? _buildLivePreview(_controller!)
              : _buildMessageBox(),
        ),
      ),
    );
  }

  Widget _buildLivePreview(CameraController controller) {
    Size? previewSize = controller.value.previewSize;
    // previewSize is in the sensor's landscape orientation; the phone is
    // held upright, so width and height swap.
    double previewWidth = previewSize?.height ?? 480;
    double previewHeight = previewSize?.width ?? 640;
    bool showDetails = ProfileStore.instance.currentProfile.developerMode;
    return Stack(
      key: const ValueKey<String>('live'),
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewWidth,
            height: previewHeight,
            child: CameraPreview(controller),
          ),
        ),
        // The guide square matches the part of the picture the model reads.
        Center(
          child: FractionallySizedBox(
            widthFactor: cropFraction,
            heightFactor: cropFraction,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white70, width: 2),
              ),
            ),
          ),
        ),
        Positioned(left: 10, right: 10, bottom: 10, child: _buildLiveStrip()),
        if (showDetails)
          Positioned(top: 10, left: 10, child: _buildDeveloperDetails()),
      ],
    );
  }

  /// The strip at the bottom of the preview: the current guess and how
  /// close it is to being committed.
  Widget _buildLiveStrip() {
    SignPrediction? prediction = _lastPrediction;
    bool isSure =
        prediction != null &&
        prediction.confidence >= _smoother.minimumConfidence;
    String text = 'Show a letter inside the square';
    if (isSure) {
      text = 'Seeing ${_displayLabel(prediction.label)} — hold still';
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _smoother.progress.clamp(0.0, 1.0)),
              duration: AppMotion.fast,
              builder: (BuildContext context, double value, Widget? child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: Colors.white24,
                  color: AppColors.success,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The raw numbers developers want: label, confidence and latency.
  Widget _buildDeveloperDetails() {
    SignPrediction? prediction = _lastPrediction;
    String text = 'waiting for a frame';
    if (prediction != null) {
      int percent = (prediction.confidence * 100).round();
      text = '${prediction.label}  $percent%  ${prediction.latencyMs} ms';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  /// The dashed box shown whenever there is no live picture.
  Widget _buildMessageBox() {
    IconData icon = Icons.videocam_off_outlined;
    String title = widget.offMessage;
    String detail = 'Keep your hand inside the square when the camera is on.';
    Widget? action;

    if (_status == SignCameraStatus.starting) {
      return const Center(
        key: ValueKey<String>('starting'),
        child: CircularProgressIndicator(),
      );
    }
    if (_status == SignCameraStatus.denied) {
      icon = Icons.no_photography_outlined;
      title = 'Camera permission needed';
      detail =
          'ASL Coms reads your signs from the camera. '
          'Nothing is recorded or sent anywhere.';
      action = TextButton(onPressed: _startCamera, child: const Text('Allow'));
    } else if (_status == SignCameraStatus.deniedForever) {
      icon = Icons.no_photography_outlined;
      title = 'Camera is turned off for ASL Coms';
      detail = 'Turn it on in Settings, then come back.';
      action = TextButton(
        onPressed: () => openAppSettings(),
        child: const Text('Open settings'),
      );
    } else if (_status == SignCameraStatus.unavailable) {
      title = 'Camera not available';
      detail = _problem;
    }

    return DashedBox(
      key: ValueKey<String>('message-${_status.name}'),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: AppColors.textMuted),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (detail.isNotEmpty) const SizedBox(height: 6),
              if (detail.isNotEmpty)
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              if (action != null) const SizedBox(height: 6),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows 'space' and 'del' as words a person would say.
String _displayLabel(String label) {
  if (label == spaceLabel) {
    return 'Space';
  }
  if (label == deleteLabel) {
    return 'Delete';
  }
  return label;
}

/// Copies what the converter needs out of the camera plugin's frame.
CameraFrame cameraFrameFromImage(CameraImage image) {
  FrameFormat format = FrameFormat.yuv420;
  if (image.format.group == ImageFormatGroup.bgra8888) {
    format = FrameFormat.bgra8888;
  } else if (image.format.group == ImageFormatGroup.nv21 ||
      image.planes.length == 1) {
    format = FrameFormat.nv21;
  }
  List<FramePlane> planes = [];
  for (Plane plane in image.planes) {
    planes.add(
      FramePlane(
        bytes: plane.bytes,
        bytesPerRow: plane.bytesPerRow,
        bytesPerPixel: plane.bytesPerPixel ?? 1,
      ),
    );
  }
  return CameraFrame(
    width: image.width,
    height: image.height,
    format: format,
    planes: planes,
  );
}
