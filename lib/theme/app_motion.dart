// Holds every animation length and curve used by ASL Coms in one place,
// the same way app_colors.dart holds the colors. Screens and widgets never
// write a raw Duration, they read a name from here, so the whole app can be
// sped up, slowed down or calmed for an accessibility review by editing this
// one file.
//
// Everything here is built into Flutter. The app uses AnimatedContainer,
// AnimatedSwitcher, AnimatedOpacity, TweenAnimationBuilder and Hero, so no
// animation package is needed.

import 'package:flutter/material.dart';

/// The animation lengths and curves of ASL Coms.
class AppMotion {
  // This class only holds constants, so it is never created.
  AppMotion._();

  /// A chip or a card changing color under the user's finger. Short, because
  /// the user is waiting for it.
  static const Duration fast = Duration(milliseconds: 150);

  /// The usual length: a card growing, a badge changing, text swapping.
  static const Duration normal = Duration(milliseconds: 220);

  /// A whole panel appearing or disappearing.
  static const Duration slow = Duration(milliseconds: 320);

  /// A number counting up on the Progress tab, which should be readable
  /// rather than quick.
  static const Duration counter = Duration(milliseconds: 650);

  /// The curve for something arriving on screen.
  static const Curve enter = Curves.easeOut;

  /// The curve for a value moving between two states.
  static const Curve move = Curves.easeInOut;

  /// Builds the Hero tag that links a sign card in the Dictionary grid to
  /// the big image on its detail page. The tag has to be the same on both
  /// screens and unique on each, so the sign id is part of it.
  static String signHeroTag(String signId) {
    return 'sign-image-$signId';
  }
}
