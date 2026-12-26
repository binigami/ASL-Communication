// The audio and video side of a call: the phone's camera and microphone,
// the WebRTC peer connection that carries them to the other phone, and the
// two video views. CallService decides *when* things happen (ringing,
// answering, hanging up); this file only does *how*.
//
// It sits behind the small CallMedia interface, so the tests can drive the
// whole call flow with a fake that pretends to connect, while the app uses
// WebRtcCallMedia, built on flutter_webrtc.
//
// The connection is peer to peer: the ASL Coms server only relays the set-up
// messages (offer, answer, ICE candidates). A public STUN server lets two
// phones on different networks find each other; phones behind strict
// mobile networks may also need a TURN relay, which can be given at build
// time:
//   --dart-define=ASL_TURN_URL=turn:turn.example.com:3478
//   --dart-define=ASL_TURN_USER=... --dart-define=ASL_TURN_PASS=...

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'package:final_project/theme/app_colors.dart';

const String _turnUrl = String.fromEnvironment('ASL_TURN_URL');
const String _turnUser = String.fromEnvironment('ASL_TURN_USER');
const String _turnPass = String.fromEnvironment('ASL_TURN_PASS');

/// The ICE servers every call uses.
List<Map<String, dynamic>> iceServers() {
  List<Map<String, dynamic>> servers = [
    {'urls': 'stun:stun.l.google.com:19302'},
  ];
  if (_turnUrl.isNotEmpty) {
    servers.add({
      'urls': _turnUrl,
      'username': _turnUser,
      'credential': _turnPass,
    });
  }
  return servers;
}

/// What a call needs from the camera, the microphone and the network.
abstract class CallMedia {
  /// Called with each ICE candidate to send to the other phone.
  void Function(Map<String, dynamic> candidate)? onIceCandidate;

  /// Called with true once audio and video flow, false if they stop.
  void Function(bool isConnected)? onConnectionChanged;

  /// Called when the other phone's video arrives, so the screen redraws.
  void Function()? onRemoteMedia;

  /// Opens the microphone, and the camera when [useCamera] is true. The
  /// camera is sent to the other phone only when [sendVideo] is true; in a
  /// voice call it can still be opened just to read the user's signs.
  Future<void> open({required bool sendVideo, required bool useCamera});

  /// Makes the offer the caller sends.
  Future<Map<String, dynamic>> createOffer();

  /// Takes the caller's offer and returns the answer to send back.
  Future<Map<String, dynamic>> answerOffer(Map<String, dynamic> offer);

  /// Takes the answer the other phone sent back.
  Future<void> acceptAnswer(Map<String, dynamic> answer);

  /// Adds one ICE candidate the other phone found.
  Future<void> addIceCandidate(Map<String, dynamic> candidate);

  /// Mutes or unmutes the microphone.
  void setMicrophoneOn(bool isOn);

  /// Stops or starts sending the camera picture.
  void setCameraOn(bool isOn);

  /// Swaps the front and back camera.
  Future<void> switchCamera();

  /// True when a local camera is open.
  bool get hasCamera;

  /// Returns one picture from the local camera, encoded (JPEG or PNG), or
  /// null when there is no camera. Used to read the user's signs.
  Future<Uint8List?> captureLocalFrame();

  /// The other phone's video.
  Widget buildRemoteView();

  /// The small picture of the user's own camera.
  Widget buildLocalView();

  /// Hangs up the connection and releases the camera and microphone.
  Future<void> close();
}

/// The real media, through flutter_webrtc.
class WebRtcCallMedia implements CallMedia {
  @override
  void Function(Map<String, dynamic> candidate)? onIceCandidate;

  @override
  void Function(bool isConnected)? onConnectionChanged;

  @override
  void Function()? onRemoteMedia;

  RTCPeerConnection? _connection;
  MediaStream? _localStream;
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  bool _renderersReady = false;
  bool _hasRemoteVideo = false;

  @override
  bool get hasCamera => _localStream?.getVideoTracks().isNotEmpty ?? false;

  @override
  Future<void> open({required bool sendVideo, required bool useCamera}) async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    _renderersReady = true;

    Map<String, dynamic> constraints = {
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': useCamera
          ? {
              'facingMode': 'user',
              'width': {'ideal': 640},
              'height': {'ideal': 480},
            }
          : false,
    };
    MediaStream stream = await navigator.mediaDevices.getUserMedia(constraints);
    _localStream = stream;
    _localRenderer.srcObject = stream;

    RTCPeerConnection connection = await createPeerConnection({
      'iceServers': iceServers(),
      'sdpSemantics': 'unified-plan',
    });
    _connection = connection;

