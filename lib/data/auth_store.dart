// The one shared copy of the sign-in state of the Connect tab.
// There is still no real account system in this build: any valid email and
// password are accepted, and the Connect page says so on screen. What is
// real now is that the sign-in is remembered in shared_preferences, so the
// user is not thrown back to the login form after every restart. Checking
// the credentials against a server arrives with the WebSocket phase.

import 'dart:async';

import 'package:final_project/data/storage_service.dart';
import 'package:final_project/data/json_read.dart';

/// Keeps who is signed in.
class AuthStore {
  // The one shared copy of the sign-in state for the whole app.
  static final AuthStore instance = AuthStore._internal();
  AuthStore._internal();

  /// True while somebody is signed in.
  bool isSignedIn = false;

  /// The email that was used to sign in, or '' when nobody is signed in.
  String email = '';

  /// The name the user gave when registering, or '' when they only
  /// signed in with an email.
  String name = '';

  /// Reads the saved sign-in back.
  Future<void> load() async {
    Map<String, dynamic> json = StorageService.instance.readJsonObject(
      StorageKeys.auth,
    );
    if (json.isEmpty) {
      return;
    }
    isSignedIn = jsonBool(json, 'isSignedIn', false);
    email = jsonString(json, 'email', '');
    name = jsonString(json, 'name', '');
  }

  /// Writes the sign-in to the phone.
  Future<void> save() async {
    await StorageService.instance.writeJsonObject(StorageKeys.auth, {
      'isSignedIn': isSignedIn,
      'email': email,
      'name': name,
    });
  }

  /// Signs the user in with this email and name.
  void signIn(String email, String name) {
    this.email = email;
    this.name = name;
    isSignedIn = true;
    unawaited(save());
  }

  /// Signs the user out and forgets the email and the name.
  void signOut() {
    isSignedIn = false;
    email = '';
    name = '';
    unawaited(StorageService.instance.remove(StorageKeys.auth));
  }

  /// Signs out in memory only, without touching the phone. The tests call
  /// this in setUp so one test cannot leave the next one signed in.
  void clearAll() {
    isSignedIn = false;
    email = '';
    name = '';
  }
}
