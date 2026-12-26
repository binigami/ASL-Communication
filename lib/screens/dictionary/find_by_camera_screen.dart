// The page behind the "Find by camera" button of the Dictionary. The user
// signs a letter at the camera, and once the model has seen it steadily for
// a moment, that letter's dictionary page opens. The camera switches itself
// off while the detail page covers this one and back on when the user
// returns.

import 'package:flutter/material.dart';

import 'package:final_project/data/sign_data.dart';
import 'package:final_project/data/tap_feedback.dart';
import 'package:final_project/models/sign.dart';
import 'package:final_project/screens/dictionary/sign_detail_screen.dart';
import 'package:final_project/services/prediction_smoother.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/widgets/app_card.dart';
import 'package:final_project/widgets/asl_header.dart';
import 'package:final_project/widgets/outlined_action_button.dart';
import 'package:final_project/widgets/primary_button.dart';
import 'package:final_project/widgets/sign_camera_view.dart';

/// The "Find by Camera" page.
class FindByCameraScreen extends StatefulWidget {
  const FindByCameraScreen({super.key});

  @override
  State<FindByCameraScreen> createState() => _FindByCameraScreenState();
}

/// Holds which camera is used and which letter was found last.
class _FindByCameraScreenState extends State<FindByCameraScreen> {
  /// True for the selfie camera, false for the back camera.
  bool _useFrontCamera = true;

  /// The letter whose page was opened last, or '' before the first one.
  /// Holding the same hand shape after coming back does not open it again;
  /// the "Open again" button does that.
  String _lastFoundLetter = '';

  /// Opens the dictionary page of a committed letter.
  void _onCameraCommitted(String label) {
    if (label == spaceLabel || label == deleteLabel) {
      return;
    }
    if (label == _lastFoundLetter) {
      return;
    }
    Sign? sign = findSignById(label.toLowerCase());
    if (sign == null) {
      return;
    }
    confirmFeedback();
    setState(() {
      _lastFoundLetter = label;
    });
    _openSign(sign);
  }

  /// Pushes the detail page of [sign].
  void _openSign(Sign sign) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          return SignDetailScreen(sign: sign);
        },
      ),
    );
  }

  /// Opens the last found letter again.
  void _openLastFound() {
    Sign? sign = findSignById(_lastFoundLetter.toLowerCase());
    if (sign != null) {
      _openSign(sign);
    }
  }

  /// Swaps the front and back camera.
  void _flipCamera() {
    tapFeedback();
    setState(() {
      _useFrontCamera = !_useFrontCamera;
    });
  }

  /// Builds the card with the last found letter.
  Widget _buildLastFoundCard() {
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Last found: $_lastFoundLetter',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: _openLastFound,
            child: Text('Open $_lastFoundLetter again'),
          ),
        ],
      ),
    );
  }

  /// Builds the scrolling body under the page header.
  Widget _buildBody(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SignCameraView(
            active: true,
            useFrontCamera: _useFrontCamera,
            onCommitted: _onCameraCommitted,
          ),
          const SizedBox(height: 12),
          const Text(
            'Sign a letter from A to Z inside the square and hold it still. '
            'Its dictionary page opens by itself.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 12),
          if (_lastFoundLetter.isNotEmpty) _buildLastFoundCard(),
          if (_lastFoundLetter.isNotEmpty) const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedActionButton(
              label: 'Flip camera',
              icon: Icons.flip_camera_android_outlined,
              onPressed: _flipCamera,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Back to dictionary',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AslHeader(
            title: 'Find by Camera',
            pageKey: 'dictionary',
            showBackButton: true,
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }
}
