// The one shared copy of the Alerts settings and the sound log.
// The Alerts page writes the switches, the sliders and the log here, and
// the flashing alert screen reads the flash speed and the vibration
// strength from it. The settings and the log are kept on the phone, so the
// sounds the user chose to watch are still chosen after a restart.
//
// isListening is deliberately not saved: the microphone has to be started
// again by hand after a restart, so remembering "on" would be a lie. It is
// the user's switch; SoundDetectionService says what the microphone is
// really doing.

import 'dart:async';

import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/sound_categories.dart';
import 'package:final_project/data/storage_service.dart';
import 'package:final_project/models/sound_event.dart';

/// How many log entries we keep.
const int maximumLoggedEvents = 50;

/// Keeps the alert settings and the recent sounds.
class AlertStore {
  // The one shared copy of the alert settings for the whole app.
  static final AlertStore instance = AlertStore._internal();
  AlertStore._internal();

  /// True while the user has switched listening on.
  bool isListening = false;

  /// Which categories are switched on, keyed by category id.
  final Map<String, bool> enabledCategories = _buildEnabledCategories();

  /// How strongly the phone should buzz, from 0 to 1.
  double vibrationStrength = 0.5;

  /// How fast the alert screen should flash, from 0 to 1.
  double flashSpeed = 0.5;

  /// True while the alert screen may flash the whole screen.
  bool screenFlashOn = true;

  /// True while the alert screen may blink the phone's torch as well. Off
  /// by default, because a torch blinking in a dark room surprises people.
  bool flashlightOn = false;

  /// The last alerts, newest first.
  final List<SoundEvent> recentEvents = [];

  /// Builds the first switch values: every sound starts switched on.
  static Map<String, bool> _buildEnabledCategories() {
    Map<String, bool> values = {};
    for (SoundCategory category in soundCategories) {
      values[category.id] = true;
    }
    return values;
  }

  /// Reads the saved settings and the saved log back.
  Future<void> load() async {
    StorageService storage = StorageService.instance;

    Map<String, dynamic> settings = storage.readJsonObject(
      StorageKeys.alertSettings,
    );
    if (settings.isNotEmpty) {
      vibrationStrength = jsonDouble(settings, 'vibrationStrength', 0.5);
      flashSpeed = jsonDouble(settings, 'flashSpeed', 0.5);
      screenFlashOn = jsonBool(settings, 'screenFlashOn', true);
      flashlightOn = jsonBool(settings, 'flashlightOn', false);
      // A category that is missing from the save, because it was added to
      // the app later, keeps its default of switched on.
      Object? saved = settings['enabledCategories'];
      if (saved is Map<String, dynamic>) {
        for (SoundCategory category in soundCategories) {
          Object? isEnabled = saved[category.id];
          if (isEnabled is bool) {
            enabledCategories[category.id] = isEnabled;
          }
        }
      }
    }

    recentEvents.clear();
    DateTime fallback = DateTime.now();
    List<dynamic> savedLog = storage.readJsonArray(StorageKeys.soundLog);
    for (Map<String, dynamic> json in jsonObjectList(savedLog)) {
      recentEvents.add(SoundEvent.fromJson(json, fallback));
    }
    while (recentEvents.length > maximumLoggedEvents) {
      recentEvents.removeLast();
    }
  }

  /// Writes the settings and the log to the phone.
  Future<void> save() async {
    StorageService storage = StorageService.instance;

    Map<String, dynamic> categoryMap = {};
    for (String categoryId in enabledCategories.keys) {
      categoryMap[categoryId] = isCategoryEnabled(categoryId);
    }
    await storage.writeJsonObject(StorageKeys.alertSettings, {
      'vibrationStrength': vibrationStrength,
      'flashSpeed': flashSpeed,
      'screenFlashOn': screenFlashOn,
      'flashlightOn': flashlightOn,
      'enabledCategories': categoryMap,
    });

    List<dynamic> eventMaps = [];
    for (SoundEvent event in recentEvents) {
      eventMaps.add(event.toJson());
    }
    await storage.writeJsonArray(StorageKeys.soundLog, eventMaps);
  }

  /// Tells whether this category is switched on.
  bool isCategoryEnabled(String categoryId) {
    bool? isEnabled = enabledCategories[categoryId];
    if (isEnabled != null) {
      return isEnabled;
    }
    return false;
  }

  /// Switches one category on or off.
  void setCategoryEnabled(String categoryId, bool isEnabled) {
    enabledCategories[categoryId] = isEnabled;
    unawaited(save());
  }

  /// Keeps the vibration strength the slider was moved to.
  void setVibrationStrength(double strength) {
    vibrationStrength = strength;
    unawaited(save());
  }

  /// Keeps the flash speed the slider was moved to.
  void setFlashSpeed(double speed) {
    flashSpeed = speed;
    unawaited(save());
  }

  /// Switches the screen flash on or off.
  void setScreenFlashOn(bool isOn) {
    screenFlashOn = isOn;
    unawaited(save());
  }

  /// Switches the blinking torch on or off.
  void setFlashlightOn(bool isOn) {
    flashlightOn = isOn;
    unawaited(save());
  }

  /// Adds one alert to the top of the log and drops the oldest entries,
  /// so the list never grows past 50.
  void addEvent(SoundEvent event) {
    recentEvents.insert(0, event);
    while (recentEvents.length > maximumLoggedEvents) {
      recentEvents.removeLast();
    }
    unawaited(save());
  }

  /// Empties the log, which the Clear log button does.
  void clearLog() {
    recentEvents.clear();
    unawaited(StorageService.instance.remove(StorageKeys.soundLog));
  }

  /// Puts every setting back to its start value and empties the log, in
  /// memory only. The tests call this in setUp so one test cannot affect
  /// the next one.
  void clearAll() {
    isListening = false;
    vibrationStrength = 0.5;
    flashSpeed = 0.5;
    screenFlashOn = true;
    flashlightOn = false;
    recentEvents.clear();
    for (SoundCategory category in soundCategories) {
      enabledCategories[category.id] = true;
    }
  }
}

/// Returns the word for a vibration strength value.
String vibrationStrengthLabel(double strength) {
  if (strength < 0.34) {
    return 'Light';
  }
  if (strength < 0.67) {
    return 'Medium';
  }
  return 'Strong';
}

/// Returns the word for a flash speed value.
String flashSpeedLabel(double speed) {
  if (speed < 0.34) {
    return 'Slow';
  }
  if (speed < 0.67) {
    return 'Normal';
  }
  return 'Fast';
}

/// Returns how long one flash lasts. A faster speed means a shorter time
/// between the color and the white background.
Duration flashInterval(double speed) {
  if (speed < 0.34) {
    return const Duration(milliseconds: 700);
  }
  if (speed < 0.67) {
    return const Duration(milliseconds: 450);
  }
  return const Duration(milliseconds: 250);
}
