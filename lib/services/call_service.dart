// One call at a time, from the first ring to the transcript in the chat.
//
//   caller                       server relay                     callee
//   startCall ── offer ───────────────►───────────────────────► ringing
//                                                                (Accept)
//   connecting ◄─────────────────────◄──────────────── answer ── acceptIncoming
//         ◄──── ICE candidates both ways ────►
//   connected ◄═══════════ audio + video, peer to peer ═══════► connected
//         ◄──── caption lines both ways (speech and signs) ────►
//   hangUp ── hangup ─────────────────►──────────────────────► ended
//
// The set-up messages and the captions travel through the ASL Coms server
// with ConnectService.sendSignal (Phase 4); the audio and video go straight
// from phone to phone through WebRTC (CallMedia).
//
// Captions are the point of the feature: the hearing person's speech is
// turned into text on *their* phone (speech to text) and sent over, and
// the deaf person's signs are read on *their* phone (the Phase 2 model) and
// sent over after they confirm the draft. Both arrive as caption lines.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/time_format.dart';
import 'package:final_project/models/call_record.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/services/call_media.dart';
import 'package:final_project/services/connect_service.dart';
import 'package:final_project/services/sound_detection_service.dart';

/// Where a call is.
enum CallPhase {
  /// No call.
  idle,

  /// We called; the other phone is ringing.
  calling,

  /// Somebody is calling us; we have not answered yet.
  ringing,

  /// Answered; the phones are connecting.
  connecting,

  /// Audio (and video) are flowing.
  connected,

  /// Over. [CallService.endMessage] says why.
  ended,
}

/// Where a caption line came from.
const String captionFromSpeech = 'speech';
const String captionFromSigns = 'signs';

/// One line of live captions.
class CaptionLine {
  const CaptionLine({
    required this.id,
    required this.isMine,
    required this.source,
    required this.text,
    required this.isFinal,
    required this.atSecond,
  });

  /// The same id is sent again while a spoken sentence grows, so the line
  /// updates in place instead of repeating.
  final String id;

  /// True for what the user said or signed.
  final bool isMine;

  /// [captionFromSpeech] or [captionFromSigns].
  final String source;

  final String text;

  /// False while speech to text is still hearing the sentence.
  final bool isFinal;

  /// How far into the call it was said.
  final int atSecond;

  /// For example 'Sara (speech): Hi there'.
  String display(String contactName) {
    String who = isMine ? 'You' : contactName;
    return '$who ($source): $text';
  }
}

/// The call that is happening now.
class ActiveCall {
  ActiveCall({
    required this.callId,
    required this.contact,
    required this.isVideo,
    required this.isOutgoing,
  });

  final String callId;
  final Contact contact;
  final bool isVideo;
  final bool isOutgoing;

  /// When audio started flowing, or null if it never did.
  DateTime? connectedAt;

  /// How long the call has been connected, in seconds. CallService counts
  /// it up once a second while connected.
  int seconds = 0;
}

/// The one call of the app.
class CallService {
  // The one shared copy for the whole app.
  static final CallService instance = CallService._internal();
  CallService._internal();

  /// Makes the camera, microphone and peer connection. Tests swap in a fake.
  CallMedia Function() mediaFactory = WebRtcCallMedia.new;

  /// How long a call rings before it counts as not answered.
  Duration ringTimeout = const Duration(seconds: 30);

  /// Where the call is.
  final ValueNotifier<CallPhase> phase = ValueNotifier<CallPhase>(
    CallPhase.idle,
  );

  /// The live captions of the call, oldest first.
  final ValueNotifier<List<CaptionLine>> captions =
      ValueNotifier<List<CaptionLine>>(const []);

  /// Goes up when the other phone's video arrives, so the screen redraws.
  final ValueNotifier<int> mediaChanges = ValueNotifier<int>(0);

  /// HomeShell sets this to show the incoming call screen.
  void Function(ActiveCall call)? onIncomingCall;

  /// The call that is happening now, or the one that just ended.
  ActiveCall? call;

  /// The camera, microphone and peer connection of [call].
  CallMedia? media;

  /// Why the call ended, for example 'Sara declined'.
  String endMessage = '';

  /// Chat messages written during the call, for the transcript.
  final List<String> _chatNotes = [];

  bool _isListening = false;
  Map<String, dynamic>? _pendingOffer;
  final List<Map<String, dynamic>> _pendingIce = [];
  bool _hasRemoteDescription = false;
  bool _holdsMicrophone = false;
  Timer? _ringTimer;
  Timer? _secondsTimer;
  int _nextNumber = 0;