    for (MediaStreamTrack track in stream.getAudioTracks()) {
      await connection.addTrack(track, stream);
    }
    if (sendVideo) {
      for (MediaStreamTrack track in stream.getVideoTracks()) {
        await connection.addTrack(track, stream);
      }
    }

    connection.onIceCandidate = (RTCIceCandidate candidate) {
      if (candidate.candidate == null) {
        return;
      }
      onIceCandidate?.call({
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
    };
    connection.onTrack = (RTCTrackEvent event) {
      if (event.streams.isEmpty) {
        return;
      }
      _remoteRenderer.srcObject = event.streams.first;
      if (event.track.kind == 'video') {
        _hasRemoteVideo = true;
      }
      onRemoteMedia?.call();
    };
    connection.onConnectionState = (RTCPeerConnectionState state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        onConnectionChanged?.call(true);
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        // "Disconnected" is not reported: WebRTC often recovers from it by
        // itself (a Wi-Fi hiccup). Only a failed connection ends the call.
        onConnectionChanged?.call(false);
      }
    };

    // A video call is held up to the face, so the loudspeaker is used; a
    // voice call stays on the earpiece unless the user changes it.
    await Helper.setSpeakerphoneOn(sendVideo);
  }

  Map<String, dynamic> _descriptionJson(RTCSessionDescription description) {
    return {'sdp': description.sdp, 'type': description.type};
  }

  RTCSessionDescription _descriptionFrom(Map<String, dynamic> json) {
    return RTCSessionDescription(
      json['sdp'] as String?,
      json['type'] as String?,
    );
  }

  @override
  Future<Map<String, dynamic>> createOffer() async {
    RTCPeerConnection connection = _connection!;
    RTCSessionDescription offer = await connection.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': true,
    });
    await connection.setLocalDescription(offer);
    return _descriptionJson(offer);
  }

  @override
  Future<Map<String, dynamic>> answerOffer(Map<String, dynamic> offer) async {
    RTCPeerConnection connection = _connection!;
    await connection.setRemoteDescription(_descriptionFrom(offer));
    RTCSessionDescription answer = await connection.createAnswer({});
    await connection.setLocalDescription(answer);
    return _descriptionJson(answer);
  }

  @override
  Future<void> acceptAnswer(Map<String, dynamic> answer) async {
    await _connection?.setRemoteDescription(_descriptionFrom(answer));
  }

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    await _connection?.addCandidate(
      RTCIceCandidate(
        candidate['candidate'] as String?,
        candidate['sdpMid'] as String?,
        candidate['sdpMLineIndex'] as int?,
      ),
    );
  }

  @override
  void setMicrophoneOn(bool isOn) {
    for (MediaStreamTrack track in _localStream?.getAudioTracks() ?? []) {
      track.enabled = isOn;
    }
  }

  @override
  void setCameraOn(bool isOn) {
    for (MediaStreamTrack track in _localStream?.getVideoTracks() ?? []) {
      track.enabled = isOn;
    }
  }

  @override
  Future<void> switchCamera() async {
    List<MediaStreamTrack> tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isNotEmpty) {
      await Helper.switchCamera(tracks.first);
    }
  }

  @override
  Future<Uint8List?> captureLocalFrame() async {
    List<MediaStreamTrack> tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty || tracks.first.enabled == false) {
      return null;
    }
    ByteBuffer frame = await tracks.first.captureFrame();
    return frame.asUint8List();
  }

  @override
  Widget buildRemoteView() {
    if (!_renderersReady || !_hasRemoteVideo) {
      return const ColoredBox(color: AppColors.headerDark);
    }
    return RTCVideoView(
      _remoteRenderer,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  @override
  Widget buildLocalView() {
    if (!_renderersReady || !hasCamera) {
      return const ColoredBox(color: AppColors.primaryDark);
    }
    return RTCVideoView(
      _localRenderer,
      mirror: true,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  @override
  Future<void> close() async {
    RTCPeerConnection? connection = _connection;
    MediaStream? stream = _localStream;
    _connection = null;
    _localStream = null;
    try {
      for (MediaStreamTrack track in stream?.getTracks() ?? []) {
        await track.stop();
      }
      await stream?.dispose();
      await connection?.close();
    } catch (error) {
      // Already closed.
    }
    if (_renderersReady) {
      _localRenderer.srcObject = null;
      _remoteRenderer.srcObject = null;
      await _localRenderer.dispose();
      await _remoteRenderer.dispose();
      _renderersReady = false;
    }
  }
}
