// The picture of a sign, wherever one is shown: the dictionary, lessons,
// quizzes, camera practice, the fingerspelling slideshow and sign cards in
// the chat. The 26 letters show a real photo of the handshape
// (assets/signs/, MIT licensed, see LICENSE_signs.txt). The 20 words move,
// so a single photo would not show them; they keep a styled box with the
// word and point to the written steps instead.

import 'package:flutter/material.dart';

import 'package:final_project/theme/app_colors.dart';

/// Returns the photo of a letter sign, or null for anything that is not a
/// single letter A to Z.
String? letterPhotoAsset(String label) {
  String letter = label.trim().toLowerCase();
  if (letter.length != 1 ||
      letter.codeUnitAt(0) < 97 ||
      letter.codeUnitAt(0) > 122) {
    return null;
  }
  return 'assets/signs/$letter.jpg';
}

/// The picture of one sign.
class SignImage extends StatelessWidget {
  const SignImage({
    super.key,
    required this.label,
    this.isCompact = false,
    this.showLabel = true,
    this.heroTag = '',
  });

  /// The label of the sign, for example 'A' or 'Hello'.
  final String label;

  /// True inside the small grid cards, where there is less room.
  final bool isCompact;

  /// False in a quiz question, where showing the label would give the
  /// answer away. A question mark is shown instead.
  final bool showLabel;

  /// Links the small box in the Dictionary grid to the big box on the detail
  /// page, so the image flies between the two screens. It is '' everywhere
  /// a sign is shown without that pairing, which switches the Hero off. Two
  /// boxes on the same screen must never share a tag.
  final String heroTag;

  /// Picks the icon size for the small and the large version.
  double _iconSize() {
    if (isCompact) {
      return 20;
    }
    return 56;
  }

  /// Picks the label size for the small and the large version.
  double _labelSize() {
    if (isCompact) {
      return 16;
    }
    return 34;
  }

  /// Returns the text drawn in the box: the label of the sign, or a
  /// question mark when the label has to stay hidden.
  String _boxText() {
    if (showLabel) {
      return label;
    }
    return '?';
  }

  /// Picks the padding, which is tighter inside the small grid cards.
  EdgeInsets _boxPadding() {
    if (isCompact) {
      return const EdgeInsets.all(6);
    }
    return const EdgeInsets.all(16);
  }

  /// Describes the picture in one sentence, so a screen reader does not
  /// read the pieces inside it one by one.
  String _spokenLabel() {
    bool isLetter = letterPhotoAsset(label) != null;
    if (!showLabel) {
      return isLetter
          ? 'Photo of the sign to guess'
          : 'Hidden sign, shown as a question mark';
    }
    if (isLetter) {
      return 'Photo of the ASL sign for the letter $label';
    }
    return 'Sign for $label. Follow the steps to make it';
  }

  @override
  Widget build(BuildContext context) {
    String? photo = letterPhotoAsset(label);
    Widget box = Semantics(
      label: _spokenLabel(),
      image: true,
      // The pieces inside are decorative once the label above says what the
      // picture is, so they are kept out of the screen reader.
      excludeSemantics: true,
      child: photo == null ? _buildBox() : _buildPhoto(photo),
    );
    if (heroTag.isEmpty) {
      return box;
    }
    return Hero(
      tag: heroTag,
      // The small card and the big detail box are different sizes, so the
      // flying copy is given the size it is travelling to. Without this the
      // text inside would be laid out at the old width and overflow.
      flightShuttleBuilder:
          (
            BuildContext flightContext,
            Animation<double> animation,
            HeroFlightDirection direction,
            BuildContext fromContext,
            BuildContext toContext,
          ) {
            return toContext.widget;
          },
      child: box,
    );
  }

  /// Builds the letter photo, square, with the letter in a corner badge
  /// (left out in a quiz, where it would give the answer away).
  Widget _buildPhoto(String asset) {
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              // A missing file falls back to the styled box.
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? _) {
                    return _buildBox();
                  },
            ),
            if (showLabel && !isCompact)
              Positioned(
                left: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Builds the styled box of a word sign.
  Widget _buildBox() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: _boxPadding(),
      // The outer FittedBox shrinks the icon and the label together when
      // the phone is set to a very large text size. Without it the label
      // would grow taller than the picture area and be cut off.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.back_hand_outlined,
              size: _iconSize(),
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 4),
            // FittedBox shrinks a long label such as "Good morning" until it
            // fits the box, instead of cutting it off with three dots.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _boxText(),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: _labelSize(),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // The caption is hidden in the small grid cards, where a third
            // line of text would not fit.
            if (!isCompact)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Follow the steps',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