  /// True while a call is ringing or running.
  bool get isBusy =>
      phase.value != CallPhase.idle && phase.value != CallPhase.ended;

  /// Starts listening for calls. Safe to call many times.
  void attach() {
    if (_isListening) {
      return;
    }
    _isListening = true;
    ConnectService.instance.signalListeners.add(_onSignal);
  }

  // ----- Starting and answering --------------------------------------------

  /// Calls [contact]. Returns null when the call is ringing, or a message
  /// for the user when it could not start.
  Future<String?> startCall(Contact contact, {required bool isVideo}) async {
    attach();
    if (isBusy) {
      return 'You are already in a call';
    }
    _nextNumber++;
    _begin(
      ActiveCall(
        callId: 'call-${DateTime.now().microsecondsSinceEpoch}-$_nextNumber',
        contact: contact,
        isVideo: isVideo,
        isOutgoing: true,
      ),
      CallPhase.calling,
    );
    String? problem = await _openMedia();
    if (problem != null) {
      await _finish(problem, notifyOther: false);
      return problem;
    }
    Map<String, dynamic> offer;
    try {
      offer = await media!.createOffer();
    } catch (error) {
      await _finish('The call could not start', notifyOther: false);
      return endMessage;
    }
    String? relayProblem = await _send('offer', {
      'isVideo': isVideo,
      'sdp': offer,
    });
    if (relayProblem != null) {
      String message = relayProblem;
      if (relayProblem == 'That contact is offline') {
        message = '${contact.name} is offline';
      } else if (relayProblem == 'Not connected to the server') {
        message = 'You are offline. Calls need the ASL Coms server.';
      }
      await _finish(message, notifyOther: false);
      return message;
    }
    _ringTimer = Timer(ringTimeout, () {
      _send('hangup');
      _finish('No answer', notifyOther: false);
    });
    return null;
  }

  /// Answers the ringing call. Returns null, or a message for the user.
  Future<String?> acceptIncoming() async {
    ActiveCall? current = call;
    Map<String, dynamic>? offer = _pendingOffer;
    if (current == null || offer == null || phase.value != CallPhase.ringing) {
      return 'There is no call to answer';
    }
    _ringTimer?.cancel();
    phase.value = CallPhase.connecting;
    String? problem = await _openMedia();
    if (problem != null) {
      await _send('decline');
      await _finish(problem, notifyOther: false);
      return problem;
    }
    try {
      Map<String, dynamic> answer = await media!.answerOffer(offer);
      _hasRemoteDescription = true;
      await _flushIce();
      await _send('answer', {'sdp': answer});
    } catch (error) {
      await _finish('The call could not connect');
      return endMessage;
    }
    return null;
  }

  /// Turns the ringing call down.
  Future<void> declineIncoming() async {
    if (phase.value != CallPhase.ringing) {
      return;
    }
    await _send('decline');
    await _finish('You declined the call', notifyOther: false);
  }

  /// Ends the call (or stops it ringing).
  Future<void> hangUp() async {
    if (!isBusy) {
      return;
    }
    await _finish('Call ended');
  }

  /// Forgets an ended call, so the next one starts clean.
  void reset() {
    if (isBusy) {
      return;
    }
    call = null;
    endMessage = '';
    captions.value = const [];
    phase.value = CallPhase.idle;
  }

  void _begin(ActiveCall newCall, CallPhase startPhase) {
    call = newCall;
    endMessage = '';
    captions.value = const [];
    _chatNotes.clear();
    _pendingIce.clear();
    _hasRemoteDescription = false;
    _pendingOffer = null;
    phase.value = startPhase;
  }

  /// Asks for the camera and microphone, and opens them.
  Future<String?> _openMedia() async {
    try {
      Map<Permission, PermissionStatus> answers = await [
        Permission.microphone,
        Permission.camera,
      ].request();
      if (answers[Permission.microphone]?.isGranted != true) {
        return 'Calls need the microphone. Allow it in Settings.';
      }
    } catch (error) {
      // No permission plugin (a desktop test run): let the media decide.
    }
    // The sound alerts let go of the microphone for the call.
    await SoundDetectionService.instance.suspend();
    _holdsMicrophone = true;

    CallMedia newMedia = mediaFactory();
    media = newMedia;
    newMedia.onIceCandidate = (Map<String, dynamic> candidate) {
      _send('ice', {'candidate': candidate});
    };
    newMedia.onConnectionChanged = _onConnectionChanged;
    newMedia.onRemoteMedia = () => mediaChanges.value++;
    try {
      // The camera opens in a voice call too, so the user's signs can be
      // read; it is only sent to the other phone in a video call.
      await newMedia.open(sendVideo: call!.isVideo, useCamera: true);
    } catch (error) {
      return 'The camera or microphone could not start';
    }
    return null;
  }

