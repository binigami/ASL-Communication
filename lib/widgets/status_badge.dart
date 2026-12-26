// The small colored pill that shows the state of a camera or a microphone,
// for example "Camera off", "Paused" or "Ready". The Learn practice tab and
// the Translate page both use it, so the shape and the dot live here.

import 'package:flutter/material.dart';

import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_motion.dart';

/// A small pill with a colored dot and a short status text.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.text, required this.color});

  /// The status text, for example 'Ready'.
  final String text;

  /// The color of the dot and the text.
  final Color color;

  @override
  Widget build(BuildContext context) {
    // The badge changes when the camera or the microphone changes state, so
    // the pill and the dot ease into the new color instead of jumping.
    return AnimatedContainer(
      duration: AppMotion.normal,
      curve: AppMotion.move,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          // The badge shares a row with a title, so its text stays on one
          // line and may only grow to 1.2 times the normal size.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
