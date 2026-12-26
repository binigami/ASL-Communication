// The plain data class for one line of the recent sounds log.
// It remembers which category was alerted, whether it was a test alert and
// when it happened, so the log can show the time next to the category.

import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/time_format.dart';

/// One entry of the sound log.
class SoundEvent {
  const SoundEvent({
    required this.categoryId,
    required this.isTest,
    required this.time,
  });

  /// Which sound category this was, for example 'doorbell'.
  final String categoryId;

  /// True when the user pressed Test alert instead of a real sound.
  final bool isTest;

  /// When the alert was shown.
  final DateTime time;

  /// Returns the time as hh:mm, for example '09:05'.
  String clockTime() {
    return clockTimeOf(time);
  }

  /// Turns the log entry into the map that gets saved.
  Map<String, dynamic> toJson() {
    return {
      'categoryId': categoryId,
      'isTest': isTest,
      'time': time.millisecondsSinceEpoch,
    };
  }

  /// Rebuilds a log entry from a saved map.
  factory SoundEvent.fromJson(Map<String, dynamic> json, DateTime fallback) {
    return SoundEvent(
      categoryId: jsonString(json, 'categoryId', ''),
      isTest: jsonBool(json, 'isTest', false),
      time: jsonTime(json, 'time', fallback),
    );
  }
}