  void _onConnectionChanged(bool isConnected) {
    ActiveCall? current = call;
    if (current == null) {
      return;
    }
    if (isConnected && phase.value == CallPhase.connecting) {
      current.connectedAt = DateTime.now();
      _secondsTimer?.cancel();
      _secondsTimer = Timer.periodic(const Duration(seconds: 1), (Timer _) {
        current.seconds++;
      });
      phase.value = CallPhase.connected;
    } else if (!isConnected && phase.value == CallPhase.connected) {
      _finish('The connection was lost');
    }
  }

  // ----- Signals from the other phone --------------------------------------

  void _onSignal(String fromUserId, Object? data) {
    if (data is! Map) {
      return;
    }
    Map<String, dynamic> signal = Map<String, dynamic>.from(data);
    String kind = jsonString(signal, 'kind', '');
    String callId = jsonString(signal, 'callId', '');

    if (kind == 'offer') {
      _onOffer(fromUserId, callId, signal);
      return;
    }
    ActiveCall? current = call;
    if (current == null ||
        current.callId != callId ||
        current.contact.id != fromUserId ||
        !isBusy) {
      return;
    }
    String name = current.contact.name;
    if (kind == 'answer' && phase.value == CallPhase.calling) {
      _onAnswer(jsonObject(signal, 'sdp'));
    } else if (kind == 'ice') {
      _onIce(jsonObject(signal, 'candidate'));
    } else if (kind == 'decline') {
      _finish('$name declined the call', notifyOther: false);
    } else if (kind == 'busy') {
      _finish('$name is in another call', notifyOther: false);
    } else if (kind == 'hangup') {
      String message = phase.value == CallPhase.ringing
          ? 'Missed call from $name'
          : '$name ended the call';
      _finish(message, notifyOther: false);
    } else if (kind == 'caption') {
      _addCaption(
        CaptionLine(
          id: 'them-${jsonString(signal, 'id', '')}',
          isMine: false,
          source: jsonString(signal, 'source', captionFromSpeech),
          text: jsonString(signal, 'text', ''),
          isFinal: jsonBool(signal, 'final', true),
          atSecond: current.seconds,
        ),
      );
    }
  }

  void _onOffer(String fromUserId, String callId, Map<String, dynamic> signal) {
    if (isBusy) {
      // One call at a time: the caller hears that we are busy.
      ConnectService.instance.sendSignal(fromUserId, {
        'kind': 'busy',
        'callId': callId,
      });
      return;
    }
    Contact? contact = ChatStore.instance.findContact(fromUserId);
    if (contact == null) {
      return;
    }
    _begin(
      ActiveCall(
        callId: callId,
        contact: contact,
        isVideo: jsonBool(signal, 'isVideo', false),
        isOutgoing: false,
      ),
      CallPhase.ringing,
    );
    _pendingOffer = jsonObject(signal, 'sdp');
    _ringTimer = Timer(ringTimeout, () {
      _finish('Missed call from ${contact.name}', notifyOther: false);
    });
    onIncomingCall?.call(call!);
  }

  Future<void> _onAnswer(Map<String, dynamic> answer) async {
    _ringTimer?.cancel();
    phase.value = CallPhase.connecting;
    try {
      await media?.acceptAnswer(answer);
      _hasRemoteDescription = true;
      await _flushIce();
    } catch (error) {
      await _finish('The call could not connect');
    }
  }

  Future<void> _onIce(Map<String, dynamic> candidate) async {
    // A candidate can arrive before the offer or answer it belongs to has
    // been applied; it waits until then.
    if (!_hasRemoteDescription || media == null) {
      _pendingIce.add(candidate);
      return;
    }
    try {
      await media!.addIceCandidate(candidate);
    } catch (error) {
      // One bad candidate does not end the call; others will work.
    }
  }

  Future<void> _flushIce() async {
    List<Map<String, dynamic>> waiting = List.of(_pendingIce);
    _pendingIce.clear();
    for (Map<String, dynamic> candidate in waiting) {
      await _onIce(candidate);
    }
  }

  // ----- Captions ----------------------------------------------------------

