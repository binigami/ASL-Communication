// The call screen. CallService runs the call itself (WebRTC audio and
// video, set up through the ASL Coms server); this page shows it and holds
// the two caption features that make a deaf-hearing call work:
//
//  * My signs: the call camera reads the user's fingerspelling into the
//    draft (CallSignReader). "Confirm & Share" sends it to the other phone
//    as a caption, so a misread letter can be fixed first.
//  * Caption my voice: speech to text turns what the user says into live
//    captions on the other phone (CallVoiceCaptioner).
//
// The other person's captions appear in the caption card as they arrive.
// When the call ends, CallService saves the call record and the caller's
// phone posts the transcript into the chat.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/profile_store.dart';
import 'package:final_project/data/tap_feedback.dart';
import 'package:final_project/data/time_format.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/screens/connect/call_cards.dart';
import 'package:final_project/screens/connect/call_controls.dart';
import 'package:final_project/screens/connect/call_video_area.dart';
import 'package:final_project/services/call_service.dart';
import 'package:final_project/services/call_sign_reader.dart';
import 'package:final_project/services/call_voice_captioner.dart';
import 'package:final_project/services/connect_service.dart';
import 'package:final_project/services/prediction_smoother.dart';
import 'package:final_project/theme/app_colors.dart';

/// How long the screen stays after the call ended, so the user can read why.
const Duration callEndedPause = Duration(seconds: 2);

