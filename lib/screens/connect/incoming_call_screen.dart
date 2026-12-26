// The full screen that opens, over any tab, when somebody calls. A deaf
// user cannot hear a ring tone, so the call "rings" with what they can
// notice instead: a pulsing ring around the caller's initial and the phone
// buzzing once a second at the strength set on the Alerts page.
//
// Accept opens the call screen; Decline tells the caller. If the caller
// gives up, or nobody answers in 30 seconds, the screen closes by itself.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/screens/connect/call_screen.dart';
import 'package:final_project/services/alert_feedback_service.dart';
import 'package:final_project/services/call_service.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_theme.dart';

/// The ringing page of an incoming call.
class IncomingCallScreen extends StatefulWidget {
  const IncomingCallScreen({super.key, required this.call});

  /// The call that is ringing.
  final ActiveCall call;

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen>
    with SingleTickerProviderStateMixin {
  /// Drives the pulsing ring.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  /// Buzzes once a second while ringing.
  Timer? _buzzTimer;

  /// True once Accept or Decline was tapped, so a second tap does nothing.
  bool _hasAnswered = false;

  @override
  void initState() {
    super.initState();
    CallService.instance.phase.addListener(_onPhaseChanged);
    _buzz();
    _buzzTimer = Timer.periodic(const Duration(seconds: 1), (Timer _) {
      _buzz();
    });
  }

  @override
  void dispose() {
    CallService.instance.phase.removeListener(_onPhaseChanged);
    _buzzTimer?.cancel();
    _pulse.dispose();
    AlertFeedbackService.instance.stopAll();
    super.dispose();
  }

  void _buzz() {
    AlertFeedbackService.instance.pulse(
      AlertStore.instance.vibrationStrength,
      const Duration(milliseconds: 700),
    );
  }

  /// Closes the page when the caller hangs up or nobody answers.
  void _onPhaseChanged() {
    if (!mounted || _hasAnswered) {
      return;
    }
    if (CallService.instance.phase.value == CallPhase.ended) {
      String message = CallService.instance.endMessage;
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(message)));
      Navigator.of(context).pop();
    }
  }

  void _accept() {
    if (_hasAnswered) {
      return;
    }
    _hasAnswered = true;
    _buzzTimer?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          return CallScreen(
            contact: widget.call.contact,
            isVideo: widget.call.isVideo,
            isAnswering: true,
          );
        },
      ),
    );
  }

  Future<void> _decline() async {
    if (_hasAnswered) {
      return;
    }
    _hasAnswered = true;
    _buzzTimer?.cancel();
    await CallService.instance.declineIncoming();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildPulsingAvatar() {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        double grow = _pulse.value;
        return Container(
          width: 150 + 40 * grow,
          height: 150 + 40 * grow,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.25 * (1 - grow)),
          ),
          child: child,
        );
      },
      child: CircleAvatar(
        radius: 64,
        backgroundColor: AppColors.primaryLight,
        child: Text(
          widget.call.contact.initials(),
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontSize: 48,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: appFontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        icon: Icon(icon),
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String kind = widget.call.isVideo ? 'video call' : 'voice call';
    return Scaffold(
      backgroundColor: AppColors.headerDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // FittedBox shrinks the avatar and the name together on a
              // small phone set to a very large text size, instead of
              // pushing the Accept button off the screen.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildPulsingAvatar(),
                      const SizedBox(height: 24),
                      Text(
                        widget.call.contact.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Incoming $kind',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  _buildButton(
                    label: 'Decline',
                    icon: Icons.call_end,
                    color: AppColors.danger,
                    onPressed: _decline,
                  ),
                  const SizedBox(width: 16),
                  _buildButton(
                    label: 'Accept',
                    icon: widget.call.isVideo ? Icons.videocam : Icons.call,
                    color: AppColors.success,
                    onPressed: _accept,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