  /// Shows a caption on this phone and sends it to the other one. A
  /// sentence that is still growing keeps the same [id] with [isFinal]
  /// false, so both phones update the line in place.
  void sendCaption(
    String text, {
    required String source,
    String? id,
    bool isFinal = true,
  }) {
    ActiveCall? current = call;
    String clean = text.trim();
    if (current == null || clean.isEmpty || !isBusy) {
      return;
    }
    _nextNumber++;
    String captionId = id ?? 'c$_nextNumber';
    _addCaption(
      CaptionLine(
        id: 'me-$captionId',
        isMine: true,
        source: source,
        text: clean,
        isFinal: isFinal,
        atSecond: current.seconds,
      ),
    );
    _send('caption', {
      'id': captionId,
      'source': source,
      'text': clean,
      'final': isFinal,
    });
  }

  /// Notes a chat message written during the call, for the transcript.
  void noteChatMessage(String text) {
    ActiveCall? current = call;
    if (current == null) {
      return;
    }
    _chatNotes.add('${durationText(current.seconds)} You (chat): $text');
  }

  void _addCaption(CaptionLine line) {
    if (line.text.isEmpty) {
      return;
    }
    List<CaptionLine> lines = List.of(captions.value);
    int existing = lines.indexWhere((CaptionLine old) => old.id == line.id);
    if (existing >= 0) {
      lines[existing] = line;
    } else {
      lines.add(line);
    }
    captions.value = lines;
  }

  /// The call written out line by line, for the summary in the chat.
  List<String> transcript() {
    ActiveCall? current = call;
    String name = current?.contact.name ?? '';
    List<String> lines = [];
    for (CaptionLine line in captions.value) {
      lines.add('${durationText(line.atSecond)} ${line.display(name)}');
    }
    lines.addAll(_chatNotes);
    return lines;
  }

  // ----- Ending ------------------------------------------------------------

  Future<String?> _send(String kind, [Map<String, dynamic> fields = const {}]) {
    ActiveCall? current = call;
    if (current == null) {
      return Future<String?>.value('No call');
    }
    return ConnectService.instance.sendSignal(current.contact.id, {
      ...fields,
      'kind': kind,
      'callId': current.callId,
    });
  }

  Future<void> _finish(String message, {bool notifyOther = true}) async {
    ActiveCall? current = call;
    if (current == null || phase.value == CallPhase.ended) {
      return;
    }
    _ringTimer?.cancel();
    _ringTimer = null;
    _secondsTimer?.cancel();
    _secondsTimer = null;
    bool wasConnected = current.connectedAt != null;
    int seconds = current.seconds;
    endMessage = message;
    phase.value = CallPhase.ended;
    if (notifyOther) {
      unawaited(_send('hangup'));
    }

    CallMedia? oldMedia = media;
    media = null;
    try {
      await oldMedia?.close();
    } catch (error) {
      // Already closed.
    }
    if (_holdsMicrophone) {
      _holdsMicrophone = false;
      await SoundDetectionService.instance.resume();
    }

    ChatStore.instance.addCallRecord(
      CallRecord(
        contactId: current.contact.id,
        isVideo: current.isVideo,
        isOutgoing: current.isOutgoing,
        durationSeconds: seconds,
        time: DateTime.now(),
      ),
    );
    // The caller leaves the summary, so the chat gets it once, not twice.
    if (current.isOutgoing && wasConnected) {
      ConnectService.instance.sendMessage(
        current.contact.id,
        ChatMessage(
          type: messageTypeCallSummary,
          text: 'Call with ${current.contact.name}',
          isMine: true,
          time: DateTime.now(),
          isVideoCall: current.isVideo,
          callDurationSeconds: seconds,
          transcriptLines: transcript(),
        ),
      );
    }
  }

  /// Puts everything back at once. Only the tests use this.
  void forgetForTests() {
    _ringTimer?.cancel();
    _ringTimer = null;
    _secondsTimer?.cancel();
    _secondsTimer = null;
    _isListening = false;
    media = null;
    call = null;
    endMessage = '';
    _pendingOffer = null;
    _pendingIce.clear();
    _chatNotes.clear();
    _hasRemoteDescription = false;
    _holdsMicrophone = false;
    onIncomingCall = null;
    captions.value = const [];
    phase.value = CallPhase.idle;
    mediaChanges.value = 0;
    mediaFactory = WebRtcCallMedia.new;
    ringTimeout = const Duration(seconds: 30);
  }
}
