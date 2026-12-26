// The entry point of ASL Coms.
// It opens the saved data first, then starts the app, so the very first
// frame already shows the user's own profile, favorites and progress
// instead of the defaults flashing up for a moment.

import 'package:flutter/material.dart';

import 'package:final_project/app.dart';
import 'package:final_project/data/app_storage.dart';

/// Starts the application.
Future<void> main() async {
  // Talking to shared_preferences is a platform call, so the binding has to
  // exist before runApp is reached.
  WidgetsFlutterBinding.ensureInitialized();
  await loadAllStores();
  runApp(const AslComsApp());
}
