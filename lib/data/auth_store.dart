// The one shared copy of the sign-in state of the Connect tab.
// The ASL Coms server checks the email and password; what this store keeps
// is the answer: who the user is and the sign-in token the server gave out.
// The token is saved in shared_preferences, so after a restart the app
// signs back in by itself (ConnectService sends it with "resume") instead
// of asking for the password again. The password itself is never stored.
//
// The server address is saved too, and is kept after signing out, so the
// next sign-in on the same Wi-Fi does not need it typed again.

import 'dart:async';

import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/storage_service.dart';

/// The server address used until the user types another one. The Android
/// emulator reaches the computer it runs on at 10.0.2.2. A build for a real
/// phone can bake in the laptop's address:
///   flutter run --dart-define=ASL_SERVER=ws://192.168.1.20:8080/ws
const String defaultServerUrl = String.fromEnvironment(
  'ASL_SERVER',
  defaultValue: 'ws://10.0.2.2:8080/ws',
);

/// Keeps who is signed in.
class AuthStore {
  // The one shared copy of the sign-in state for the whole app.
  static final AuthStore instance = AuthStore._internal();
  AuthStore._internal();

  /// True while somebody is signed in.
  bool isSignedIn = false;

  /// The server's id for the user, for example 'u3'.
  String userId = '';

  /// The email the account uses, or '' when nobody is signed in.
  String email = '';

  /// The name the account was registered with.
  String name = '';

  /// 'Deaf', 'Hard of hearing' or 'Hearing'.
  String hearingStatus = '';

  /// The sign-in token from the server, or '' when signed out.
  String token = '';

  /// Where the ASL Coms server is, for example 'ws://192.168.1.20:8080/ws'.
  String serverUrl = defaultServerUrl;

  /// Reads the saved sign-in back.
  Future<void> load() async {
    Map<String, dynamic> json = StorageService.instance.readJsonObject(
      StorageKeys.auth,
    );
    if (json.isEmpty) {
      return;
    }
    userId = jsonString(json, 'userId', '');
    email = jsonString(json, 'email', '');
    name = jsonString(json, 'name', '');
    hearingStatus = jsonString(json, 'hearingStatus', '');
    token = jsonString(json, 'token', '');
    serverUrl = jsonString(json, 'serverUrl', defaultServerUrl);
    // A save from before Phase 4 has no token: that "sign-in" was never
    // checked by a server, so it does not count any more.
    isSignedIn = token.isNotEmpty && userId.isNotEmpty;
  }

  /// Writes the sign-in to the phone.
  Future<void> save() async {
    await StorageService.instance.writeJsonObject(StorageKeys.auth, {
      'userId': userId,
      'email': email,
      'name': name,
      'hearingStatus': hearingStatus,
      'token': token,
      'serverUrl': serverUrl,
    });
  }

  /// Keeps the account the server just signed in.
  void signIn({
    required String userId,
    required String email,
    required String name,
    required String token,
    String hearingStatus = '',
  }) {
    this.userId = userId;
    this.email = email;
    this.name = name;
    this.token = token;
    this.hearingStatus = hearingStatus;
    isSignedIn = true;
    unawaited(save());
  }

  /// Keeps a new server address.
  void setServerUrl(String url) {
    serverUrl = url.trim();
    unawaited(save());
  }

  /// Forgets the account and its token. The server address stays.
  void signOut() {
    isSignedIn = false;
    userId = '';
    email = '';
    name = '';
    hearingStatus = '';
    token = '';
    unawaited(save());
  }

  /// Signs out in memory only, without touching the phone. The tests call
  /// this in setUp so one test cannot leave the next one signed in.
  void clearAll() {
    isSignedIn = false;
    userId = '';
    email = '';
    name = '';
    hearingStatus = '';
    token = '';
    serverUrl = defaultServerUrl;
  }
}
