# ASL Coms — Lecture Map

Where each topic of the Mobile Application Development course shows up in
ASL Coms, so an examiner (or a teammate preparing for the viva) can jump
straight to a working example. Paths are relative to the project root; the
names in `code` are the classes or methods to look for in that file.

Group 18 — Muhammad Bilal (BSCS25073), Aaiz Ahmad (BSCS25083),
Ahmar Hammad (BSCS25097).

---

## 1. Dart fundamentals

| Topic | Where |
| --- | --- |
| Classes, named and `const` constructors, `final` fields | `lib/models/sign.dart` (`Sign`), `lib/models/contact.dart`, `lib/models/chat_message.dart` |
| Factory constructors, JSON in and out | `ChatMessage.fromJson` / `toJson` in `lib/models/chat_message.dart`; `UserProfile.fromJson` in `lib/models/user_profile.dart` |
| Null safety (`?`, `??`, `!`, `late`) | `lib/data/chat_store.dart` (`findContact` returns `Contact?`), `lib/data/json_read.dart` (safe readers with fallbacks) |
| `enum` | `CallPhase` in `lib/services/call_service.dart`, `ConnectionStatus` in `lib/services/socket_service.dart`, `FrameFormat` in `lib/services/camera_frame_converter.dart` |
| Collections (`List`, `Map`, `Set`), `where` / `map` / `sort` | `lib/data/sign_filter.dart`, `lib/data/quiz_builder.dart`, `pendingMessages()` in `lib/data/chat_store.dart` |
| Abstract classes and interfaces | `CallMedia` in `lib/services/call_media.dart`, `SocketTransport` in `lib/services/socket_service.dart`, `MicrophoneSource` in `lib/services/sound_detection_service.dart` |
| Mixins | `with WidgetsBindingObserver` in `lib/services/sound_detection_service.dart`; `with SingleTickerProviderStateMixin` in `lib/screens/learn/learn_screen.dart` |
| Pure functions that are easy to test | `lib/services/prediction_smoother.dart`, `lib/services/audio_math.dart`, `lib/data/word_suggester.dart` |

## 2. Widgets and layout

| Topic | Where |
| --- | --- |
| `StatelessWidget` | `lib/widgets/app_card.dart`, `lib/widgets/tag_pill.dart`, `lib/screens/translate/translate_cards.dart` |
| `StatefulWidget` + `setState()` | `lib/screens/translate/live_translator_screen.dart`, `lib/screens/learn/quiz_tab.dart` |
| `Row`, `Column`, `Expanded`, `Flexible`, `Wrap` | `lib/screens/translate/live_translator_screen.dart` (`_buildSituationRow`, mode chips) |
| `Stack`, `Positioned`, `AspectRatio`, `ClipRRect` | `lib/screens/connect/call_video_area.dart` (video with self preview), `lib/widgets/sign_image.dart` (photo with letter badge) |
| `FittedBox` for large system text | `lib/widgets/sign_image.dart`, `lib/screens/connect/incoming_call_screen.dart` |
| Reusable custom widgets | `lib/widgets/` — 16 widgets, for example `PrimaryButton`, `OutlinedActionButton`, `AslHeader`, `SignCard` |
| `CustomPainter` | `lib/widgets/dashed_box.dart`, `lib/widgets/sound_meter.dart` |

## 3. Material design and theming

| Topic | Where |
| --- | --- |
| `ThemeData`, Material 3, `ColorScheme.fromSeed` | `lib/theme/app_theme.dart` |
| Colour tokens (no raw hex in screens) | `lib/theme/app_colors.dart` |
| Motion tokens | `lib/theme/app_motion.dart` |
| `NavigationBar`, `AppBar`, `Card`, `ChoiceChip`, `SwitchListTile`, `Slider`, `DropdownButton`, `ExpansionTile` | `lib/screens/shell/home_shell.dart`, `lib/screens/alerts/sound_alerts_screen.dart`, `lib/screens/connect/call_cards.dart` |

## 4. State management

The project uses plain `StatefulWidget` + `setState()`, plus singleton
stores and Flutter's own `ValueNotifier`. No state-management package.

| Topic | Where |
| --- | --- |
| Local state with `setState()` | every screen, for example `lib/screens/learn/camera_practice_view.dart` |
| Shared state in singleton stores | `lib/data/*_store.dart` (7 stores, `static final X instance`) |
| Lifting state up through callbacks | `TranslateCameraCard` / `PredictionCard` / `ReplyCard` in `lib/screens/translate/translate_cards.dart` |
| `ValueNotifier` + `ValueListenableBuilder` | `SoundDetectionService.levels` drawn in `lib/screens/alerts/sound_alerts_screen.dart`; `lib/widgets/connection_banner.dart` |
| Listening to a notifier in `initState`, removing it in `dispose` | `ChatStore.changes` in `lib/screens/connect/chat_screen.dart` |

