// One card in the dictionary grid: a placeholder sign image with the label
// under it. The card fades to dark teal when it is the sign the user opened
// last, which is how the mockup highlights the selected sign.

import 'package:flutter/material.dart';

import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_theme.dart';
import 'package:final_project/theme/app_motion.dart';
import 'package:final_project/widgets/sign_image.dart';

/// A tappable grid card showing one sign.
class SignCard extends StatelessWidget {
  const SignCard({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.heroTag = '',
  });

  /// The label of the sign, for example 'A' or 'Hello'.
  final String label;

  /// True when this is the last sign the user opened.
  final bool isSelected;

  /// What happens when the card is tapped.
  final VoidCallback onTap;

  /// Links this card's image to the big image on the detail page, so it
  /// flies across when the card is tapped.
  final String heroTag;

  /// Picks the background and border of the card.
  BoxDecoration _buildDecoration() {
    if (isSelected) {
      return BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryDark),
      );
    }
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    );
  }

  /// Picks the color of the label under the image.
  Color _labelColor() {
    if (isSelected) {
      return Colors.white;
    }
    return AppColors.textPrimary;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        // The card eases between white and dark teal instead of jumping, so
        // the selection is easy to follow with the eye.
        duration: AppMotion.fast,
        curve: AppMotion.move,
        decoration: _buildDecoration(),
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SignImage(
                  label: label,
                  isCompact: true,
                  heroTag: heroTag,
                ),
              ),
            ),
            const SizedBox(height: 6),
            AnimatedDefaultTextStyle(
              duration: AppMotion.fast,
              curve: AppMotion.move,
              style: TextStyle(
                fontFamily: appFontFamily,
                color: _labelColor(),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
