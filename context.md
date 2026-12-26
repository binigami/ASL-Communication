# ASL Coms — Project Context (Source of Truth)

> Audited against the working tree on 2026-12-26, then updated at the end of
> Phase 1. Every number, path and setting below was read from the repository,
> not from memory.

---

## 1. Identity & Team (Group 18)

- **App Name:** ASL Coms
- **Flutter package name:** `final_project` (the `pubspec.yaml` `name:` field — every
  internal import is therefore `package:final_project/...`)
- **Android applicationId / namespace:** `com.group18.asl_coms`
- **Course:** Mobile Application Development (Flutter & Dart)
- **Team Members:**
  | Name | Roll Number |
  | --- | --- |
  | Muhammad Bilal | BSCS25073 |
  | Aaiz Ahmad | BSCS25083 |
  | Ahmar Hammad | BSCS25097 |

  These three are also encoded in `lib/data/team_data.dart` as `teamMembers`,
  which the About card of the Profile page renders.
- **Mission:** Remove everyday communication barriers for deaf and hard-of-hearing
  people through real-time ASL translation, accessible calling with live subtitles,
  learning tools, emergency communication, and environmental sound alerts.
- **Origin:** Grew out of our 1st-place XR Hackathon 3.0 ASL translation project
  (29 classes: A–Z, space, del, nothing; ~87,000 Kaggle images; MobileNetV2).

---

## 2. Verified Toolchain & Build State

| Item | Value |
| --- | --- |
| Flutter | 3.47.5 • stable • revision `6a19cca564` |
| Dart | 3.13.4 |
| DevTools | 2.60.0 |
| `pubspec.yaml` SDK constraint | `sdk: ^3.13.4` |
| Flutter SDK constraint | *not declared* (only the Dart `sdk:` bound exists) |
| `flutter analyze` | **No issues found!** — exit code 0 |
| `flutter test` | **All tests passed!** — 284 tests, exit code 0 |
| `flutter build apk --release --split-per-abi` | **✓ Built**, signed with the release key (Phase 6) |
| `cd server && dart test` | **All tests passed!** — 17 tests, exit code 0 |
| `flutter build apk --debug` | **✓ Built build/app/outputs/flutter-apk/app-debug.apk** |
| Lints | `package:flutter_lints/flutter.yaml`, no rule overrides |
| Analyzer excludes | `build/`, `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` |

The suite runs clean: the `warnIfMissed` tap warnings that used to come out of
`test/layout_test.dart` on the 320×568 size are gone — the Emergency button was moved
out of the scrolling area, and the three ordinary mid-page controls are now reached
with `tester.ensureVisible()` the way a real user reaches them.

### Code size

| Area | Files | Lines |
| --- | --- | --- |
| `lib/` | 100 Dart files | 19,568 |
| `test/` | 23 test files + 5 helpers (`test_helpers`, `platform_fakes`, `flutter_test_config`, `server_harness`, `call_fakes`) | 7,098 |
| `server/` | 7 Dart files (own package) | 1,223 |

---

## 3. Dependencies — Current Reality

Twelve third-party packages: one from Phase 1, five from Phase 2, three from Phase 3,
two from Phase 4, one from Phase 5.

```yaml
environment:
  sdk: ^3.13.4

dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.3.2   # 2.5.6 — Phase 1 persistence
  camera: ^0.12.2              # 0.12.2 — live preview + frame stream (CameraX on Android)
  flutter_litert: ^4.5.0       # 4.5.0 — LiteRT (TFLite) inference, IsolateInterpreter
  flutter_tts: ^4.2.5          # 4.2.5 — Speak / Read aloud
  speech_to_text: ^7.5.0       # 7.5.0 — reply microphone on Translate
  permission_handler: ^13.1.1  # 13.1.1 — camera/mic permission + Open settings
  record: ^7.2.0               # 7.2.0 — 16 kHz PCM microphone stream for YAMNet
  vibration: ^3.3.0            # 3.3.0 — alert buzz at the slider's amplitude
  torch_light: ^2.0.0          # 2.0.0 — blinking torch on alerts
  web_socket_channel: ^3.0.3   # 3.0.3 — the one connection to the ASL Coms server
  url_launcher: ^6.3.3         # 6.3.3 — SOS: tel: and sms: links
  flutter_webrtc: ^1.8.0       # 1.8.0 — peer-to-peer voice and video calls

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  fake_async: ^1.3.3           # fast-forwards time in the reconnect test
  asl_coms_server:             # the server's real hub, run in memory by the tests
    path: server               #   (dev only, not shipped in the app)

flutter:
  uses-material-design: true
  assets:
    - assets/models/
```

`assets/models/` holds:

