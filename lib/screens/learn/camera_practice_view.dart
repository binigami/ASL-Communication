// The Camera Practice tab of the Learn page. It shows one target letter
// and its picture, and the live camera checks the user's hand against it:
// when the model has seen the same letter steadily for a moment, the page
// says whether it was the right one. Only letters count here; the space and
// delete signs are ignored.

import 'package:flutter/material.dart';

import 'package:final_project/data/sign_data.dart';
import 'package:final_project/data/tap_feedback.dart';
import 'package:final_project/models/sign.dart';
import 'package:final_project/services/prediction_smoother.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_motion.dart';
import 'package:final_project/widgets/app_card.dart';
import 'package:final_project/widgets/outlined_action_button.dart';
import 'package:final_project/widgets/section_label.dart';
import 'package:final_project/widgets/sign_camera_view.dart';
import 'package:final_project/widgets/sign_placeholder_image.dart';
import 'package:final_project/widgets/status_badge.dart';

/// The practice view, used both as a Learn tab and as a pushed screen.
class CameraPracticeView extends StatefulWidget {
  const CameraPracticeView({super.key, required this.initialLetter});

  /// The letter to start on, for example 'K'.
  final String initialLetter;

  @override
  State<CameraPracticeView> createState() => _CameraPracticeViewState();
}

/// Holds the target letter, the camera switch and the last check.
class _CameraPracticeViewState extends State<CameraPracticeView> {
  /// The 26 letter signs, in A to Z order.
  final List<Sign> _letters = alphabetSigns();

  /// Which letter is the target, counting from 0.
  int _letterIndex = 0;

  /// True while the user has the camera switched on.
  bool _isCameraOn = false;

  /// What the camera box is doing, for the status pill.
  SignCameraStatus _cameraStatus = SignCameraStatus.off;

  /// The letter the camera last committed, or '' before the first one.
  String _seenLetter = '';

  /// How many letters were signed right since this page opened.
  int _correctCount = 0;

  @override
  void initState() {
    super.initState();
    _letterIndex = _indexOfLetter(widget.initialLetter);
  }

  /// Returns the position of a letter in the list, or 0 when it is unknown.
  int _indexOfLetter(String letter) {
    String wantedId = letter.toLowerCase();
    for (int index = 0; index < _letters.length; index++) {
      if (_letters[index].id == wantedId) {
        return index;
      }
    }
    return 0;
  }

  /// Goes back one letter.
  void _showPreviousLetter() {
    setState(() {
      _letterIndex = _letterIndex - 1;
      _seenLetter = '';
    });
  }

  /// Goes forward one letter.
  void _showNextLetter() {
    setState(() {
      _letterIndex = _letterIndex + 1;
      _seenLetter = '';
    });
  }

  /// Skips this letter. After Z it starts again at A, so practising never
  /// runs into a dead end.
  void _skipLetter() {
    int nextIndex = _letterIndex + 1;
    if (nextIndex >= _letters.length) {
      nextIndex = 0;
    }
    setState(() {
      _letterIndex = nextIndex;
      _seenLetter = '';
    });
  }

  /// Switches the camera on and off.
  void _toggleCamera() {
    setState(() {
      _isCameraOn = !_isCameraOn;
      _seenLetter = '';
    });
  }

  /// Keeps the camera status for the pill.
  void _onCameraStatusChanged(SignCameraStatus status) {
    setState(() {
      _cameraStatus = status;
    });
  }

  /// Checks a committed letter against the target.
  void _onCameraCommitted(String label) {
    if (label == spaceLabel || label == deleteLabel) {
      return;
    }
    bool isCorrect = label == _letters[_letterIndex].label;
    if (isCorrect) {
      // A firm buzz: the user is looking at their hand, not the screen.
      confirmFeedback();
    } else {
      tapFeedback();
    }
    setState(() {
      _seenLetter = label;
      if (isCorrect) {
        _correctCount = _correctCount + 1;
      }
    });
  }

