// The thin strip at the top of the Connect pages that says, honestly,
// whether the app can reach the server. While it cannot, messages still go
// on screen and wait with a clock icon, and the strip says that they will
// be sent when the connection is back.

import 'package:flutter/material.dart';

import 'package:final_project/services/socket_service.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_motion.dart';

/// The connection status strip.
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ConnectionStatus>(
      valueListenable: SocketService.instance.status,
      builder: (BuildContext context, ConnectionStatus status, Widget? _) {
        Color color = AppColors.success;
        IconData icon = Icons.cloud_done_outlined;
        String text = 'Connected';
        bool canRetry = false;
        if (status == ConnectionStatus.connecting) {
          color = AppColors.warning;
          icon = Icons.cloud_sync_outlined;
          text = 'Reconnecting… messages will send when it is back';
          canRetry = true;
        } else if (status == ConnectionStatus.offline) {
          color = AppColors.textMuted;
          icon = Icons.cloud_off_outlined;
          text = 'Offline — showing the chats saved on this phone';
          canRetry = true;
        }
        return AnimatedContainer(
          duration: AppMotion.normal,
          width: double.infinity,
          color: color.withValues(alpha: 0.12),
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                  ),
                ),
              ),
              if (canRetry)
                TextButton(
                  onPressed: SocketService.instance.retryNow,
                  child: const Text('Retry'),
                ),
            ],
          ),
        );
      },
    );
  }
}
