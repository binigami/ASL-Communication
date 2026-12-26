// A stand-in for WebRTC in the tests. It "connects" as soon as an offer
// and an answer have been exchanged, finds one ICE candidate, and shows
// labelled boxes instead of video, so the whole call flow (ringing,
// answering, captions, hanging up) can be tested without a camera.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:final_project/services/call_media.dart';

/// The fake media of the call that is running, for checks in tests.
FakeCallMedia? lastFakeMedia;

/// Pretend WebRTC.
class FakeCallMedia implements CallMedia {
  FakeCallMedia() {
    lastFakeMedia = this;
  }

  @override
  void Function(Map<String, dynamic> candidate)? onIceCandidate;

  @override
  void Function(bool isConnected)? onConnectionChanged;

  @override
  void Function()? onRemoteMedia;

  bool isOpen = false;
  bool isClosed = false;
  bool sendsVideo = false;
  bool isMicrophoneOn = true;
  bool isCameraOn = true;
  int cameraSwitches = 0;
  final List<Map<String, dynamic>> addedCandidates = [];

  /// The picture captureLocalFrame returns; null means "no picture".
  Uint8List? nextFrame;

  @override
  bool get hasCamera => isOpen && !isClosed;

  @override
  Future<void> open({required bool sendVideo, required bool useCamera}) async {
    isOpen = true;
    sendsVideo = sendVideo;
    // A real connection finds its network candidates right away.
    scheduleMicrotask(() {
      onIceCandidate?.call({
        'candidate': 'candidate:fake 1 udp 1 10.0.0.1 9 typ host',
        'sdpMid': '0',
        'sdpMLineIndex': 0,
      });
    });
  }

  @override
  Future<Map<String, dynamic>> createOffer() async {
    return {'sdp': 'fake-offer', 'type': 'offer'};
  }

  @override
  Future<Map<String, dynamic>> answerOffer(Map<String, dynamic> offer) async {
    _connectSoon();
    return {'sdp': 'fake-answer', 'type': 'answer'};
  }

  @override
  Future<void> acceptAnswer(Map<String, dynamic> answer) async {
    _connectSoon();
  }

  void _connectSoon() {
    scheduleMicrotask(() {
      if (!isClosed) {
        onConnectionChanged?.call(true);
      }
    });
  }

  /// Pretends the network failed in the middle of the call.
  void failConnection() => onConnectionChanged?.call(false);

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    addedCandidates.add(candidate);
  }

  @override
  void setMicrophoneOn(bool isOn) => isMicrophoneOn = isOn;

  @override
  void setCameraOn(bool isOn) => isCameraOn = isOn;

  @override
  Future<void> switchCamera() async {
    cameraSwitches++;
  }

  @override
  Future<Uint8List?> captureLocalFrame() async => nextFrame;

  @override
  Widget buildRemoteView() => const Center(child: Text('Remote video'));

  @override
  Widget buildLocalView() => const Center(child: Text('My video'));

  @override
  Future<void> close() async {
    isClosed = true;
  }
}
