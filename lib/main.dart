// The entry point of ASL Coms.
// It opens the saved data first, then starts the app, so the very first
// frame already shows the user's own profile, favorites and progress
// instead of the defaults flashing up for a moment.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:final_project/app.dart';
import 'package:final_project/data/app_storage.dart';
import 'package:final_project/services/connect_service.dart';

/// Starts the application.
Future<void> main() async {
  // Talking to shared_preferences is a platform call, so the binding has to
  // exist before runApp is reached.
  WidgetsFlutterBinding.ensureInitialized();
  await loadAllStores();
  // A saved sign-in reconnects to the server in the background; the app
  // does not wait for it, so it opens just as fast without Wi-Fi.
  unawaited(ConnectService.instance.start());
  runApp(const AslComsApp());
}
