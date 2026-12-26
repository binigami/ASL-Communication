// The three cards in the middle of the call screen: the sign recognition
// draft, the live captions of both people and the chat panel. They are
// kept here so call_screen.dart stays short. Each one only draws what the
// call screen hands it and reports taps back with a callback.

import 'package:flutter/material.dart';

import 'package:final_project/models/chat_message.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/widgets/app_card.dart';
import 'package:final_project/widgets/outlined_action_button.dart';
import 'package:final_project/widgets/section_label.dart';
import 'package:final_project/widgets/tag_pill.dart';

/// The card the call camera fills with the letters the user signs. The
/// draft can also be typed or corrected by hand before it is shared.
class CallRecognitionCard extends StatelessWidget {
  const CallRecognitionCard({
    super.key,
    required this.draftController,
    required this.status,
    required this.onDraftChanged,
    required this.onConfirmTapped,
    this.liveLetter = '',
  });

  /// The letter the camera sees right now, or ''.
  final String liveLetter;

  /// Holds the draft text.
  final TextEditingController draftController;

  /// For example 'Sign inside your camera picture', 'Draft ready' or 'Sent ✓'.
  final String status;

  /// Called on every key press in the draft field.
  final void Function(String text) onDraftChanged;

  /// Shares the draft with the other person.
  final VoidCallback onConfirmTapped;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: SectionLabel(text: 'My signs')),
              if (liveLetter.isNotEmpty) TagPill(text: 'Seeing $liveLetter'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Mode: Alphabet · $status',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: draftController,
            onChanged: onDraftChanged,
            decoration: const InputDecoration(
              labelText: 'Draft',
              hintText: 'Your signed letters appear here',
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedActionButton(
              label: 'Confirm & Share',
              icon: Icons.check,
              onPressed: onConfirmTapped,
            ),
          ),
        ],
      ),
    );
  }
}

/// The live captions of the call: what the other person says or signs,
/// and what the user sent, newest at the bottom. The switch sends the
/// user's own voice as captions.
class CallCaptionCard extends StatelessWidget {
  const CallCaptionCard({
    super.key,
    required this.contactName,
    required this.lines,
    required this.isVoiceCaptionOn,
    required this.onVoiceCaptionChanged,
  });

  /// The name of the other person.
  final String contactName;

  /// Every caption line so far, oldest first, ready to show.
  final List<String> lines;

  /// True while the user's voice is being captioned.
  final bool isVoiceCaptionOn;

  /// Switches the voice captions.
  final void Function(bool isOn) onVoiceCaptionChanged;

  /// Builds the newest lines; the newest one is large.
  List<Widget> _buildLines() {
    if (lines.isEmpty) {
      return [
        const Text(
          'Captions appear here when either of you speaks or shares signs.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
      ];
    }
    int first = lines.length > 4 ? lines.length - 4 : 0;
    List<Widget> widgets = [];
    for (int index = first; index < lines.length; index++) {
      bool isNewest = index == lines.length - 1;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            lines[index],
            style: TextStyle(
              color: isNewest ? AppColors.textPrimary : AppColors.textMuted,
              fontSize: isNewest ? 18 : 14,
              fontWeight: isNewest ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel(text: 'Live captions'),
          const SizedBox(height: 8),
          // Live region: a screen reader announces each new caption.
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _buildLines(),
            ),
          ),
          SwitchListTile(
            value: isVoiceCaptionOn,
            onChanged: onVoiceCaptionChanged,
            title: const Text('Caption my voice'),
            subtitle: Text('$contactName reads what you say'),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

/// The panel that can be opened during a call to read and write chat
/// messages. The messages are the real messages of that chat.
class CallChatPanel extends StatelessWidget {
  const CallChatPanel({
    super.key,
    required this.contactName,
    required this.messages,
    required this.chatController,
    required this.onSendTapped,
  });

  /// The name of the other person.
  final String contactName;

  /// The messages of this chat, oldest first.
  final List<ChatMessage> messages;

  /// Holds what the user types in the panel.
  final TextEditingController chatController;

  /// Sends what the user typed.
  final VoidCallback onSendTapped;

  /// Builds one line of the chat list.
  Widget _buildChatLine(ChatMessage message) {
    String who = contactName;
    if (message.isMine) {
      who = 'You';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        '${message.clockTime()} $who: ${message.text}',
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      ),
    );
  }

  /// Builds the newest few lines of the chat.
  List<Widget> _buildChatLines() {
    List<Widget> lines = [];
    if (messages.isEmpty) {
      lines.add(
        const Text(
          'No messages in this chat yet.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
      return lines;
    }
    // Only the last four lines are shown, so the panel stays small.
    int firstIndex = messages.length - 4;
    if (firstIndex < 0) {
      firstIndex = 0;
    }
    for (int index = firstIndex; index < messages.length; index++) {
      lines.add(_buildChatLine(messages[index]));
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        title: const Text('Chat during call'),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _buildChatLines(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: chatController,
                  decoration: const InputDecoration(
                    hintText: 'Type a message…',
                  ),
                ),
              ),
              IconButton(
                onPressed: onSendTapped,
                icon: const Icon(Icons.send, color: AppColors.primary),
                tooltip: 'Send in call',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