  /// Returns the Previous action, or null on the letter A.
  VoidCallback? _previousLetterAction() {
    if (_letterIndex <= 0) {
      return null;
    }
    return _showPreviousLetter;
  }

  /// Returns the Next action, or null on the letter Z.
  VoidCallback? _nextLetterAction() {
    if (_letterIndex >= _letters.length - 1) {
      return null;
    }
    return _showNextLetter;
  }

  /// Builds the card with the target letter and its picture.
  Widget _buildTargetCard() {
    Sign letterSign = _letters[_letterIndex];
    return AppCard(
      child: Column(
        children: [
          const SectionLabel(text: 'Practise this letter'),
          const SizedBox(height: 6),
          Text(
            letterSign.label,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 64,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 180,
            child: Center(child: SignPlaceholderImage(label: letterSign.label)),
          ),
          const SizedBox(height: 8),
          Text(
            'Letter ${_letterIndex + 1} of ${_letters.length}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  /// Returns the status pill of the camera card.
  Widget _buildStatusBadge() {
    if (!_isCameraOn) {
      return const StatusBadge(text: 'Camera off', color: AppColors.textMuted);
    }
    if (_cameraStatus == SignCameraStatus.running) {
      return const StatusBadge(text: 'Live', color: AppColors.success);
    }
    return const StatusBadge(text: 'Starting', color: AppColors.textMuted);
  }

  /// Builds the line that says whether the last sign was right. It slides
  /// in fresh for every new check, so two checks in a row are both seen.
  Widget _buildFeedback() {
    String target = _letters[_letterIndex].label;
    Widget line;
    if (_seenLetter.isEmpty) {
      String text = 'Turn on the camera and sign the letter.';
      if (_isCameraOn) {
        text = 'Sign $target inside the square and hold it still.';
      }
      line = Text(
        text,
        key: const ValueKey<String>('hint'),
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      );
    } else {
      bool isCorrect = _seenLetter == target;
      line = Container(
        key: ValueKey<String>('check-$_seenLetter-$_correctCount'),
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: (isCorrect ? AppColors.success : AppColors.warning).withValues(
            alpha: 0.12,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              isCorrect ? Icons.check_circle : Icons.refresh,
              color: isCorrect ? AppColors.success : AppColors.textPrimary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isCorrect
                    ? 'Correct! That is $target.'
                    : 'That looks like $_seenLetter. Try $target again.',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return AnimatedSwitcher(
      duration: AppMotion.normal,
      switchInCurve: AppMotion.enter,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SizeTransition(sizeFactor: animation, child: child),
        );
      },
      child: line,
    );
  }

  /// Builds the camera card: the live box, the check and the switch.
  Widget _buildCameraArea() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: SectionLabel(text: 'Your camera')),
              _buildStatusBadge(),
            ],
          ),
          const SizedBox(height: 10),
          SignCameraView(
            active: _isCameraOn,
            offMessage: 'Turn on the camera to check your sign',
            onCommitted: _onCameraCommitted,
            onStatusChanged: _onCameraStatusChanged,
          ),
          const SizedBox(height: 10),
          _buildFeedback(),
          if (_correctCount > 0) const SizedBox(height: 8),
          if (_correctCount > 0)
            Text(
              'Signed right this session: $_correctCount',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedActionButton(
              label: _isCameraOn ? 'Turn camera off' : 'Turn camera on',
              icon: _isCameraOn
                  ? Icons.videocam_off_outlined
                  : Icons.videocam_outlined,
              onPressed: _toggleCamera,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the three letter buttons.
  Widget _buildLetterButtons() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedActionButton(
                label: 'Previous letter',
                onPressed: _previousLetterAction(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedActionButton(
                label: 'Next letter',
                onPressed: _nextLetterAction(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedActionButton(
            label: 'Skip',
            icon: Icons.skip_next_outlined,
            onPressed: _skipLetter,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTargetCard(),
          const SizedBox(height: 12),
          _buildCameraArea(),
          const SizedBox(height: 12),
          _buildLetterButtons(),
        ],
      ),
    );
  }
}
