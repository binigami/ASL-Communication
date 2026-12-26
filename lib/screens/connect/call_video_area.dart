// The picture part of the call screen: the other person's video with the
// small self preview in its corner for a video call, or one large avatar
// for a voice call (with a small self preview while the user's signs are
// being read). The video views come from CallMedia.

import 'package:flutter/material.dart';

import 'package:final_project/models/contact.dart';
import 'package:final_project/theme/app_colors.dart';

/// The video or avatar area of the call screen.
class CallVideoArea extends StatelessWidget {
  const CallVideoArea({
    super.key,
    required this.contact,
    required this.isVideo,
    required this.isCameraOn,
    this.isConnected = false,
    this.showSelfPreview = true,
    this.remoteView,
    this.localView,
  });

  /// True once audio and video flow.
  final bool isConnected;

  /// Shows the small picture of the user's own camera.
  final bool showSelfPreview;

  /// The other person's video, or null before the call has media.
  final Widget? remoteView;

  /// The user's own camera, or null before the call has media.
  final Widget? localView;

  /// The person on the other side of the call.
  final Contact contact;

  /// True for a video call, false for a voice call.
  final bool isVideo;

  /// False once the user switches their own camera off.
  final bool isCameraOn;

  /// Builds the other person's video, or their initial while connecting.
  Widget _buildRemoteBox() {
    Widget? view = remoteView;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.headerDark),
            if (view != null && isConnected) view,
            if (!isConnected)
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    contact.initials(),
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 34,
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

  /// Builds the small self preview box in the corner.
  Widget _buildSelfPreview() {
    Widget? view = localView;
    return Semantics(
      label: isCameraOn ? 'My camera' : 'Camera off',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 96,
          height: 128,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.primaryDark),
              if (view != null && isCameraOn) view,
              if (!isCameraOn)
                const Center(
                  child: Text(
                    'Camera off',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the large avatar shown during a voice call.
  Widget _buildVoiceAvatar() {
    return Column(
      children: [
        CircleAvatar(
          radius: 56,
          backgroundColor: AppColors.primaryLight,
          child: Text(
            contact.initials(),
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 40,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          contact.name,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Voice call',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isVideo) {
      if (!showSelfPreview) {
        return _buildVoiceAvatar();
      }
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: _buildVoiceAvatar()),
          _buildSelfPreview(),
        ],
      );
    }
    // Stack puts the small self preview on top of the remote video, the
    // way a video call app does.
    return Stack(
      children: [
        _buildRemoteBox(),
        if (showSelfPreview)
          Positioned(right: 10, bottom: 10, child: _buildSelfPreview()),
      ],
    );
  }
}