## 5. Navigation

| Topic | Where |
| --- | --- |
| Bottom navigation with kept-alive tabs (`Offstage` + `TickerMode`) | `lib/screens/shell/home_shell.dart` |
| `Navigator.push` / `pop`, passing data to a page | `_openChat` in `lib/screens/connect/connect_home_screen.dart` |
| Awaiting a page's result, refreshing afterwards | `_openTestAlert` in `lib/screens/alerts/sound_alerts_screen.dart` |
| `pushReplacement` | `_accept` in `lib/screens/connect/incoming_call_screen.dart` |
| `TabController` / `TabBarView` | `lib/screens/learn/learn_screen.dart`, `lib/screens/connect/connect_home_screen.dart` |
| `PageView` | `lib/screens/learn/lesson_screen.dart` |
| Cross-tab navigation from anywhere | `lib/data/tab_navigator.dart` |
| Opening a page from a background event (any tab) | `_showSoundAlert` and `_showIncomingCall` in `lib/screens/shell/home_shell.dart` |

## 6. Lists, grids and search

| Topic | Where |
| --- | --- |
| `GridView` | `lib/screens/dictionary/dictionary_screen.dart` (46 signs, responsive), `lib/screens/sos/sos_screen.dart` |
| `ListView.builder` (lazy, horizontal) | demo strip in `lib/screens/translate/translate_cards.dart` |
| `ListView.separated` | `lib/screens/connect/connect_home_screen.dart`, `lib/screens/alerts/sound_alerts_screen.dart` |
| Live search and filter chips | `lib/data/sign_filter.dart` used by `lib/screens/dictionary/dictionary_screen.dart` |

## 7. Forms, input and validation

| Topic | Where |
| --- | --- |
| `Form` + `GlobalKey<FormState>` + `TextFormField` validators | `lib/screens/connect/login_screen.dart` (`validateEmail`, `validatePassword`), `lib/screens/connect/register_screen.dart` (matching passwords) |
| `TextEditingController` lifecycle | `lib/screens/translate/live_translator_screen.dart`, `lib/screens/connect/call_screen.dart` |
| Long press, `Clipboard` | `lib/screens/connect/chat_screen.dart` |
| A full settings form, saved and reset | `lib/screens/profile/profile_screen.dart` |

## 8. Dialogs, sheets and feedback

| Topic | Where |
| --- | --- |
| `showDialog` / `AlertDialog` (confirm before deleting) | Clear log in `lib/screens/alerts/sound_alerts_screen.dart`; Add contact in `lib/screens/connect/connect_home_screen.dart` |
| `showModalBottomSheet` | `lib/screens/sos/emergency_sheet.dart`, Attach in `lib/screens/connect/chat_screen.dart`, `lib/widgets/contact_picker_sheet.dart` |
| `SnackBar` | `_showMessage` in most screens |
| Haptics | `lib/data/tap_feedback.dart`, `lib/services/alert_feedback_service.dart` |

## 9. Asynchronous programming

| Topic | Where |
| --- | --- |
| `Future`, `async` / `await`, error handling | `ConnectService.signIn` in `lib/services/connect_service.dart` |
| `Stream`, `StreamController`, `StreamSubscription` | `SocketService.events` in `lib/services/socket_service.dart`; the microphone stream in `lib/services/sound_detection_service.dart` |
| `Completer` and time-outs (request / reply) | `SocketService.request` in `lib/services/socket_service.dart` |
| Retry with exponential backoff | `_scheduleRetry` in `lib/services/socket_service.dart` |
| Background isolates for heavy work | `IsolateInterpreter` in `lib/services/sign_classifier.dart` and `lib/services/yamnet_classifier.dart` |

## 10. Timers and the widget lifecycle

| Topic | Where |
| --- | --- |
| `Timer` / `Timer.periodic`, cancelled in `dispose` | `lib/screens/alerts/alert_overlay_screen.dart` (flash), `lib/screens/dictionary/sign_detail_screen.dart` (replay), `lib/screens/connect/call_screen.dart` (clock); guarded by `test/disposal_test.dart` |
| `initState` / `dispose` / `didUpdateWidget` / `didChangeDependencies` | `lib/widgets/sign_camera_view.dart` |
| App lifecycle (`WidgetsBindingObserver`) | camera off in the background: `lib/widgets/sign_camera_view.dart`; microphone off in the background: `lib/services/sound_detection_service.dart` |
| `addPostFrameCallback` | starting a call after the first frame in `lib/screens/connect/call_screen.dart` |

## 11. Animations

| Topic | Where |
| --- | --- |
| Implicit: `AnimatedContainer`, `AnimatedSwitcher`, `AnimatedRotation`, `AnimatedDefaultTextStyle`, `TweenAnimationBuilder` | `lib/widgets/sign_card.dart`, `lib/screens/translate/translate_cards.dart`, `lib/screens/sos/sos_screen.dart` (180° flip), `lib/widgets/sound_meter.dart` |
| Explicit: `AnimationController` + `AnimatedBuilder` | pulsing ring in `lib/screens/connect/incoming_call_screen.dart` |
| `Hero` | dictionary card → detail page in `lib/widgets/sign_image.dart` |

