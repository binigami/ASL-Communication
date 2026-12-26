// The two physical signals of an alert: the vibration motor and the torch.
// The flashing alert screen calls pulse() and setTorch() on every beat.
//
// Vibration uses the vibration package, so the Vibration strength slider
// sets the real motor amplitude (1 to 255) on phones that support it. On a
// phone without amplitude control, a stronger setting buzzes for longer
// instead. If the plugin is missing, Flutter's own HapticFeedback is used,
// so an alert always buzzes somehow.
//
// The torch uses torch_light. It can fail, for example while another app
// holds the camera; then the alert simply carries on without it.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:torch_light/torch_light.dart';
import 'package:vibration/vibration.dart';

/// Turns a strength from 0 to 1 into a motor amplitude from 1 to 255.
int vibrationAmplitude(double strength) {
  double clamped = strength.clamp(0.0, 1.0);
  return (1 + clamped * 254).round();
}

/// Turns a strength from 0 to 1 into a buzz length, for phones that cannot
/// change the amplitude: 80 ms when light, up to 400 ms when strong, and
/// never longer than [beat] so buzzes do not run into each other.
int vibrationMilliseconds(double strength, Duration beat) {
  double clamped = strength.clamp(0.0, 1.0);
  int length = (80 + clamped * 320).round();
  int longest = (beat.inMilliseconds * 0.8).round();
  if (length > longest) {
    return longest;
  }
  return length;
}

/// The one shared vibration motor and torch of the app.
class AlertFeedbackService {
  // The one shared copy for the whole app.
  static final AlertFeedbackService instance = AlertFeedbackService._internal();
  AlertFeedbackService._internal();

  /// Asked once: whether the phone has a vibration motor at all, and
  /// whether it can change the strength.
  bool? _hasVibrator;
  bool? _hasAmplitudeControl;

  /// True while the torch is on.
  bool _isTorchOn = false;

  /// Buzzes once with [strength] (0 to 1) for one beat of the alert.
  Future<void> pulse(double strength, Duration beat) async {
    try {
      _hasVibrator ??= await Vibration.hasVibrator();
      if (_hasVibrator != true) {
        await _hapticFallback(strength);
        return;
      }
      _hasAmplitudeControl ??= await Vibration.hasAmplitudeControl();
      if (_hasAmplitudeControl == true) {
        await Vibration.vibrate(
          duration: vibrationMilliseconds(1, beat),
          amplitude: vibrationAmplitude(strength),
        );
      } else {
        await Vibration.vibrate(
          duration: vibrationMilliseconds(strength, beat),
        );
      }
    } catch (error) {
      await _hapticFallback(strength);
    }
  }

  /// Flutter's built-in buzz, used when the vibration plugin cannot help.
  Future<void> _hapticFallback(double strength) async {
    try {
      if (strength < 0.34) {
        await HapticFeedback.lightImpact();
      } else if (strength < 0.67) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.heavyImpact();
      }
    } catch (error) {
      // No buzz is possible at all; the flashing screen still works.
    }
  }

  /// Switches the torch on or off. Returns false when the phone has no
  /// torch or it is busy.
  Future<bool> setTorch(bool isOn) async {
    if (isOn == _isTorchOn) {
      return true;
    }
    try {
      if (isOn) {
        await TorchLight.enableTorch();
      } else {
        await TorchLight.disableTorch();
      }
      _isTorchOn = isOn;
      return true;
    } catch (error) {
      _isTorchOn = false;
      return false;
    }
  }

  /// Stops the motor and turns the torch off, when an alert closes.
  Future<void> stopAll() async {
    try {
      await Vibration.cancel();
    } catch (error) {
      // Nothing was vibrating.
    }
    if (_isTorchOn) {
      await setTorch(false);
    }
  }

  /// Forgets what it learned about the phone. Only the tests need this.
  void resetForTests() {
    _hasVibrator = null;
    _hasAmplitudeControl = null;
    _isTorchOn = false;
  }
}