/// The call page of one contact.
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.contact,
    required this.isVideo,
    this.isAnswering = false,
  });

  /// The person on the other side.
  final Contact contact;

  /// True for a video call, false for a voice call.
  final bool isVideo;

  /// True when the user just accepted an incoming call; false when the
  /// user is calling.
  final bool isAnswering;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final TextEditingController _draftController = TextEditingController();
  final TextEditingController _chatController = TextEditingController();

  /// Redraws the timer once a second while connected.
  Timer? _clockTimer;

  /// Closes the page a moment after the call ended.
  Timer? _closeTimer;

  bool _isMicrophoneOn = true;
  bool _isCameraOn = true;
  late bool _areSignsOn;
  bool _areCaptionsOn = true;
  late bool _isVoiceCaptionWanted;

  /// The letter the call camera sees right now, or ''.
  String _liveLetter = '';

  /// The line of the recognition card, for example 'Draft ready'.
  String _recognitionStatus = 'Waiting for the call to connect';

  CallSignReader? _signReader;
  CallVoiceCaptioner? _voiceCaptioner;

  @override
  void initState() {
    super.initState();
    // A hearing user mostly speaks and a deaf user mostly signs, so each
    // starts with the feature they need; both can switch either one.
    bool isHearing =
        ProfileStore.instance.currentProfile.hearingStatus == 'Hearing';
    _areSignsOn = !isHearing;
    _isVoiceCaptionWanted = isHearing;

    CallService service = CallService.instance;
    service.phase.addListener(_onPhaseChanged);
    service.captions.addListener(_onCaptionsChanged);
    service.mediaChanges.addListener(_onCaptionsChanged);
    ChatStore.instance.changes.addListener(_onCaptionsChanged);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (CallService.instance.phase.value == CallPhase.connected) {
        setState(() {});
      }
    });
    // The call starts after the first frame: starting it changes the call
    // phase, and this page must already be on screen to hear that.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) {
        return;
      }
      if (widget.isAnswering) {
        service.acceptIncoming();
      } else {
        service.startCall(widget.contact, isVideo: widget.isVideo);
      }
    });
  }

  @override
  void dispose() {
    CallService service = CallService.instance;
    service.phase.removeListener(_onPhaseChanged);
    service.captions.removeListener(_onCaptionsChanged);
    service.mediaChanges.removeListener(_onCaptionsChanged);
    ChatStore.instance.changes.removeListener(_onCaptionsChanged);
    _clockTimer?.cancel();
    _closeTimer?.cancel();
    _stopSignReader();
    _voiceCaptioner?.stop();
    // Leaving with the phone's back button still ends the call.
    if (service.isBusy) {
      service.hangUp();
    }
    _draftController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  void _onCaptionsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onPhaseChanged() {
    if (!mounted) {
      return;
    }
    CallPhase phase = CallService.instance.phase.value;
    if (phase == CallPhase.connected) {
      confirmFeedback();
      _recognitionStatus = 'Sign inside your camera picture';
    }
    if (phase == CallPhase.ended) {
      _stopSignReader();
      _voiceCaptioner?.stop();
      _closeTimer ??= Timer(callEndedPause, _closePage);
    }
    _syncFeatures();
    setState(() {});
  }

  void _closePage() {
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  // ----- Signs and voice captions ------------------------------------------

  /// Starts or stops the sign reader and the voice captioner to match the
  /// switches and the call state.
  void _syncFeatures() {
    bool isConnected = CallService.instance.phase.value == CallPhase.connected;
    bool hasCamera = CallService.instance.media?.hasCamera ?? false;
    if (isConnected && _areSignsOn && _isCameraOn && hasCamera) {
      _startSignReader();
    } else {
      _stopSignReader();
    }
    bool wantsVoice = isConnected && _isVoiceCaptionWanted && _isMicrophoneOn;
    if (wantsVoice && !(_voiceCaptioner?.isOn ?? false)) {
      _startVoiceCaptions();
    } else if (!wantsVoice && (_voiceCaptioner?.isOn ?? false)) {
      _voiceCaptioner?.stop();
    }
  }

  void _startSignReader() {
    if (_signReader?.isRunning ?? false) {
      return;
    }
    _signReader = CallSignReader(
      capture: () async => CallService.instance.media?.captureLocalFrame(),
      onPrediction: _onSignPrediction,
      onCommitted: _onSignCommitted,
    )..start();
  }

  void _stopSignReader() {
    _signReader?.stop();
    _signReader = null;
    _liveLetter = '';
  }

  void _onSignPrediction(SignPrediction prediction) {
    String letter = prediction.isLetter && prediction.confidence >= 0.85
        ? prediction.label
        : '';
    if (letter != _liveLetter && mounted) {
      setState(() {
        _liveLetter = letter;
      });
    }
  }

  void _onSignCommitted(String label) {
    String draft = _draftController.text;
    if (label == spaceLabel) {
      draft = '$draft ';
    } else if (label == deleteLabel) {
      if (draft.isNotEmpty) {
        draft = draft.substring(0, draft.length - 1);
      }
    } else {
      draft = '$draft$label';
    }
    tapFeedback();
    _draftController.text = draft;
    _onDraftChanged(draft);
  }

  Future<void> _startVoiceCaptions() async {
    CallVoiceCaptioner captioner = CallVoiceCaptioner(
      onCaption: (String id, String text, bool isFinal) {
        CallService.instance.sendCaption(
          text,
          source: captionFromSpeech,
          id: id,
          isFinal: isFinal,
        );
      },
      onStopped: _onVoiceCaptionsUnavailable,
    );
    _voiceCaptioner = captioner;
    bool isListening = await captioner.start();
    if (!isListening) {
      _onVoiceCaptionsUnavailable();
    }
  }

  void _onVoiceCaptionsUnavailable() {
    if (!mounted) {
      return;
    }
    setState(() {
      _isVoiceCaptionWanted = false;
    });
    _showMessage('Speech to text is not available on this phone');
  }

  // ----- Buttons -----------------------------------------------------------

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleMicrophone() {
    setState(() {
      _isMicrophoneOn = !_isMicrophoneOn;
    });
    CallService.instance.media?.setMicrophoneOn(_isMicrophoneOn);
    _syncFeatures();
  }

  void _toggleCamera() {
    setState(() {
      _isCameraOn = !_isCameraOn;
    });
    CallService.instance.media?.setCameraOn(_isCameraOn);
    _syncFeatures();
  }

  Future<void> _flipCamera() async {
    tapFeedback();
    try {
      await CallService.instance.media?.switchCamera();
    } catch (error) {
      if (mounted) {
        _showMessage('This phone has only one camera');
      }
    }
  }

  void _toggleSigns() {
    setState(() {
      _areSignsOn = !_areSignsOn;
    });
    _syncFeatures();
  }

  void _toggleCaptions() {
    setState(() {
      _areCaptionsOn = !_areCaptionsOn;
    });
  }

  void _onVoiceCaptionSwitched(bool isOn) {
    setState(() {
      _isVoiceCaptionWanted = isOn;
    });
    _syncFeatures();
  }

  Future<void> _endCall() async {
    await CallService.instance.hangUp();
    _closeTimer?.cancel();
    _closePage();
  }

  void _onDraftChanged(String text) {
    setState(() {
      _recognitionStatus = text.trim().isEmpty
          ? 'Sign inside your camera picture'
          : 'Draft ready';
    });
  }

  void _confirmAndShare() {
    String draft = _draftController.text.trim();
    if (draft.isEmpty) {
      _showMessage('The draft is empty');
      return;
    }
    if (!CallService.instance.isBusy) {
      _showMessage('The call has ended');
      return;
    }
    CallService.instance.sendCaption(draft, source: captionFromSigns);
    confirmFeedback();
    _draftController.clear();
    setState(() {
      _recognitionStatus = 'Sent ✓';
    });
  }

  void _sendChatMessage() {
    String text = _chatController.text.trim();
    if (text.isEmpty) {
      _showMessage('Write a message first');
      return;
    }
    ConnectService.instance.sendMessage(
      widget.contact.id,
      ChatMessage(
        type: messageTypeText,
        text: text,
        isMine: true,
        time: DateTime.now(),
      ),
    );
    CallService.instance.noteChatMessage(text);
    _chatController.clear();
  }

  // ----- Building ----------------------------------------------------------

  /// Returns the status line, for example 'Sara · Connected · 01:05'.
  String _statusText() {
    CallService service = CallService.instance;
    String name = widget.contact.name;
    switch (service.phase.value) {
      case CallPhase.idle:
      case CallPhase.calling:
        return '$name · Calling…';
      case CallPhase.ringing:
        return '$name · Ringing';
      case CallPhase.connecting:
        return '$name · Connecting…';
      case CallPhase.connected:
        return '$name · Connected · '
            '${durationText(service.call?.seconds ?? 0)}';
      case CallPhase.ended:
        return service.endMessage;
    }
  }

  Widget _buildStatusLine() {
    bool hasEnded = CallService.instance.phase.value == CallPhase.ended;
    return Text(
      _statusText(),
      textAlign: TextAlign.center,
      style: TextStyle(
        color: hasEnded ? AppColors.danger : AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildBody() {
    CallService service = CallService.instance;
    List<CaptionLine> captions = service.captions.value;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatusLine(),
          const SizedBox(height: 12),
          CallVideoArea(
            contact: widget.contact,
            isVideo: widget.isVideo,
            isCameraOn: _isCameraOn,
            isConnected: service.phase.value == CallPhase.connected,
            showSelfPreview: widget.isVideo || _areSignsOn,
            remoteView: service.media?.buildRemoteView(),
            localView: service.media?.buildLocalView(),
          ),
          const SizedBox(height: 12),
          if (_areSignsOn)
            CallRecognitionCard(
              draftController: _draftController,
              status: _recognitionStatus,
              liveLetter: _liveLetter,
              onDraftChanged: _onDraftChanged,
              onConfirmTapped: _confirmAndShare,
            ),
          if (_areSignsOn) const SizedBox(height: 12),
          if (_areCaptionsOn)
            CallCaptionCard(
              contactName: widget.contact.name,
              lines: captions
                  .map((CaptionLine line) => line.display(widget.contact.name))
                  .toList(),
              isVoiceCaptionOn: _isVoiceCaptionWanted,
              onVoiceCaptionChanged: _onVoiceCaptionSwitched,
            ),
          if (_areCaptionsOn) const SizedBox(height: 12),
          CallChatPanel(
            contactName: widget.contact.name,
            messages: ChatStore.instance.messagesFor(widget.contact.id),
            chatController: _chatController,
            onSendTapped: _sendChatMessage,
          ),
          const SizedBox(height: 12),
          CallControls(
            isMicrophoneOn: _isMicrophoneOn,
            isCameraOn: _isCameraOn,
            areSignsOn: _areSignsOn,
            areCaptionsOn: _areCaptionsOn,
            onMicrophoneTapped: _toggleMicrophone,
            onCameraTapped: _toggleCamera,
            onFlipTapped: _flipCamera,
            onEndCallTapped: _endCall,
            onSignsTapped: _toggleSigns,
            onCaptionsTapped: _toggleCaptions,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.headerDark,
        foregroundColor: Colors.white,
        title: Text(widget.isVideo ? 'Video call' : 'Voice call'),
      ),
      body: _buildBody(),
    );
  }
}
