// The plain data class for one message in a chat.
// One class covers the three kinds of message we send: a typed text, a
// shared sign card and the summary a finished call leaves behind. The
// fields a kind does not use simply stay empty.

import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/time_format.dart';

/// A message the user typed or shared.
const String messageTypeText = 'text';

/// A message that carries one sign from the dictionary.
const String messageTypeAslCard = 'aslCard';

/// The summary a finished call leaves in the chat.
const String messageTypeCallSummary = 'callSummary';

/// Delivery states of a message the user sent. The chat bubble shows them
/// as a clock (sending), one tick (sent) and two ticks (delivered).
/// Waiting on this phone for a connection; sent again when it returns.
const String messageStatusSending = 'sending';

/// Stored on the server.
const String messageStatusSent = 'sent';

/// Arrived on the other person's phone.
const String messageStatusDelivered = 'delivered';

/// A message the other person sent to the user.
const String messageStatusReceived = 'received';

/// One message of one chat.
class ChatMessage {
  const ChatMessage({
    required this.type,
    required this.text,
    required this.isMine,
    required this.time,
    this.signId = '',
    this.replyToText = '',
    this.callDurationSeconds = 0,
    this.isVideoCall = false,
    this.transcriptLines = const [],
    this.id = '',
    this.clientId = '',
    this.status = messageStatusSent,
  });

  /// 'text', 'aslCard' or 'callSummary'.
  final String type;

  /// The text of the message, or the title of a call summary.
  final String text;

  /// True for a message the user sent, which is drawn on the right.
  final bool isMine;

  /// When the message was sent.
  final DateTime time;

  /// The sign id of an aslCard message, for example 'thank_you'.
  final String signId;

  /// The message this one replies to, or '' when it replies to nothing.
  final String replyToText;

  /// How long the call lasted, for a callSummary message.
  final int callDurationSeconds;

  /// True when a callSummary message came from a video call.
  final bool isVideoCall;

  /// The lines of the call transcript, for a callSummary message.
  final List<String> transcriptLines;

  /// The server's id for the message, or '' while it is still on its way.
  final String id;

  /// This phone's own id for a message it sent, so the server's answer can
  /// be matched to the bubble already on screen.
  final String clientId;

  /// One of the messageStatus constants above.
  final String status;

  /// Returns a copy with the server's id, time and a new status.
  ChatMessage copyWith({String? id, DateTime? time, String? status}) {
    return ChatMessage(
      type: type,
      text: text,
      isMine: isMine,
      time: time ?? this.time,
      signId: signId,
      replyToText: replyToText,
      callDurationSeconds: callDurationSeconds,
      isVideoCall: isVideoCall,
      transcriptLines: transcriptLines,
      id: id ?? this.id,
      clientId: clientId,
      status: status ?? this.status,
    );
  }

  /// Returns the time as hh:mm, for example '09:05'.
  String clockTime() {
    return clockTimeOf(time);
  }

  /// Returns the title of a call summary, for example 'Video call · 02:14'.
  String callSummaryTitle() {
    String kind = 'Voice call';
    if (isVideoCall) {
      kind = 'Video call';
    }
    return '$kind · ${durationText(callDurationSeconds)}';
  }

  /// Turns the message into the map that gets saved. The time is stored as
  /// milliseconds since the epoch, which survives a round trip exactly.
  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'text': text,
      'isMine': isMine,
      'time': time.millisecondsSinceEpoch,
      'signId': signId,
      'replyToText': replyToText,
      'callDurationSeconds': callDurationSeconds,
      'isVideoCall': isVideoCall,
      'transcriptLines': transcriptLines,
      'id': id,
      'clientId': clientId,
      'status': status,
    };
  }

  /// Rebuilds a message from a saved map. A message with no readable time
  /// falls back to the moment it is being read, so it still shows a clock.
  factory ChatMessage.fromJson(Map<String, dynamic> json, DateTime fallback) {
    return ChatMessage(
      type: jsonString(json, 'type', messageTypeText),
      text: jsonString(json, 'text', ''),
      isMine: jsonBool(json, 'isMine', false),
      time: jsonTime(json, 'time', fallback),
      signId: jsonString(json, 'signId', ''),
      replyToText: jsonString(json, 'replyToText', ''),
      callDurationSeconds: jsonInt(json, 'callDurationSeconds', 0),
      isVideoCall: jsonBool(json, 'isVideoCall', false),
      transcriptLines: jsonStringList(json, 'transcriptLines'),
      id: jsonString(json, 'id', ''),
      clientId: jsonString(json, 'clientId', ''),
      status: jsonString(json, 'status', messageStatusSent),
    );
  }
}
