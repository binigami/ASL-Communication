// The level meter of the Alerts page. It draws one bar per value in the
// levels list with a small CustomPainter. The Alerts page passes low flat
// values for now, because nothing is listening to the microphone yet.
//
// The bars slide to a new height instead of snapping to it, so the meter
// already behaves like a real level meter. That matters from the moment the
// microphone is added: a stream of raw values would otherwise make the bars
// jitter, and a jittering meter is hard to read.

import 'package:flutter/material.dart';

import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_motion.dart';

/// A row of bars that shows how loud the room is.
class SoundMeter extends StatelessWidget {
  const SoundMeter({super.key, required this.levels, this.height = 56});

  /// One value per bar, each from 0 for silent to 1 for very loud.
  final List<double> levels;

  /// How tall the meter is.
  final double height;

  /// Describes the meter in words. The bars are drawn on a canvas, so a
  /// screen reader has nothing to read unless we say it out loud. A user who
  /// cannot see the meter still needs to know whether the room is loud.
  String _spokenLevel() {
    if (levels.isEmpty) {
      return 'Sound level meter, no reading';
    }
    double loudest = 0;
    for (double level in levels) {
      if (level > loudest) {
        loudest = level;
      }
    }
    if (loudest < 0.1) {
      return 'Sound level meter, quiet';
    }
    if (loudest < 0.5) {
      return 'Sound level meter, soft';
    }
    if (loudest < 0.8) {
      return 'Sound level meter, loud';
    }
    return 'Sound level meter, very loud';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _spokenLevel(),
      readOnly: true,
      child: SizedBox(
        width: double.infinity,
        height: height,
        // TweenAnimationBuilder remembers the heights the bars already have
        // and eases from those to the new ones every time levels changes.
        child: TweenAnimationBuilder<List<double>>(
          tween: _LevelsTween(end: levels),
          duration: AppMotion.fast,
          curve: AppMotion.move,
          builder: (BuildContext context, List<double> shown, Widget? child) {
            return CustomPaint(painter: _SoundMeterPainter(levels: shown));
          },
        ),
      ),
    );
  }
}

/// Moves a whole row of bar heights from one list to the next.
class _LevelsTween extends Tween<List<double>> {
  _LevelsTween({required List<double> end}) : super(begin: end, end: end);

  @override
  List<double> lerp(double t) {
    List<double> from = begin ?? const [];
    List<double> to = end ?? const [];
    List<double> mixed = [];
    for (int index = 0; index < to.length; index++) {
      double target = to[index];
      // A bar that did not exist before starts from the new value, so a
      // longer list does not grow out of nothing.
      double start = target;
      if (index < from.length) {
        start = from[index];
      }
      mixed.add(start + (target - start) * t);
    }
    return mixed;
  }
}

/// Draws the bars of a SoundMeter.
class _SoundMeterPainter extends CustomPainter {
  _SoundMeterPainter({required this.levels});

  /// One value per bar, each from 0 to 1.
  final List<double> levels;

  /// The smallest part of the height a bar always fills, so an empty meter
  /// still looks like a meter and not like an empty box.
  final double minimumBarPart = 0.06;

  @override
  void paint(Canvas canvas, Size size) {
    if (levels.isEmpty) {
      return;
    }
    Paint barPaint = Paint();
    barPaint.color = AppColors.primary;
    barPaint.style = PaintingStyle.fill;

    double slotWidth = size.width / levels.length;
    double barWidth = slotWidth * 0.55;
    for (int index = 0; index < levels.length; index++) {
      double level = levels[index];
      if (level < minimumBarPart) {
        level = minimumBarPart;
      }
      if (level > 1) {
        level = 1;
      }
      double barHeight = size.height * level;
      double left = index * slotWidth + (slotWidth - barWidth) / 2;
      double top = size.height - barHeight;
      RRect bar = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        const Radius.circular(2),
      );
      canvas.drawRRect(bar, barPaint);
    }
  }

  @override
  bool shouldRepaint(_SoundMeterPainter oldDelegate) {
    return oldDelegate.levels != levels;
  }
}
