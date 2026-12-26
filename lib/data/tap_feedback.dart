// The two buzzes ASL Coms uses to confirm a tap, kept in one place so the
// whole app feels the same and the strength can be changed once.
//
// This matters more here than in an ordinary app: a deaf user cannot hear
// the click a hearing user gets from their phone, so touch is the channel
// that tells them the tap landed. The flashing alert screen has its own,
// much stronger buzz in alert_overlay_screen.dart.

import 'dart:async';

import 'package:flutter/services.dart';

/// A short tick for choosing something: a tab, a letter, a favorite.
void tapFeedback() {
  // A buzz is fire and forget, and a phone with no vibration motor simply
  // ignores it, so nothing waits on the result.
  unawaited(HapticFeedback.selectionClick());
}

/// A firmer tap for confirming something the user would be upset to lose:
/// a saved profile, a kept phrase, a sent message.
void confirmFeedback() {
  unawaited(HapticFeedback.lightImpact());
}
