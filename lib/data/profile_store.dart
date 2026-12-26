// The one shared copy of the user's profile for the whole app.
// The Profile page reads it when it opens and writes to it when the user
// taps Save. Every change is also written to shared_preferences, so the
// profile is still there the next time the app is opened.
//
// The rule every store in this folder follows: a method that changes
// something updates memory straight away and starts the write to the phone
// with unawaited(), so screens stay simple and never have to await a store.

import 'dart:async';

import 'package:final_project/data/storage_service.dart';
import 'package:final_project/models/user_profile.dart';

/// Keeps the profile the user saved.
class ProfileStore {
  // The one shared copy of the profile for the whole app.
  static final ProfileStore instance = ProfileStore._internal();
  ProfileStore._internal();

  /// The profile shown everywhere in the app.
  UserProfile currentProfile = buildDefaultProfile();

  /// Reads the saved profile back. main() awaits this before the app starts.
  Future<void> load() async {
    Map<String, dynamic> json = StorageService.instance.readJsonObject(
      StorageKeys.profile,
    );
    if (json.isEmpty) {
      // Nothing saved yet, so a new user starts with the defaults.
      return;
    }
    currentProfile = UserProfile.fromJson(json);
  }

  /// Writes the profile to the phone.
  Future<void> save() async {
    await StorageService.instance.writeJsonObject(
      StorageKeys.profile,
      currentProfile.toJson(),
    );
  }

  /// Replaces the saved profile with the one from the form.
  void saveProfile(UserProfile profile) {
    currentProfile = profile;
    unawaited(save());
  }

  /// Puts every value back to what a new user starts with, on screen and on
  /// the phone.
  void resetToDefaults() {
    currentProfile = buildDefaultProfile();
    unawaited(StorageService.instance.remove(StorageKeys.profile));
  }

  /// Empties the store in memory only, without touching the phone. There is
  /// one shared copy of this store, so the tests call this in setUp to make
  /// sure one test cannot affect the next one.
  void clearAll() {
    currentProfile = buildDefaultProfile();
  }
}
