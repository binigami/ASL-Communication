// The full screen alert. The background flashes between the color of the
// sound and white, the phone buzzes and, when the user switched it on, the
// torch blinks, all on the same beat, so a deaf user notices it without any
// sound. A real sound heard by SoundDetectionService opens this page (HomeShell
// pushes it over any tab), and Test alert opens exactly the same page.

// Timer comes from dart:async and drives the flashing and the buzzing.
import 'dart:async';

import 'package:flutter/material.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/sound_categories.dart';
import 'package:final_project/models/sound_event.dart';
import 'package:final_project/services/alert_feedback_service.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_theme.dart';

/// The flashing alert page for one sound.
class AlertOverlayScreen extends StatefulWidget {
  const AlertOverlayScreen({
    super.key,
    required this.category,
    this.isTest = true,
  });

  /// Which sound is being alerted about.
  final SoundCategory category;

  /// True when the alert came from the Test alert button.
  final bool isTest;

  /// How many alert pages are open right now. HomeShell reads it, so a
  /// second sound heard while an alert is already up does not stack a
  /// second alert on top of the first.
  static int openCount = 0;

  /// True while an alert page is on screen.
  static bool get isShowing => openCount > 0;

  @override
  State<AlertOverlayScreen> createState() => _AlertOverlayScreenState();
}

/// Holds the flashing state of the alert while it is on screen.
class _AlertOverlayScreenState extends State<AlertOverlayScreen> {
  /// The timer that flashes the background and buzzes the phone.
  Timer? _flashTimer;

  /// True while the background shows the color of the sound.
  bool _showColor = true;

  /// The time written on the page and in the log.
  final DateTime _alertTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    AlertOverlayScreen.openCount++;
    AlertStore.instance.addEvent(
      SoundEvent(
        categoryId: widget.category.id,
        isTest: widget.isTest,
        time: _alertTime,
      ),
    );
    _startFlashing();
    // The first beat comes straight away, not one interval later.
    _signalBeat();
  }

  @override
  void dispose() {
    AlertOverlayScreen.openCount--;
    _stopFlashing();
    AlertFeedbackService.instance.stopAll();
    super.dispose();
  }

  /// Stops the flash timer if one is running.
  void _stopFlashing() {
    if (_flashTimer != null) {
      // The timer exists here, so it is safe to use it.
      _flashTimer!.cancel();
      _flashTimer = null;
    }
  }

  /// Starts the flashing and the buzzing on the same beat.
  void _startFlashing() {
    Duration interval = flashInterval(AlertStore.instance.flashSpeed);
    _flashTimer = Timer.periodic(interval, (Timer timer) {
      setState(() {
        _showColor = !_showColor;
      });
      _signalBeat();
    });
  }

  /// Buzzes on every coloured beat, as strongly as the user asked for, and
  /// keeps the torch in step with the colour.
  void _signalBeat() {
    AlertStore store = AlertStore.instance;
    Duration beat = flashInterval(store.flashSpeed);
    if (_showColor) {
      AlertFeedbackService.instance.pulse(store.vibrationStrength, beat);
    }
    if (store.flashlightOn) {
      AlertFeedbackService.instance.setTorch(_showColor);
    }
  }

  /// Closes the alert and goes back to the page underneath.
  void _dismiss() {
    Navigator.pop(context);
  }

  /// Returns the background color of this moment. With the screen flash
  /// switched off the page keeps one solid color instead of flashing.
  Color _backgroundColor() {
    if (!AlertStore.instance.screenFlashOn) {
      return widget.category.color;
    }
    if (_showColor) {
      return widget.category.color;
    }
    return Colors.white;
  }

  /// Returns the text color that can be read on the current background.
  Color _foregroundColor() {
    if (_backgroundColor() == Colors.white) {
      return AppColors.textPrimary;
    }
    return Colors.white;
  }

  /// Returns the time of the alert as hh:mm.
  String _clockTime() {
    SoundEvent event = SoundEvent(
      categoryId: widget.category.id,
      isTest: widget.isTest,
      time: _alertTime,
    );
    return event.clockTime();
  }

  /// Builds the Dismiss button at the bottom of the page.
  Widget _buildDismissButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _dismiss,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          minimumSize: const Size(0, 64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: const BorderSide(color: AppColors.border),
          textStyle: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: const Text('Dismiss'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color foreground = _foregroundColor();
    return Scaffold(
      backgroundColor: _backgroundColor(),
      // The page has no header, because an alert must fill the screen.
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.category.icon, size: 120, color: foreground),
                    const SizedBox(height: 20),
                    Text(
                      widget.category.label.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _clockTime(),
                      style: TextStyle(color: foreground, fontSize: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.isTest ? 'Test alert' : 'Heard by the microphone',
                      style: TextStyle(color: foreground, fontSize: 16),
                    ),
                  ],
                ),
              ),
              _buildDismissButton(),
            ],
          ),
        ),
      ),
    );
  }
}