| File | What it is |
| --- | --- |
| `asl_fingerspelling_mobilenet_v2.tflite` | 9 MB MobileNetV2 fingerspelling classifier. Input `1×160×160×3` float32 RGB 0–255 (it rescales itself), output `1×28` softmax. |
| `asl_labels.txt` | 28 labels in output order: `A`–`Z`, `del`, `space` |
| `LICENSE_model.txt` | Source ([priyanka-maz/sign-language-detection](https://github.com/priyanka-maz/sign-language-detection), MIT) and the MIT notice |
| `yamnet.tflite` | 4.1 MB YAMNet (Google, Apache-2.0, MediaPipe float32 build). Input `[15600]` float32 samples (0.975 s, 16 kHz, −1..1), output `1×521` AudioSet scores. |
| `yamnet_labels.txt` | 521 AudioSet display names in output order (from `yamnet_class_map.csv`) |
| `LICENSE_yamnet.txt` | Sources and the Apache-2.0 notice |

Nothing planned is missing any more. The server package depends only on `crypto`
(plus `test` and `lints` for development).

---

## 4. Android Configuration — Current Reality

### `android/app/build.gradle.kts`

| Setting | Value | Note |
| --- | --- | --- |
| `namespace` | `com.group18.asl_coms` | |
| `applicationId` | `com.group18.asl_coms` | |
| `compileSdk` | **`37`** (Phase 2) | `permission_handler_android` 14 requires it; does not change which phones run the app |
| `minSdk` | **`24`** (pinned in Phase 1) | required by `flutter_webrtc` and the TFLite runtime |
| `targetSdk` | `flutter.targetSdkVersion` | merges to 36 |
| `ndkVersion` | `flutter.ndkVersion` | pin once TFLite lands |
| Java / Kotlin JVM target | 17 / `JVM_17` | |
| `release` signing | from `android/key.properties` + `app/upload-keystore.jks` (both git-ignored); falls back to the debug key with a Gradle warning | Phase 6; README "Release signing" |

### `android/app/src/main/AndroidManifest.xml`

- `android:label="ASL Coms"` — corrected in Phase 1 (was `asl_coms`).
- `android:icon="@mipmap/ic_launcher"` — stock Flutter launcher icon.
- `MainActivity` uses `singleTop`, `LaunchTheme`, `adjustResize` — stock Flutter.
- **Permissions declared** (Phase 1): `CAMERA`, `RECORD_AUDIO`, `INTERNET`, `VIBRATE`,
  `FLASHLIGHT`. Camera, front camera and microphone are declared as
  `<uses-feature android:required="false">`, so a phone missing one can still install
  the app and use the other tabs.
- **`<queries>`**: the stock `PROCESS_TEXT` entry plus `DIAL` (`tel:`), `VIEW` (`sms:`)
  and `SENDTO` (`smsto:`), which Android 11 and newer need before the SOS page can hand
  a number to the dialler or the messaging app in Phase 4.
- Phase 2 added `<queries>` for `android.intent.action.TTS_SERVICE` (flutter_tts) and
  `android.speech.RecognitionService` (speech_to_text), and removes the camera plugin's
  `WRITE_EXTERNAL_STORAGE` / `READ_EXTERNAL_STORAGE` with `tools:node="remove"`, because
  the app never saves a picture.
- Phase 5 declared `MODIFY_AUDIO_SETTINGS` (earpiece ↔ loudspeaker) and
  `ACCESS_NETWORK_STATE` for `flutter_webrtc`. Its `audioswitch` library also adds
  `BLUETOOTH` (maxSdk 30, granted at install) so calls can use a Bluetooth headset.

### Verified in the merged manifest

`flutter build apk --debug` succeeds, and
`build/app/intermediates/merged_manifests/debug/.../AndroidManifest.xml` confirms:
`android:label="ASL Coms"`, `android:minSdkVersion="24"`, `android:targetSdkVersion="36"`,
and all five permissions. (`DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` also appears —
AndroidX adds that one itself.) After Phase 2 the merged list is `CAMERA, RECORD_AUDIO,
INTERNET, VIBRATE, FLASHLIGHT` plus `ACCESS_NETWORK_STATE` (from androidx.media3, pulled
in by the camera plugin) and `DUMP` (androidx; a system-only permission that is never
granted to a normal app). The APK contains the model, the labels and `libLiteRt.so` /
`libflutter_litert_runtime.so`.

---

## 5. Exact Folder Structure

```
ASL-Communication/
├── context.md                  ← this file
├── progress.md
├── README.md                   ← features, screenshots, setup, server, build, signing
├── LECTURE_MAP.md              ← course topics → files (Phase 6)
├── DEVICE_TESTING.md           ← the real-device test script (Phase 6)
├── screenshots/                ← 12 PNGs drawn by tool/screenshots_test.dart
├── tool/screenshots_test.dart  ← renders the real app with real fonts, no phone needed
├── pubspec.yaml
├── analysis_options.yaml
├── docs/
│   └── Group18_ASM1.pdf        ← untracked on purpose (assignment brief)
├── server/                     ← Phase 4: the ASL Coms WebSocket server (Dart)
│   ├── bin/server.dart         (49)   entry point; prints the address for the app
│   ├── lib/src/hub.dart        (456)  protocol: accounts, contacts, chat, presence, signal
│   ├── lib/src/database.dart   (217)  memory + data/db.json persistence
│   ├── lib/src/passwords.dart  (59)   PBKDF2-HMAC-SHA256, tokens
│   ├── lib/src/web_socket_server.dart (78) dart:io HTTP → WebSocket on /ws
│   ├── test/hub_test.dart      (356)  17 tests incl. a real WebSocket
│   └── README.md                       how to run, protocol table
├── assets/
│   ├── models/                 ← Phase 2/3: sign model, YAMNet, labels, licences
│   └── signs/                  ← Phase 6: photos of A–Z (MIT) + licence
├── android/  ios/  web/  linux/  macos/  windows/
├── lib/
│   ├── main.dart                       (18)   loads storage, then runApp
│   ├── app.dart                        (22)   MaterialApp → HomeShell
│   │
│   ├── data/                           23 files — stores + storage + content
│   │   ├── storage_service.dart        (191)  the only shared_preferences caller
│   │   ├── app_storage.dart            (45)   loadAllStores() / saveAllStores()
│   │   ├── json_read.dart              (83)   defensive JSON field readers
│   │   ├── alert_store.dart            (206)  singleton store, persisted
│   │   ├── auth_store.dart             (74)   singleton store, persisted
│   │   ├── chat_store.dart             (251)  singleton store, persisted
│   │   ├── favorites_store.dart        (64)   singleton store, persisted
│   │   ├── phrase_store.dart           (73)   singleton store, persisted
│   │   ├── profile_store.dart          (63)   singleton store, persisted
│   │   ├── progress_store.dart         (197)  singleton store + QuizAttempt
│   │   ├── tab_navigator.dart          (15)   singleton callback holder
│   │   ├── tap_feedback.dart           (24)   the two confirmation buzzes
│   │   ├── phrase_data.dart            (114)  SOS quick phrases, 6 categories
│   │   ├── quick_help_data.dart        (65)   per-page help text, 7 page keys
│   │   ├── quiz_builder.dart           (157)  builds quiz questions
│   │   ├── sign_data.dart              (237)  46 signs + compare presets + labels
│   │   ├── sign_content.dart           (466)  Phase 6: notes + steps of every sign, compare notes
│   │   ├── sign_filter.dart            (42)   dictionary search/filter
│   │   ├── sound_categories.dart       (88)   6 sound categories
│   │   ├── team_data.dart              (20)   Group 18 members
│   │   ├── time_format.dart            (24)   clock formatting
│   │   ├── word_list.dart              (267)  ~150 common words + situation lists
│   │   └── word_suggester.dart         (40)   prefix suggestions
│   │
│   ├── models/                         7 plain immutable data classes
│   │   ├── call_record.dart            (57)
│   │   ├── chat_message.dart           (71)   messageTypeText / AslCard / CallSummary
│   │   ├── contact.dart                (37)
│   │   ├── quiz_question.dart          (28)
│   │   ├── sign.dart                   (42)
│   │   ├── sound_event.dart            (28)
│   │   └── user_profile.dart           (74)   + defaults & dropdown options
│   │
│   ├── screens/                        30 files across 9 feature folders
│   │   ├── shell/home_shell.dart       (111)  6-tab NavigationBar
│   │   ├── connect/                    9 files
│   │   │   ├── connect_screen.dart          (58)   auth gate
│   │   │   ├── login_screen.dart            (200)
│   │   │   ├── register_screen.dart         (228)
│   │   │   ├── connect_home_screen.dart     (391)  contacts + calls tabs
│   │   │   ├── chat_screen.dart             (547)
│   │   │   ├── call_screen.dart             (478)  real call, signs + voice captions
│   │   │   ├── incoming_call_screen.dart    (229)  rings over any tab (pulse + buzz)
│   │   │   ├── call_cards.dart              (262)  My signs, Live captions, chat
│   │   │   ├── call_controls.dart           (151)
│   │   │   └── call_video_area.dart         (166)  remote video + self preview
│   │   ├── translate/                  2 files
│   │   │   ├── live_translator_screen.dart  (603)
│   │   │   └── translate_cards.dart         (376)
│   │   ├── learn/                      8 files
│   │   │   ├── learn_screen.dart            (106)  TabController host
│   │   │   ├── lessons_tab.dart             (123)
│   │   │   ├── lesson_screen.dart           (302)  PageView walkthrough
│   │   │   ├── quiz_tab.dart                (474)
│   │   │   ├── quiz_result_screen.dart      (241)
│   │   │   ├── progress_tab.dart            (207)
│   │   │   ├── camera_practice_screen.dart  (34)
│   │   │   └── camera_practice_view.dart    (222)
│   │   ├── dictionary/                 4 files
│   │   │   ├── dictionary_screen.dart       (372)  3-column grid
│   │   │   ├── sign_detail_screen.dart      (416)
│   │   │   ├── compare_screen.dart          (270)
│   │   │   └── find_by_camera_screen.dart   (84)   placeholder page
│   │   ├── sos/                        2 files
│   │   │   ├── sos_screen.dart              (516)
│   │   │   └── emergency_sheet.dart         (182)
│   │   ├── alerts/                     2 files
│   │   │   ├── sound_alerts_screen.dart     (509)
│   │   │   └── alert_overlay_screen.dart    (207)  flashing + haptics
│   │   ├── profile/profile_screen.dart (706)  largest file in the project
│   │   └── shared/                     2 files
│   │       ├── fingerspell_screen.dart      (345)  timed letter slideshow
│   │       └── large_text_screen.dart       (140)
│   │
│   ├── theme/
│   │   ├── app_colors.dart             (60)   16 named colors
│   │   ├── app_motion.dart             (44)   4 durations, 2 curves, Hero tags
│   │   └── app_theme.dart              (72)   the one light ThemeData
│   │
│   ├── services/                       17 files — Phase 2 ML + speech, Phase 3 sound, Phase 4 server, Phase 5 calls
│   │   ├── sign_classifier.dart        (152)  loads the .tflite once, isolate inference
│   │   ├── camera_frame_converter.dart (210)  YUV/BGRA → cropped, rotated 160×160 RGB
│   │   ├── prediction_smoother.dart    (113)  N agreeing frames → one committed label
│   │   ├── text_to_speech_service.dart (64)   flutter_tts with the profile's voice
│   │   ├── speech_to_text_service.dart (~110) speech_to_text; borrows the mic from alerts
│   │   ├── audio_math.dart             (60)   PCM16 → samples, RMS → meter level
│   │   ├── sound_event_detector.dart   (185)  AudioSet names → 6 categories, streaks, cool-down
│   │   ├── yamnet_classifier.dart      (95)   loads YAMNet once, isolate inference
│   │   ├── sound_detection_service.dart (402) app-wide mic → YAMNet → onDetection + meter
│   │   ├── alert_feedback_service.dart (129)  vibration amplitude + torch
│   │   ├── socket_service.dart         (362)  one WebSocket, request/reply, backoff
│   │   ├── connect_service.dart        (378)  sign-in, resume → sync → outbox, events
│   │   ├── phone_actions.dart          (53)   tel: / sms: through url_launcher
│   │   ├── call_service.dart           (623)  call state machine, signalling, captions
│   │   ├── call_media.dart             (318)  CallMedia interface + WebRtcCallMedia
│   │   ├── call_sign_reader.dart       (134)  call camera frames → sign model
│   │   └── call_voice_captioner.dart   (85)   speech to text → live captions
│   │
│   └── widgets/                        16 reusable widgets
│       ├── app_card.dart               (40)
│       ├── asl_header.dart             (205)  gradient header + help + Profile
│       ├── connection_banner.dart      (67)   Connected / Reconnecting / Offline strip
│       ├── contact_picker_sheet.dart   (99)
│       ├── dashed_box.dart             (85)   CustomPainter dashed border
│       ├── message_bubble.dart         (205)
│       ├── outlined_action_button.dart (64)
│       ├── phrase_button.dart          (65)
│       ├── primary_button.dart         (63)
│       ├── section_label.dart          (26)
│       ├── sign_camera_view.dart       (597)  the shared live camera box (Phase 2)
│       ├── sign_card.dart              (83)
│       ├── sign_image.dart             (233)  letter photo, or the styled box of a word
│       ├── sound_meter.dart            (75)
│       ├── status_badge.dart           (56)
│       └── tag_pill.dart               (42)
│
└── test/                               18 test files + 3 helpers
    ├── app_smoke_test.dart             (349)
    ├── layout_test.dart                (450)  3 phone sizes × parameterised cases
    ├── connect_screen_test.dart        (481)
    ├── learn_screen_test.dart          (548)
    ├── persistence_test.dart           (485)  24 save → restart → read-back tests
    ├── sos_screen_test.dart            (430)
    ├── live_translator_screen_test.dart (372)
    ├── sound_alerts_screen_test.dart   (339)
    ├── call_screen_test.dart           (239)
    ├── quiz_builder_test.dart          (174)
    ├── profile_screen_test.dart        (159)
    ├── disposal_test.dart              (120)  Timer-cancellation guards
    ├── sign_filter_test.dart           (93)
    ├── word_suggester_test.dart        (55)
    ├── prediction_smoother_test.dart   (110)  Phase 2
    ├── camera_frame_converter_test.dart (164) Phase 2
    ├── speech_services_test.dart       (62)   Phase 2
    ├── sign_classifier_test.dart       (33)   Phase 2 — runs the real model
    ├── sound_detection_test.dart       (208)  Phase 3 — includes the real YAMNet
    ├── socket_service_test.dart        (258)  Phase 4 — backoff, timeouts, real WebSocket
    ├── call_screen_test.dart           (591)  Phase 5 — 20 call flows on the real hub
    ├── call_pipeline_test.dart         (126)  Phase 5 — RGBA, decode, real model
    ├── call_fakes.dart                 (115)  FakeCallMedia (pretend WebRTC)
    ├── server_harness.dart             (208)  the real hub in memory + RawClient
    ├── test_helpers.dart               (95)   store resets + mock storage
    ├── platform_fakes.dart             (204)  fake permission/TTS/STT/vibration/torch + FakeMicrophone
    └── flutter_test_config.dart        (15)   installs the fakes before every test
```

---

## 6. Architecture

### Entry path

`main()` is `async`. It calls `WidgetsFlutterBinding.ensureInitialized()`, awaits
`loadAllStores()` so the saved data is in memory before the first frame, then runs
`AslComsApp` (`MaterialApp`, `title: 'ASL Coms'`, `debugShowCheckedModeBanner: false`,
`AppTheme.buildLightTheme()`) → `HomeShell`.

### Navigation

- `HomeShell` is a `StatefulWidget` holding `int _selectedIndex`, rendered through a
  Material 3 `NavigationBar` with `labelBehavior: alwaysShow`.
- Tab order and indices: **0 Connect · 1 Translate · 2 Learn · 3 Dictionary ·
  4 SOS · 5 Alerts**.
- **The app opens on index `1`, Translate**, named by the constant `translateTabIndex`.
  This matches the Phase 0 plan, which called Translate the front page.
- The SOS destination keeps `AppColors.danger` for both `icon` and `selectedIcon`, so
  it stays red in every state and is findable under stress.
- **Tabs keep their state.** A tab is built the first time it is opened (tracked in
  `_visitedIndexes`) and then kept alive inside `Offstage` + `TickerMode`, so coming
  back to it finds the scroll offset and any half-finished quiz exactly as they were.
  `Offstage` is used rather than `IndexedStack` on purpose: `IndexedStack` wraps hidden
  children in `Visibility.maintain`, which keeps every hidden page laid out and painted
  at zero opacity — and would also make hidden pages visible to widget-test finders.
  An offstage page costs nothing until it is shown again.
  `test/app_smoke_test.dart` proves this with "a tab keeps its state while another tab
  is open".
- **Profile is not a tab.** `ProfileScreen` is pushed from exactly two places:
  `widgets/asl_header.dart` (the avatar button present on every page header) and
  `screens/sos/emergency_sheet.dart` ("Open Profile" when no emergency contact is set).
- Cross-tab jumps go through `TabNavigator.instance.goToTab`, a nullable callback that
  `HomeShell` installs in `initState()` and **clears in `dispose()`** so a dead `State`
  is never retained.

### State management — confirmed, as specified

- **26** files extend `StatefulWidget`; **104** `setState(` call sites. Phase 3 also uses
  Flutter's built-in `ValueNotifier` + `ValueListenableBuilder` (still no package) so
  only the meter rebuilds ~12 times a second, not the whole Alerts page.
- **7** plain Dart singleton stores, every one shaped as
  `static final X instance = X._internal();` + a private `X._internal()` constructor.
- **No Provider, Riverpod, Bloc, GetX, get_it, MobX or Redux** — verified by grep over
  `lib/` and `pubspec.yaml`. The only matches for "provider" are
  `SingleTickerProviderStateMixin` in `learn_screen.dart` and `connect_home_screen.dart`,
  which is a Flutter framework mixin for `TabController`, not the Provider package.
- Every store exposes `clearAll()` purely so `test_helpers.clearAllStores()` can reset
  global state in `setUp`, keeping the tests independent of each other.
- Phase 2 added **services** in the same shape (`TextToSpeechService.instance`,
  `SpeechToTextService.instance`, `SignClassifier.instance`) plus two plain-Dart
  helpers (`PredictionSmoother`, `convertFrameToModelInput`). Phase 3 added
  `SoundDetectionService`, `YamnetClassifier` and `AlertFeedbackService` the same way. Screens still just call
  them and `setState()`; the camera itself lives inside one `StatefulWidget`,
  `SignCameraView`.

### The seven stores

| Store | Holds | Storage key(s) |
| --- | --- | --- |
| `AuthStore` | `isSignedIn`, `userId`, `email`, `name`, `hearingStatus`, `token`, `serverUrl` | `auth` |
| `ProfileStore` | `currentProfile` (`UserProfile`) | `profile` |
| `ChatStore` | `contacts`, `messagesByContactId`, `callRecords`, `ownerUserId`, `changes` (notifier) | `contacts`, `messages`, `call_records`, `chat_owner` |
| `FavoritesStore` | `favoriteSignIds` | `favorites` |
| `PhraseStore` | `savedPhrases` | `saved_phrases` |
| `ProgressStore` | `attempts`, `mistakesBySignId` | `quiz_attempts`, `sign_mistakes` |
| `AlertStore` | `isListening`, `enabledCategories`, `vibrationStrength`, `flashSpeed`, `screenFlashOn`, `recentEvents` (capped at `maximumLoggedEvents = 50`) | `alert_settings`, `sound_log` |

**Every store now persists** (Phase 1). The rule each one follows: a method that
changes something updates memory straight away and starts the write with
`unawaited(save())`, so no screen ever has to await a store and every existing call
site kept working unchanged. `load()` and `save()` are the only async methods.

Deliberate exceptions:

- **`isListening` is never saved.** The microphone has to be started again by hand
  after a restart, so remembering "on" would be a lie.
- **`clearAll()` empties a store in memory only** and does not touch the phone. The
  tests call it in `setUp`. The user-facing resets are separate and do clear the
  phone: `ProfileStore.resetToDefaults()`, `ProgressStore.resetProgress()` (behind
  Learn → Progress → "Reset progress"), `AlertStore.clearLog()` and `AuthStore.signOut()`.
- **`ChatStore` is the phone's copy of the server's data** (Phase 4). A fresh install
  starts empty; old sample chats without an owner are dropped on load; a different
  account signing in wipes the copy; messages written offline wait with status
  `sending` and are sent after the next reconnect. Tests that only need something on
  screen use `seedDemoChats()`; tests of the real flow use `signInToDemo()`.

### Models

Seven immutable `const`-constructible data classes — `Sign`, `Contact`, `ChatMessage`
(types `messageTypeText`, `messageTypeAslCard`, `messageTypeCallSummary`), `CallRecord`,
`QuizQuestion`, `SoundEvent`, `UserProfile`, plus `QuizAttempt` in `progress_store.dart`.

**Six of them carry `toJson` / `fromJson`**: `UserProfile`, `Contact`, `ChatMessage`,
`CallRecord`, `SoundEvent` and `QuizAttempt`. `Sign` and `QuizQuestion` deliberately do
**not** — `Sign` is static catalogue data that the stores reference by id (favorites and
mistakes save sign ids, not signs), and a `QuizQuestion` is generated fresh for each
quiz. Adding serialisation to those two would be dead code.

Times are stored as `millisecondsSinceEpoch`, which round-trips exactly. Every
`fromJson` reads through `data/json_read.dart`, so a missing key or a field whose type
changed falls back to a default instead of throwing — a half-written or outdated save
can never stop the app from opening. `test/persistence_test.dart` covers that directly
with "damaged saved text falls back to the defaults".

### Storage layer

`data/storage_service.dart` is **the only file that imports `shared_preferences`**. It
owns one `SharedPreferences` instance, the full list of keys as `StorageKeys` constants,
and typed read/write helpers for text, string lists, JSON objects and JSON arrays.

It is deliberately safe to use before `init()`: reading returns the fallback and writing
does nothing. That is what lets the ~160 pre-existing widget tests keep running without
setting up storage, while `test_helpers.useMockStorage()` opens an in-memory
`SharedPreferences` for the tests that do check saving.

### Static content catalogues

| Catalogue | Size |
| --- | --- |
| `allSigns` | **46** — 26 letters (A–Z) + 20 words (6 greetings, 14 everyday) |
| `comparePresets` | 8 look-alike pairs (m/n, a/s, u/v, k/p, g/q, i/j, d/z, c/o) |
| Letter compare groups | `asetmn`, `uvr`, `kp`, `gqh`, `ij`, `dz`, `co` |
| `soundCategories` | 6 — smoke, siren, doorbell, knocking, baby, shouting |
| `phraseCategories` | 6 — general, medical, police, food, travel, saved |
| Built-in SOS phrases | 30 (6 per category × 5; `saved` is fed by `PhraseStore`) |
| `commonWords` | ~150, plus per-situation lists |
| `hearingStatusOptions` | Deaf, Hard of hearing, Hearing |
| `speechLanguageOptions` | English (en-US), Urdu (ur-PK) |
| Speech rate range | `minimumSpeechRate` 0.25 → `maximumSpeechRate` 1.0 |
| Quick-help page keys | translate, connect, learn, dictionary, sos, alerts, profile |

---

## 7. Theme Tokens

All sixteen live in `lib/theme/app_colors.dart`. No screen writes a raw hex value.

| Token | Hex | Used for |
| --- | --- | --- |
| `headerDark` | `#1B3A3D` | top of the page header gradient |
| `headerLight` | `#2C5559` | bottom of the page header gradient |
| `primary` | `#3B8689` | filled buttons, main accent |
| `primaryDark` | `#1F4A4D` | selected chips and cards |
| `primaryLight` | `#E6F0F0` | placeholder sign image fill, nav indicator |
| `background` | `#F4F6F6` | page background behind cards |
| `surface` | `#FFFFFF` | cards and sheets |
| `border` | `#D9DEDF` | thin card and button outlines |
| `textPrimary` | `#16211F` | main text |
| `textMuted` | `#5F6B6A` | hints, captions, helper text |
| `danger` | `#C62828` | SOS tab, errors, the I AM DEAF badge |
| `success` | `#2E7D32` | "Saved" confirmations |
| `warning` | `#F9A825` | "No sign detected" on camera screens |
| `phrasePolice` | `#1565C0` | Police quick phrases, siren alert |
| `phraseFood` | `#EF6C00` | Food quick phrases, knocking alert |
| `phraseTravel` | `#6A1B9A` | Travel quick phrases, baby-crying alert |

`AppTheme.buildLightTheme()` builds the only `ThemeData`:
`useMaterial3: true`, a `ColorScheme.fromSeed(seedColor: primary)` with `primary`,
`surface` and `error` overridden, a `TextTheme` recoloured to `textPrimary`,
`scaffoldBackgroundColor: background`, a `NavigationBarThemeData`
(`height: 72`, `elevation: 2`, `indicatorColor: primaryLight`) and a shared
`InputDecorationTheme` with 12px rounded borders. **There is no dark theme and no
`ThemeMode` wiring** — the app is light-only, as Phase 0 specified.

### Motion tokens

`lib/theme/app_motion.dart` does for animation what `app_colors.dart` does for colour:
no screen writes a raw `Duration`.

| Token | Value | Used for |
| --- | --- | --- |
| `AppMotion.fast` | 150 ms | a chip or card changing colour under the finger |
| `AppMotion.normal` | 220 ms | a card growing, a badge changing, text swapping |
| `AppMotion.slow` | 320 ms | a whole panel appearing; the SOS 180° turn |
| `AppMotion.counter` | 650 ms | a number counting up on the Progress tab |
| `AppMotion.enter` | `Curves.easeOut` | something arriving on screen |
| `AppMotion.move` | `Curves.easeInOut` | a value moving between two states |
| `AppMotion.signHeroTag(id)` | `'sign-image-<id>'` | pairs a Dictionary grid card with its detail page |

---

## 8. Design Rules (Evaluation-Ready Dart)

These are the standing rules for every file in `lib/`:

1. **Plain Flutter state only** — `StatefulWidget` + `setState()` + singleton Dart
   stores. No state-management package, ever. An evaluator must be able to follow the
   data flow without learning a framework.
2. **Every file opens with a short header comment** saying what the file is for and
   what is mocked. This is honoured across all 73 files today.
3. **`build()` stays short** and delegates to small private `_buildXxx()` helpers.
   `profile_screen.dart` (706 lines) is the current outer bound of that style.
4. **Explicit types over `var`**, and plain `for` loops over heavy functional chains,
   so the code reads like a lecture example. `ProgressStore.weakestSignIds()` uses an
   intentional selection sort and says so in a comment, because the list never exceeds
   the 46 dictionary signs.
5. **Colors come from `AppColors`, never from a literal.**
6. **Every `Timer` and controller is cancelled in `dispose()`.** Four screens own
   `Timer`s — `fingerspell_screen`, `alert_overlay_screen`, `sign_detail_screen`,
   `call_screen` — and `test/disposal_test.dart` exists specifically to guard this.
7. **Mocked features say so on screen.** A `TagPill(text: 'Preview')`, a muted caption,
   or a snackbar — never a fake-but-convincing result. The Alerts meter holds a flat
   `restingSoundLevels` of 0.05 rather than animating a fake waveform, precisely so it
   does not pretend to hear anything.
8. **Built-in Flutter animations for microinteractions**, with every length and curve
   read from `AppMotion`. No animation package is used. As of Phase 1 this rule is
   **implemented**:
   - `AnimatedContainer` + `AnimatedDefaultTextStyle` — `SignCard` easing between white
     and dark teal; `StatusBadge` pill and dot easing to a new colour.
   - `AnimatedSwitcher` — the Translate prediction pill (fade + scale, keyed by letter)
     and the SOS canvas swapping between its hint and a real message.
   - `AnimatedRotation` — the SOS 180° flip, so the stranger being handed the phone can
     see the text turn towards them.
   - `TweenAnimationBuilder` — the three Progress-tab figures counting up from zero, and
     the `SoundMeter` bars sliding between level lists via a custom `Tween<List<double>>`.
   - `Hero` — the sign image flying from the Dictionary grid card to the detail page,
     paired by `AppMotion.signHeroTag(sign.id)`.
   - Material 3 `ChoiceChip` already animates its own selection, so the Dictionary and
     SOS filter chips were left alone rather than wrapped in redundant animation.
9. **Confirmations are felt, not just seen.** `data/tap_feedback.dart` exposes
   `tapFeedback()` (`selectionClick`, for choosing a tab, a letter, a favorite) and
   `confirmFeedback()` (`lightImpact`, for a saved profile, a kept phrase, a sent
   message). A deaf user does not hear the click a hearing user gets from their phone,
   so touch is the channel that confirms the tap landed. Wired into 8 call sites.
10. **Anything drawn on a canvas gets a `Semantics` label.** Flutter derives semantics
   from `Text` and `IconButton` tooltips automatically, which already covers the
   buttons, so the only widgets that needed explicit labels are the two with no text of
   their own: `SoundMeter` (announces "quiet / soft / loud / very loud") and
   `SignPlaceholderImage` (announces "Sign for A, picture coming soon" as one phrase and
   `excludeSemantics` on the decorative icon, letter and caption inside, which would
   otherwise be read as three separate pieces of noise).

---

## 9. Six Tabs + Profile — What Each One Does Today

| # | Tab | Built | Real vs. mocked |
| --- | --- | --- | --- |
| 0 | **Connect** | Auth gate, login (with Server address), register, connection strip, contacts + call-history tabs, chat with ticks, call screen | **Real since Phase 4:** accounts, contacts, presence and chat run on the ASL Coms server, with delivery ticks, live incoming messages, an offline outbox and automatic reconnect. **Real since Phase 5:** WebRTC voice and video calls with an incoming-call screen over any tab, and live captions both ways (speech to text from the speaker, signs read from the call camera). |
| 1 | **Translate** | Live camera, prediction card, demo letter strip (fallback), word suggestions, situation phrases, message canvas, share-to-chat, large-text view | **Real since Phase 2:** the on-device model reads fingerspelling, committed letters / space / delete type into the message, Flip camera, Speak (TTS) and the reply mic (STT). Words mode is still "(soon)". |
| 2 | **Learn** | Lessons tab, `PageView` lesson walkthrough, quiz tab, result screen, progress tab, camera practice | Quizzes, scoring, mistake tracking and weakest-sign ranking are **fully real**. Camera practice **checks the user's sign with the live model** (Phase 2). |
| 3 | **Dictionary** | 3-column grid, search + category + hands filters, favorites chip, detail page with replay, side-by-side compare, Find by Camera | Search, filtering, favorites and compare are **fully real**; Find by Camera opens the sign it recognises (Phase 2). Since Phase 6 every sign has real handshape notes and steps (`sign_content.dart`), the 26 letters show real photos, words replay their three steps, and Compare says how to tell look-alikes apart. |
| 4 | **SOS** | Speak (real TTS since Phase 2), I AM DEAF badge, auto-scaled message canvas, animated 180° flip, fingerspell slideshow, 6 colour-coded phrase categories, emergency sheet, **Emergency button pinned to the bottom** | Phrases, badge, flip and the timed fingerspelling slideshow are **fully real**, and saved phrases now survive a restart. "Call 1122 (Rescue)" and "Call 15 (Police)" open the dialler and "Text <contact>" opens the SMS app with the message filled in (Phase 4). |
| 5 | **Alerts** | Listening toggle, level meter, 6 category switches, vibration/flash sliders, test alert, 50-entry log | **Fully real since Phase 3:** the microphone is scored by YAMNet; a detected sound opens the flashing alert over any tab, with real vibration strength and an optional blinking torch; live meter; settings (now including Flashlight) and the log persist. Only while the app is open. |
| — | **Profile** | Name, hearing status, badge text, emergency contact, speech language + rate, developer mode, About card with Group 18 | Form, validation **and saving** are fully real — the profile now survives a restart. |

### Mock inventory (exact strings in the code)

Removed in Phase 2: the three camera placeholders, all three
`'Speaking aloud is coming soon'`, `'Speech to text is coming soon'` and the Translate
`'Camera is coming soon'`. Removed in Phase 4: calling, texting, the sample contacts and
the Preview note. Removed in Phase 5: the call's `'Camera is coming soon'`,
`sampleCaption` and the simulated connection. Removed in Phase 6: the comparison notes,
`'Image coming soon'`, `placeholderNotes` / `placeholderSteps` and the quick-help
fallback. **The only "soon" left is the honest `Words (soon)` chip** on Translate: the
model reads letters only.

---

## 10. Target Backend & ML Plan

This is the contract for Phases 1–5. 10.1 (Phase 1), 10.2 and 10.3 (Phase 2), 10.4
(Phase 3), 10.5 (Phase 4) and 10.6 (Phase 5) are all built.

### 10.1 Local persistence — `shared_preferences` ✅ **done in Phase 1**

See §6 "The seven stores" and "Storage layer" above for how it was built. Shapes:

| Store | Key | Shape |
| --- | --- | --- |
| `ProfileStore` | `profile` | JSON object |
| `AuthStore` | `auth` | JSON object (user id, email, name, hearing status, token, server address) |
| `FavoritesStore` | `favorites` | `List<String>` of sign ids |
| `PhraseStore` | `saved_phrases` | `List<String>` |
| `ProgressStore` | `quiz_attempts`, `sign_mistakes` | JSON array / JSON map |
| `AlertStore` | `alert_settings`, `sound_log` | JSON object / JSON array (≤50) |
| `ChatStore` | `contacts`, `messages`, `call_records`, `chat_owner` | JSON copy of the server's data, plus the outbox |

### 10.2 On-device ML — sign recognition ✅ **done in Phase 2**

```
camera frame (YUV420 / BGRA, sideways)
  → convertFrameToModelInput   centre 80% square, rotate by sensorOrientation,
                               mirror the front camera, 2×2 average → 160×160 RGB 0–255
  → SignClassifier.classify     IsolateInterpreter, ~18 ms on a laptop CPU
  → PredictionSmoother.add      4 agreeing frames ≥ 0.85 → commit; lock until the hand changes
  → screen.onCommitted(label)   letter / 'space' / 'del'
```

- **Model:** MobileNetV2, **28 classes** (A–Z, `del`, `space`), MIT-licensed, see §3.
  No openly licensed 29-class `.tflite` was found, so there is no `nothing` class; a guess
  below the confidence floor plays that part. The class count comes from
  `asl_labels.txt` and the input size from the model, so a 29-class model can replace it
  without code changes.
- **Measured:** 223/224 dataset photos correct as RGB, and 223/224 again after being
  turned into simulated front-camera YUV frames and sent through the converter. Most of
  those photos are training images, so expect less on a real phone.
- **`SignCameraView`** is the only widget that touches the camera. It runs ~7 frames/s,
  drops frames while one is being classified, and switches off when the app is in the
  background, its tab is hidden (`TickerMode`), or a pushed page covers it
  (`ModalRoute.isCurrent`). It shows Allow / Open settings after a refusal and a calm
  "camera not available" box on devices without a camera.
- **Surfaces:** Translate (types the message), Learn → Camera Practice (right/wrong
  against the target letter), Dictionary → Find by Camera (opens the sign's page).
- **Words mode stays "(soon)"** — the model is fingerspelling-only.
- The user still confirms before anything is spoken or shared (Speak / Share / Save).
- `developerMode` shows label · confidence · latency on the preview.

### 10.3 Speech ✅ **done in Phase 2**

- **`TextToSpeechService`** (`flutter_tts`) reads `speechLanguage` (`en-US` / `ur-PK`)
  and `speechRate` (0.25–1.0) from `ProfileStore` on every Speak. Used by Translate,
  SOS and Chat → Read aloud.
- **`SpeechToTextService`** (`speech_to_text`) fills the Translate reply box live
  (partial results, 3 s pause, 30 s limit, locale from the profile). Phase 5 reuses it for
  call captions.
- If the phone has no voice or recogniser for the language, the screen says
  "… is not available on this phone" and does not crash.

### 10.4 Environmental sound alerts — YAMNet ✅ **done in Phase 3**

```
record: 16 kHz mono PCM16, auto-gain / echo cancel / noise suppression off
  → pcm16ToSamples + meterLevel        (live 20-bar meter, ~12 updates/s)
  → 0.975 s windows every 0.5 s        (15,600 samples, hop 8,000)
  → YamnetClassifier.score             (isolate, 521 AudioSet scores)
  → SoundEventDetector.add             (rules below, 15 s cool-down, enabled only)
  → HomeShell → AlertOverlayScreen(isTest: false) over any tab
```

| Category | AudioSet names | Threshold | Windows in a row |
| --- | --- | --- | --- |
| smoke | Smoke detector, smoke alarm · Fire alarm | 0.30 | 2 |
| siren | Siren · Civil defense siren · Police car / Ambulance / Fire engine (siren) · Emergency vehicle | 0.30 | 2 |
| doorbell | Doorbell · Ding-dong | 0.35 | 1 |
| knocking | Knock | 0.40 | 1 |
| baby | Baby cry, infant cry | 0.35 | 2 |
| shouting | Shout · Yell · Screaming · Children shouting · Bellow | 0.40 | 2 |

- These thresholds are first guesses that still need tuning on a phone with real
  recordings. Developer mode shows "Hearing: <loudest AudioSet name> <score>" on the
  Alerts page for exactly that.
- `AlertFeedbackService`: amplitude = 1 + strength × 254 on phones with amplitude
  control, otherwise a buzz of 80–400 ms (never longer than 80% of the beat);
  `HapticFeedback` as the fallback. The torch follows the flash colour when
  `flashlightOn` is set, and is always switched off when the alert closes.
- Listening runs **only while the app is open**: the microphone closes when the app goes
  to the background and reopens when it returns. Background listening would need an
  Android foreground service of type `microphone`, which is out of scope.
- Speech to text and the sound alerts share the microphone: `SpeechToTextService` calls
  `suspend()` / `resume()`.
- Needs `RECORD_AUDIO`, `VIBRATE` and `FLASHLIGHT`, all declared since Phase 1.

### 10.5 Real-time backend — WebSockets ✅ **done in Phase 4**

```
app: ConnectService ──► SocketService ──► WebSocketTransport ══ ws://<laptop>:8080/ws ══► server/
                  ◄── events stream ◄──                                                   AslComsServer
                                                                                          → ChatHub
                                                                                          → HubDatabase (data/db.json)
```

- **Server** (`server/`, plain Dart + `crypto`): register / login / resume / logout,
  `sync`, mutual `addContact`, `send` with delivery receipts (immediately to an online
  recipient, otherwise on their next sync), presence pushes, and a `signal` relay for
  Phase 5. PBKDF2-HMAC-SHA256 password hashes with a random salt, random tokens, input
  validation, a 256 KB frame limit, and JSON-file persistence. Protocol table in
  `server/README.md`.
- **App**: `SocketService` (request/reply by id, 10 s timeout, reconnect after
  1-2-4-8-15-30 s, Retry) and `ConnectService` (resume → sync → send the outbox on every
  connect; events → `ChatStore`). Screens stay `setState()` on top of
  `ChatStore.changes` and `SocketService.status`, so no state-management package was
  added.
- **Server address**: typed on the sign-in page and saved. The default is
  `--dart-define=ASL_SERVER=…`, or `ws://10.0.2.2:8080/ws` for the emulator.
- **SOS**: `PhoneActions` opens `tel:1122`, `tel:15` and `sms:<contact>?body=…` in the
  phone's own apps. The user confirms there, so neither `CALL_PHONE` nor `SEND_SMS`
  is needed.
- **Security note**: `ws://` is plain text, fine on a home or lab Wi-Fi only. Use
  `wss://` behind TLS before going online. The app already accepts `wss://` addresses.

### 10.6 Calls — WebRTC with bidirectional live subtitles ✅ **done in Phase 5**

- **`CallService`** runs one call at a time over the Phase 4 relay: `offer` → `answer`
  → `ice` both ways (queued until the offer or answer is applied), plus `decline`,
  `busy`, `hangup` and `caption`. It handles a 30 s ring timeout, reports every end
  reason in words, counts connected seconds, saves a `CallRecord` on both phones, and
  posts the transcript summary from the caller only.
- **`CallMedia`** hides `flutter_webrtc` (getUserMedia, peer connection, renderers,
  mute, camera, flip, `captureFrame`). The tests use `FakeCallMedia`.
- **Captions, both ways at once:**
  - *speech → text*: `CallVoiceCaptioner` runs speech to text on the **speaker's** phone
    and sends each sentence as it grows (same id, then `final`). It restarts after
    Android's pause cut-off.
  - *signs → text*: `CallSignReader` takes ~3 pictures a second from the **call's own
    camera track** (the camera plugin can't open a camera WebRTC already holds),
    decodes them with `dart:ui`, and runs the Phase 2 model and smoother. The letters
    fill the draft, and **Confirm & Share** sends it. 106/112 on real photos through
    this path.
- **Incoming calls** ring over any tab (`IncomingCallScreen`): a pulsing ring and a buzz
  every second at the Alerts vibration strength, instead of a sound.
- **Microphone sharing**: calls and speech to text borrow the microphone from the sound
  alerts with reference-counted `suspend()` / `resume()`.
- **Networks**: STUN only by default; a TURN relay can be passed with
  `--dart-define=ASL_TURN_URL=… ASL_TURN_USER=… ASL_TURN_PASS=…` for strict mobile
  networks.

---

## 11. Known Gaps After Phase 6

Phase 1 closed the configuration, persistence and polish gaps. What is left is the
real-integration work of Phases 2–6, plus a short tail of housekeeping.

### Closed in Phase 1

1. ~~`minSdk` not pinned; wrong `android:label`; zero permissions~~ → `minSdk 24`,
   `ASL Coms`, five permissions and the `tel:`/`sms:` queries, all verified in the
   merged manifest.
2. ~~Nothing persists~~ → all seven stores persist; 24 round-trip tests.
3. ~~No animations anywhere~~ → `AppMotion` tokens plus `AnimatedContainer`,
   `AnimatedSwitcher`, `AnimatedRotation`, `AnimatedDefaultTextStyle`,
   `TweenAnimationBuilder` and `Hero`.
4. ~~App opens on Dictionary, docs say Translate~~ → opens on Translate (index 1).
5. ~~Tabs rebuild from scratch~~ → kept alive behind `Offstage` + `TickerMode`, proven
   by a test.
6. ~~Zero `Semantics`~~ → labels on the two canvas-drawn widgets; everything else was
   already covered by `Text` and tooltips.
7. ~~"Flip 180°" and "Emergency" below the fold at 320×568~~ → Emergency pinned outside
   the scroll area; the other controls reached with `ensureVisible`. No tap warnings left.

### Closed in Phase 2

8. ~~No camera, ML or speech~~ → live sign recognition on three screens, TTS on three
   screens, STT on Translate. 24 new or rewritten tests, including one that runs the real
   model.
9. ~~No bundled assets~~ → `assets/models/` with the model, labels and licence.

### Closed in Phase 3

10. ~~Nothing touches the microphone; flat meter; disabled Flashlight~~ → YAMNet sound
    alerts on every tab, live meter, real vibration strength, working torch. 21 new or
    rewritten tests, including the real YAMNet hearing a synthetic smoke alarm.

### Closed in Phase 4

11. ~~Any email and password accepted; sample contacts; messages only on this phone;
    SOS snackbar stubs~~ → real accounts, contacts, presence and chat on the ASL Coms
    server with delivery ticks and an offline outbox; SOS opens the dialler and the SMS
    app. 17 server tests, 24 new or rewritten app tests, including a real-WebSocket run.

### Closed in Phase 5

12. ~~Simulated calls with a hard-coded caption~~ → WebRTC voice and video calls,
    incoming calls over any tab, live captions both ways, real mute, camera and flip,
    and a transcript in the chat. 25 new or rewritten tests, including the real model
    on decoded call pictures.

### Closed in Phase 6

13. ~~Placeholder notes, steps and pictures; comparison "coming soon"; README stub; no
    LECTURE_MAP; debug-signed releases; no iOS permission flags~~ → real content for
    all 46 signs and photos for A–Z, compare notes, README with screenshots,
    `LECTURE_MAP.md`, `DEVICE_TESTING.md`, release signing from `key.properties`,
    `ios/Podfile` with the permission_handler flags. An incoming-call overflow at large
    text was found and fixed.

### Still open

1. **The real-device pass** — no phone was connected while building. Everything that
   needs one is in [`DEVICE_TESTING.md`](DEVICE_TESTING.md): camera orientation, sign
   recognition quality, the smoother and sound thresholds, a two-phone chat, and a
   two-phone call (same Wi-Fi, then across networks). iOS was configured but never
   built.
2. **Speech to text during a call** depends on the phone letting WebRTC and the speech
   recogniser share the microphone. Some Android phones give it to only one. Typing in
   the in-call chat is the fallback.
3. Sound alerts only work while the app is open (no foreground service).
4. The 20 word signs have written steps but no photos or video.
5. **Light theme only; no dark mode** — deliberately out of scope, matching Phase 0's
   single light palette.
6. The release keystore lives only on the laptop that made it. Back it up, or a
   published app can never be updated.
7. **Words mode** stays "(soon)": it would need a different, word-level model.
8. Calls and alerts only reach a phone that has the app open: there are no push
   notifications and no background service.
9. `ChatStore` still writes its whole copy to `shared_preferences` on every change.
   That's fine for a class project's chat sizes; with thousands of messages, a
   database such as `sqflite` would be the next step.
10. The server is plain `ws://` and keeps its data in one JSON file. That is right for a
    lab demo; it needs TLS and a real database before public use.