## 12. Local storage

| Topic | Where |
| --- | --- |
| `shared_preferences` behind one service | `lib/data/storage_service.dart` |
| Loading every store before `runApp` | `lib/main.dart`, `lib/data/app_storage.dart` |
| JSON serialisation of models | `toJson` / `fromJson` in `lib/models/` |
| Round-trip tests (save → restart → read) | `test/persistence_test.dart` |

## 13. Networking and a backend

| Topic | Where |
| --- | --- |
| WebSockets (`web_socket_channel`) | `lib/services/socket_service.dart` |
| A JSON protocol: requests, replies, pushed events | `server/README.md`, `server/lib/src/hub.dart` |
| Writing the server (Dart, `dart:io`) | `server/lib/src/web_socket_server.dart`, `server/bin/server.dart` |
| Password hashing (PBKDF2) and tokens | `server/lib/src/passwords.dart` |
| Offline-first: local copy, outbox, sync on reconnect | `lib/data/chat_store.dart`, `_onConnected` / `_syncAndFlush` in `lib/services/connect_service.dart` |

## 14. Device features and plugins

| Feature | Plugin | Where |
| --- | --- | --- |
| Runtime permissions, "Open settings" | `permission_handler` | `lib/widgets/sign_camera_view.dart`, `lib/services/sound_detection_service.dart` |
| Camera preview and frame stream | `camera` | `lib/widgets/sign_camera_view.dart` |
| Text to speech | `flutter_tts` | `lib/services/text_to_speech_service.dart` |
| Speech to text | `speech_to_text` | `lib/services/speech_to_text_service.dart`, `lib/services/call_voice_captioner.dart` |
| Microphone stream | `record` | `RecordMicrophone` in `lib/services/sound_detection_service.dart` |
| Vibration and torch | `vibration`, `torch_light` | `lib/services/alert_feedback_service.dart` |
| Dialler and SMS app | `url_launcher` | `lib/services/phone_actions.dart` |
| Voice and video calls | `flutter_webrtc` | `lib/services/call_media.dart`, `lib/services/call_service.dart` |

## 15. On-device machine learning

| Topic | Where |
| --- | --- |
| Loading a TFLite model and running it (`flutter_litert`) | `lib/services/sign_classifier.dart` (MobileNetV2), `lib/services/yamnet_classifier.dart` (YAMNet) |
| Pre-processing camera frames (YUV → RGB, crop, rotate) | `lib/services/camera_frame_converter.dart` |
| Smoothing predictions over time | `lib/services/prediction_smoother.dart`, `lib/services/sound_event_detector.dart` |

## 16. Accessibility

| Topic | Where |
| --- | --- |
| `Semantics` labels, live regions | `lib/widgets/sign_image.dart`, captions in `lib/screens/connect/call_cards.dart`, online dots in `lib/screens/connect/connect_home_screen.dart` |
| Large system text and three phone sizes | `test/layout_test.dart` (320×568, 360×800, 412×915; 1.5× and 2.0× text) |
| Non-audio cues for deaf users (flash, buzz, torch) | `lib/screens/alerts/alert_overlay_screen.dart`, `lib/screens/connect/incoming_call_screen.dart` |

## 17. Testing

| Topic | Where |
| --- | --- |
| Unit tests | `test/prediction_smoother_test.dart`, `test/camera_frame_converter_test.dart`, `test/sound_detection_test.dart`, `test/sign_content_test.dart` |
| Widget tests (`pumpWidget`, `tap`, `enterText`, `pumpAndSettle`) | `test/live_translator_screen_test.dart`, `test/connect_screen_test.dart` |
| Faking platform plugins | `test/platform_fakes.dart`, installed by `test/flutter_test_config.dart` |
| Fake time (`fake_async`) | the backoff test in `test/socket_service_test.dart` |
| Integration against the real server logic | `test/server_harness.dart`, used by `test/connect_screen_test.dart` and `test/call_screen_test.dart` |
| Server tests (`package:test`) | `server/test/hub_test.dart` |
| Screenshots without a device | `tool/screenshots_test.dart` |

## 18. Building and releasing

| Topic | Where |
| --- | --- |
| `minSdk`, `compileSdk`, application id | `android/app/build.gradle.kts` |
| Release signing from `key.properties` | `android/app/build.gradle.kts`, README "Release build" |
| Manifest permissions and `<queries>` | `android/app/src/main/AndroidManifest.xml` |
| iOS usage descriptions and permission macros | `ios/Runner/Info.plist`, `ios/Podfile` |
| Bundled assets | `assets/` and the `assets:` block of `pubspec.yaml` |
