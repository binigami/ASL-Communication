# ASL Coms — Development Progress Tracker

**Current state:** Phases 0–6 done in code. Every feature is real, every sign has real
notes and steps, the 26 letters have photos, and the README, lecture map, release
signing and device checklist are in place. **One thing is left: the real-device pass in
[`DEVICE_TESTING.md`](DEVICE_TESTING.md)** — it needs two Android phones, and none was
connected while building.
**Last updated:** Phase 6 complete (except the device pass), 2026-12-26
**Toolchain:** Flutter 3.47.5 stable · Dart 3.13.4

| Gate | Result |
| --- | --- |
| `flutter analyze` | **No issues found!** — exit 0 |
| `flutter test` | **All tests passed!** — 284 tests — exit 0 |
| `cd server && dart test` | **All tests passed!** — 17 tests — exit 0 |
| `flutter build apk --debug` | **✓ Built app-debug.apk** (both models + LiteRT native libs inside) |
| `flutter build apk --release --split-per-abi` | **✓ Built**, R8-shrunk, signed with the release key (`CN=ASL Coms, OU=Group 18`); arm64 APK 55.9 MB |
| `lib/` | 100 Dart files · 19,568 lines |
| `test/` | 23 test files + 5 helpers · 7,098 lines |
| `server/` | 7 Dart files · 1,223 lines (its own package) |
| Third-party packages (app) | **12** — `shared_preferences`, `camera`, `flutter_litert`, `flutter_tts`, `speech_to_text`, `permission_handler`, `record`, `vibration`, `torch_light`, `web_socket_channel`, `url_launcher`, `flutter_webrtc` |
| Real-device run | **Not yet** — no phone was connected; the full script is [`DEVICE_TESTING.md`](DEVICE_TESTING.md) |

---

## Phase Checklist

- [x] **Phase 0** — Flutter project, Git, GitHub remote, `context.md` + `progress.md`
- [x] **Phase 1 (Frontend)** — All 6 tabs + Profile, theme, 14 reusable widgets, 7 stores, 162 tests
- [x] **Phase 1 (Wiring)** — Android config + real `shared_preferences` persistence + UI/microinteraction polish
- [x] **Phase 2** — Live Camera + ASL TFLite (`flutter_litert`) + TTS/STT on Translate, Camera Practice, Find by Camera
- [x] **Phase 3** — Real environmental sound alerts (YAMNet `.tflite` + mic stream + vibration + torch + overlay)
- [x] **Phase 4** — Real-time backend (WebSockets for auth/contacts/chat + SOS `tel:`/`sms:` actions)
- [x] **Phase 5** — Real WebRTC voice & video calls with live sign-to-text subtitles and speech-to-text captions
- [x] **Phase 6** — Final cleanup, `README.md`, `LECTURE_MAP.md`, release signing — **real-device pass still to do** ([`DEVICE_TESTING.md`](DEVICE_TESTING.md))

---

## ✅ DONE — Complete Frontend + Test Suite

Everything below is built, routed, analyzer-clean and covered by passing tests.

### Foundation

- `main.dart` → `AslComsApp` (`MaterialApp`, title `ASL Coms`, debug banner off) → `HomeShell`.
- `AppColors` — 16 named tokens; no screen contains a raw hex value.
- `AppTheme.buildLightTheme()` — Material 3, seeded `ColorScheme`, recoloured `TextTheme`,
  `NavigationBarThemeData` (height 72), shared `InputDecorationTheme` with 12px borders.
- `HomeShell` — 6-tab Material 3 `NavigationBar`, SOS destination permanently red,
  `TabNavigator` callback installed in `initState()` and cleared in `dispose()`.
- **14 reusable widgets**: `AppCard`, `AslHeader` (gradient header + quick help + Profile
  entry), `ContactPickerSheet`, `DashedBox` (`CustomPainter`), `MessageBubble`,
  `OutlinedActionButton`, `PhraseButton`, `PrimaryButton`, `SectionLabel`, `SignCard`,
  `SignPlaceholderImage`, `SoundMeter`, `StatusBadge`, `TagPill`.
- **7 models**: `Sign`, `Contact`, `ChatMessage`, `CallRecord`, `QuizQuestion`,
  `SoundEvent`, `UserProfile`.
- **7 singleton stores**: `AuthStore`, `ProfileStore`, `ChatStore`, `FavoritesStore`,
  `PhraseStore`, `ProgressStore`, `AlertStore` — each with `clearAll()` for test isolation.
- **Static catalogues**: 46 signs (26 letters + 20 words), 8 compare presets,
  6 sound categories, 6 phrase categories / 30 built-in phrases, ~150 common words,
  quick-help text for all 7 page keys, Group 18 team data.

### Tab 0 — Connect

Auth gate, login and register forms with validation, contacts + call-history tabs,
chat screen with text / ASL-card / call-summary message types, call screen with a live
`Timer`, caption card, mute & video toggles, in-call chat and transcript.

### Tab 1 — Translate

Letter strip, prediction card, **working** word suggester over ~150 words, situation
phrase sets, auto-scaling message canvas, save-to-phrases, share-to-chat via contact
picker, full-screen large-text view, typed-reply card with "Show in ASL".

### Tab 2 — Learn

`TabController` host with Lessons / Quiz / Progress tabs, `PageView` lesson walkthrough,
**fully working** multiple-choice and reverse quizzes via `quiz_builder.dart`, result
screen, and a progress tab computing best score, average accuracy and weakest signs.

### Tab 3 — Dictionary

3-column responsive grid, live search, category chips (All / Alphabet / Words /
Favorites), one/two-handed dropdown filter, detail page with step replay `Timer`,
favorites toggle, and side-by-side compare with 8 look-alike presets.

### Tab 4 — SOS

High-contrast I AM DEAF badge driven by `ProfileStore.badgeText`, auto-scaled message
canvas, 180° flip for the person opposite, timed ASL fingerspelling slideshow,
6 colour-coded quick-phrase categories, and the emergency bottom sheet.

### Tab 5 — Alerts

Listening toggle, level meter, 6 category switches, vibration-strength and flash-speed
sliders with word labels, screen-flash switch, test-alert picker, 50-entry capped log
with clear-confirmation dialog, and a **fully working** `AlertOverlayScreen` that flashes
at `flashInterval(flashSpeed)` and buzzes through real `HapticFeedback`.

### Profile

Name, hearing status, badge text, emergency contact name + phone, speech language
(en-US / ur-PK), speech-rate slider (0.25–1.0), developer-mode switch, reset-progress
action, and the Group 18 About card. 706 lines — the largest file in the project.

### Tests — 162 passing

`app_smoke_test` · `layout_test` (parameterised across 320×568, 360×800, 412×915) ·
`connect_screen_test` · `learn_screen_test` · `sos_screen_test` ·
`live_translator_screen_test` · `sound_alerts_screen_test` · `call_screen_test` ·
`quiz_builder_test` · `profile_screen_test` · `disposal_test` (guards every `Timer`
cancellation) · `sign_filter_test` · `word_suggester_test` · `test_helpers`.

---

## ✅ DONE — Phase 1 Wiring

### 1a. Android configuration

- [x] `minSdk = 24` pinned in `android/app/build.gradle.kts` (replaces
      `flutter.minSdkVersion`), required by `flutter_webrtc` and the TFLite runtime.
- [x] `android:label="ASL Coms"` (was `asl_coms`).
- [x] Five permissions declared: `CAMERA`, `RECORD_AUDIO`, `INTERNET`, `VIBRATE`,
      `FLASHLIGHT` — plus camera / front-camera / microphone as
      `<uses-feature android:required="false">` so a phone missing one can still install.
- [x] `<queries>` entries for `DIAL` (`tel:`), `VIEW` (`sms:`) and `SENDTO` (`smsto:`),
      which Android 11+ needs before Phase 4 can hand a number to the dialler.
- [x] `flutter build apk --debug` succeeds, and the **merged manifest** confirms
      `label="ASL Coms"`, `minSdkVersion="24"`, `targetSdkVersion="36"` and all five
      permissions.
- Deliberately deferred: `MODIFY_AUDIO_SETTINGS` and `ACCESS_NETWORK_STATE` wait for
  Phase 5, so the app never asks for a permission it does not use.

### 1b. Real `shared_preferences` persistence

- [x] `shared_preferences: ^2.3.2` added (resolves to 2.5.6) — the first third-party
      dependency in the project.
- [x] `toJson` / `fromJson` on the six models that are actually persisted:
      `UserProfile`, `Contact`, `ChatMessage`, `CallRecord`, `SoundEvent`, `QuizAttempt`.
      `Sign` and `QuizQuestion` were **deliberately skipped** — `Sign` is static
      catalogue data referenced by id, and a `QuizQuestion` is generated per quiz, so
      serialising them would be dead code.
- [x] `data/storage_service.dart` — the only file that imports `shared_preferences`.
      Owns one instance, the `StorageKeys` list, and typed helpers. Safe to use before
      `init()`: reads fall back, writes no-op.
- [x] `data/app_storage.dart` — `loadAllStores()` / `saveAllStores()`.
- [x] `data/json_read.dart` — defensive field readers, so a missing key or a field whose
      type changed falls back instead of throwing.
- [x] `main()` is now async: `ensureInitialized()` → `await loadAllStores()` → `runApp`,
      so the first frame already shows the user's own data.
- [x] All seven stores persist. Write-through rule: a mutator updates memory and starts
      the save with `unawaited(save())`, which kept **every existing call site and all
      162 original tests working unchanged**.
- [x] `isListening` is deliberately never saved — the microphone must be restarted by
      hand, so remembering "on" would be a lie.
- [x] `clearAll()` now resets memory only; the user-facing resets
      (`resetToDefaults`, `resetProgress`, `clearLog`, `signOut`) clear the phone too.
      Learn → Progress → "Reset progress" was rewired to `resetProgress()` so the
      numbers do not come back after a restart.
- [x] A fresh install still opens on the sample storyboard: an unwritten key leaves
      `ChatStore`'s four contacts and Sara's two messages in place.
- [x] `test_helpers` gained `useMockStorage()`, `clearAllStoresInMemory()` and
      `restartAppStores()`.
- [x] **`test/persistence_test.dart` — 24 new save → restart → read-back tests**, including
      the 50-entry log cap, damaged-JSON fallback, and writing before `init()`.

### 1c. UI & microinteraction polish

- [x] **Animations added**, all reading lengths and curves from the new
      `lib/theme/app_motion.dart` (4 durations, 2 curves, the Hero-tag builder):
      - `AnimatedContainer` + `AnimatedDefaultTextStyle` — `SignCard` selection,
        `StatusBadge` pill and dot.
      - `AnimatedSwitcher` — Translate prediction pill (fade + scale, keyed by letter),
        SOS canvas swapping hint ↔ message.
      - `AnimatedRotation` — the SOS 180° flip now turns instead of snapping.
      - `TweenAnimationBuilder` — the three Progress figures counting up, and the
        `SoundMeter` bars sliding between level lists via a custom `Tween<List<double>>`
        (which is what will stop a live microphone stream making the bars jitter in Phase 3).
      - `Hero` — the sign image flies from the Dictionary grid card to the detail page.
      - Material 3 `ChoiceChip` already animates its own selection, so the filter chips
        were left alone rather than wrapped in redundant animation.
- [x] **Landing tab is Translate** (index 1, named `translateTabIndex`), matching Phase 0.
      Two smoke tests updated.
- [x] **Tabs keep their state** — built on first visit, then kept alive behind
      `Offstage` + `TickerMode`. `Offstage` was chosen over `IndexedStack` because
      `IndexedStack` keeps hidden pages laid out and painted at zero opacity *and* leaves
      them visible to test finders. New test: "a tab keeps its state while another tab is open".
- [x] **`Semantics` where it was actually missing** — `SoundMeter` (announces
      quiet/soft/loud/very loud) and `SignPlaceholderImage` (one phrase, with
      `excludeSemantics` over the decorative icon/letter/caption). The buttons already
      had labels via `Text` and `IconButton` tooltips, so they needed nothing.
- [x] **320×568 reachability fixed.** The Emergency button was moved out of the scrolling
      column into a pinned bottom bar — an emergency control has to be one tap away at
      every screen size and scroll position. The three ordinary mid-page controls are now
      reached with `tester.ensureVisible()`. **Zero tap warnings remain.**
- [x] **Haptics on confirmations** — `data/tap_feedback.dart` with `tapFeedback()` and
      `confirmFeedback()`, wired into 8 sites: tab switches, accepting a letter, toggling
      a favorite, saving a profile, saving a phrase (×2), sending a chat message, sharing
      a sign card.
- [x] Dark theme **not** added — Phase 0 specifies a single light palette.
- [x] `flutter analyze` clean and `flutter test` green after every step.

---

## ✅ DONE — Phase 2: Live Camera + Sign Model + Speech

### 2a. The model

- [x] **Model:** `assets/models/asl_fingerspelling_mobilenet_v2.tflite` (9 MB), taken from
      the MIT-licensed [priyanka-maz/sign-language-detection](https://github.com/priyanka-maz/sign-language-detection)
      (`models/model_mobilenet_v2.tflite`). Licence and source: `assets/models/LICENSE_model.txt`.
- [x] **It has 28 classes, not 29:** A–Z, `del`, `space`. There is **no `nothing` class**.
      No openly licensed 29-class MobileNetV2 `.tflite` was found. A guess below the
      confidence floor plays the part of `nothing`. The code reads the class count from
      `asl_labels.txt` and the input size from the model, so a 29-class model can be
      dropped in later without code changes.
- [x] **Verified on the computer** (the desktop LiteRT runtime): input `1×160×160×3`
      float32 RGB 0–255 (the model rescales itself), output `1×28` softmax, ~18 ms.
      224 dataset photos: **223/224 correct as RGB**. As BGR, the way the original
      project fed it, it got 208/224, so we use RGB.
- [x] **Whole Android path verified:** the same photos turned into front-camera YUV 4:2:0
      frames (sideways by 270° and mirrored), then through the converter and the model:
      **223/224**. Note: most of these photos are training images, so real-world accuracy
      will be lower.

### 2b. New code

- [x] `services/sign_classifier.dart` — loads model + labels once and runs inference
      on a background isolate (`IsolateInterpreter`); turns logits into softmax if needed.
- [x] `services/camera_frame_converter.dart` — plain Dart: crops the centre 80% square,
      rotates by `sensorOrientation`, mirrors the front camera, converts YUV420 / NV21 /
      BGRA to RGB and averages 2×2 samples per output pixel.
- [x] `services/prediction_smoother.dart` — 4 agreeing frames ≥ 0.85 confidence commit a
      label. The label then stays locked until the hand changes, so holding a letter types
      it once. Relax your hand between two letters to spell a double letter (the LL in HELLO).
- [x] `services/text_to_speech_service.dart` — `flutter_tts` with `speechLanguage` and
      `speechRate` from `ProfileStore`.
- [x] `services/speech_to_text_service.dart` — `speech_to_text` with live partial results,
      3 s pause / 30 s limit, locale taken from the profile.
- [x] `widgets/sign_camera_view.dart` — one shared camera box: permission prompt (Allow /
      Open settings), preview with a guide square matching the crop, ~7 frames/s, a
      "Seeing K — hold still" strip with a progress bar for the commit, a developer overlay
      (label · confidence · latency) when `developerMode` is on, and a calm
      "camera not available" state. It **switches itself off** when the app goes to the
      background, when its tab is hidden (`TickerMode`) and when a pushed page covers it
      (`ModalRoute.isCurrent`).

### 2c. Screens

- [x] **Translate** — live camera behind Start / Pause, Flip camera works, and committed
      letters / `space` / `del` type into the message. The word suggester, Undo and the
      confirm-before-speak/share step are unchanged. Speak talks. The reply mic fills the
      reply box live and shows a red stop icon while it listens. The demo strip stays as
      the fallback for phones without a camera. **Words mode is still "(soon)"**.
- [x] **Learn → Camera Practice** — Turn camera on/off, a "Correct! That is K." /
      "That looks like X. Try K again." check with haptics, and a session counter.
- [x] **Dictionary → Find by Camera** — the camera starts on open; a committed letter opens
      its sign page; "Open K again"; Flip camera.
- [x] **Chat → Read aloud** and **SOS → Speak** really speak.
- [x] All five Phase 2 "coming soon" strings are gone.

### 2d. Platform config

- [x] `pubspec.yaml`: the five packages plus an `assets: - assets/models/` block.
- [x] Android: `compileSdk = 37` (permission_handler_android 14 requires it; minSdk 24
      and targetSdk are unchanged); `<queries>` for `TTS_SERVICE` and `RecognitionService`;
      the camera plugin's storage permissions removed with `tools:node="remove"` (we never
      save pictures). Merged manifest: `CAMERA, RECORD_AUDIO, INTERNET, VIBRATE,
      FLASHLIGHT` plus `ACCESS_NETWORK_STATE` (media3) and `DUMP` (androidx, ignored for
      normal apps).
- [x] iOS: `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`,
      `NSSpeechRecognitionUsageDescription` in `Info.plist`.

### 2e. Tests — 211 passing (+24)

- [x] `test/flutter_test_config.dart` + `test/platform_fakes.dart` fake the permission,
      TTS and speech channels before every test (otherwise a plugin call never answers
      under the test clock), and record what was spoken.
- [x] New: `prediction_smoother_test` (8), `camera_frame_converter_test` (7),
      `speech_services_test` (5), `sign_classifier_test` (runs the **real** model).
- [x] Updated: the Translate, Chat, SOS and Camera Practice tests now check real
      behaviour (spoken text and language, permission states, mic fallback) instead of
      "coming soon".

### 2f. Still to check on a real phone (no device was available)

- [ ] Run on an Android phone: front/back preview orientation, the guide square and
      recognition quality in normal lighting.
- [ ] Tune `requiredFrames` (4) and `minimumConfidence` (0.85) from real use.
- [ ] Confirm an Urdu (`ur-PK`) voice and recogniser exist on the test phone. Many phones
      do not ship one, and then the app shows the "not available" message.
- [ ] iOS: create the Podfile and add the `PERMISSION_CAMERA=1` / `PERMISSION_MICROPHONE=1`
      / `PERMISSION_SPEECH_RECOGNIZER=1` macros that permission_handler needs. Android is
      the target platform, so this is not blocking.
- [ ] `flutter_tts` 4.2.5 still applies the Kotlin Gradle Plugin, so the build prints a
      warning that future Flutter versions will refuse it. Upgrade when a fixed version
      is out.

---

## ✅ DONE — Phase 3: Real Environmental Sound Alerts

### 3a. The model

- [x] **YAMNet** (Google, Apache-2.0), the float32 TFLite build published for MediaPipe:
      `assets/models/yamnet.tflite` (4.1 MB) + `yamnet_labels.txt` (521 AudioSet names from
      `yamnet_class_map.csv`) + `LICENSE_yamnet.txt`. Input: 15,600 raw samples (0.975 s of
      16 kHz mono, −1..1). YAMNet works out the mel features itself, so the app doesn't
      compute any. Output: 1×521 scores.
- [x] **Verified on the computer:** silence scores "Silence 0.80". A synthetic smoke alarm
      (3.15 kHz, ¼ s on / ¼ s off) scores **"Smoke detector, smoke alarm 0.85"**. That
      check is now a unit test. About 126 ms per window on a laptop CPU; it runs on a
      background isolate.

### 3b. New code

- [x] `services/audio_math.dart` — PCM16 → samples, RMS → a meter level from −60 to 0 dB.
- [x] `services/sound_event_detector.dart` — maps AudioSet names onto our 6 categories.
      Each category has a threshold and a number of windows in a row: smoke, siren, baby
      and shouting need 2; doorbell and knock need 1, with a higher threshold. A category
      that fired waits 15 s before it can fire again, and switched-off categories are
      ignored.
- [x] `services/yamnet_classifier.dart` — loads YAMNet once and scores windows on an isolate.
- [x] `services/sound_detection_service.dart` — one app-wide listener: permission →
      `record` 16 kHz PCM stream with auto-gain, echo cancellation and noise suppression
      **off** → 0.975 s windows every 0.5 s → YAMNet → detector → `onDetection`. It also
      feeds the live 20-bar meter, and "Hearing: Speech 62%" in developer mode. It closes
      the microphone in the background and reopens it on return. Speech to text borrows
      the microphone with `suspend()` and gives it back with `resume()`.
- [x] `services/alert_feedback_service.dart` — `vibration`: the slider sets the amplitude
      (1–255), or the buzz length on phones without amplitude control, falling back to
      `HapticFeedback`. `torch_light`: switches the torch, and failures are ignored.

### 3c. Screens

- [x] **HomeShell** opens `AlertOverlayScreen(isTest: false)` over **any tab** when a sound
      is detected, and never stacks a second alert on the first
      (`AlertOverlayScreen.isShowing`).
- [x] **Alerts page** — real Start/Stop listening with Starting / Listening / Paused /
      permission needed (Allow) / turned off (Open settings) / unavailable states, a
      **Live** tag, the live meter (only the meter rebuilds), and the **Flashlight switch
      now works**. It is persisted and off by default. The Preview tag, "Microphone
      detection comes in a later version" and the flat `restingSoundLevels` are gone. The
      log refreshes when an alert closes.
- [x] **Alert screen** — buzzes on every coloured beat at the slider strength, blinks the
      torch in step when Flashlight is on, turns the torch off when dismissed, and says
      "Heard by the microphone" for real alerts.
- [x] Stale "later" texts fixed: the Profile speech-rate line, the developer-mode subtitle
      and the Alerts quick help.

### 3d. Platform config

- [x] `record` 7.2.0, `vibration` 3.3.0, `torch_light` 2.0.0 — all minSdk ≤ 24.
      **No new Android permissions**: `RECORD_AUDIO`, `VIBRATE` and `FLASHLIGHT` were
      already declared, and the merged manifest is unchanged.
- [x] iOS microphone text now also explains the sound alerts.

### 3e. Tests — 232 passing (+21)

- [x] `platform_fakes.dart` gained fakes for the vibration and torch channels and a
      `FakeMicrophone` that plays PCM chunks. The sound service is reset before every test.
- [x] New `sound_detection_test` (14): PCM and meter maths, detector streaks, cool-down,
      disabled categories, every rule's labels existing in the bundled YAMNet, vibration
      numbers, the microphone hand-off to speech to text, and the **real YAMNet** detecting
      the synthetic smoke alarm while silence triggers nothing.
- [x] `sound_alerts_screen_test` rewritten and extended (21): permission states, the live
      meter, the flashlight, motor amplitude, the torch blinking and turning off, and **a
      smoke alarm heard while on the Dictionary tab opening the alert, alerting once
      despite ringing on, and showing up in the log as a Sound**. A switched-off category
      never alerts.
- [x] `persistence_test` checks that the flashlight setting survives a restart.
- [x] The tests caught a real bug before it shipped: the meter history was a fixed-length
      list, so the first audio chunk would have crashed `_pushLevel` on a phone.

### 3f. Still to check on a real phone (no device was available)

- [ ] Play real smoke-alarm, siren, doorbell, knock, baby and shouting recordings; tune
      the thresholds and `requiredHits` in `soundRules` with developer mode's
      "Hearing:" line.
- [ ] Check the torch blinking at the Fast flash speed (250 ms) and with the camera open
      on Translate.
- [ ] Listening only works **while the app is open**. Background listening would need an
      Android foreground service with the `microphone` type and a notification. That is
      a possible extension, not planned.

---

## ✅ DONE — Phase 4: Real-Time Backend + SOS Actions

### 4a. The server (`server/`, its own Dart package)

- [x] **Plain Dart**, the same language as the app: a `dart:io` HTTP server that
      upgrades `/ws` to WebSockets, plus one dependency, `crypto`. Run it with
      `cd server && dart pub get && dart run bin/server.dart`. It prints the address to
      type into the app (emulator `ws://10.0.2.2:8080/ws`, or the laptop's Wi-Fi IP).
      `GET /` answers "ASL Coms server" so a phone's browser can check it can reach it.
      See `server/README.md`.
- [x] `lib/src/hub.dart` — the protocol logic, with no sockets inside. Requests:
      `register`, `login`, `resume` (token), `logout`, `sync` (contacts + all messages),
      `addContact` (by email, mutual), `send`, `signal` (relay for Phase 5), `ping`.
      Pushed events: `message`, `delivered`, `presence`, `contactAdded`, `signal`.
      Input is validated (email, name, password ≥ 6, message types, text ≤ 2000 chars,
      frames ≤ 256 KB). Failed sign-ins say "Wrong email or password" whether or not
      the email has an account, so the server doesn't reveal which emails are
      registered.
- [x] `lib/src/passwords.dart` — PBKDF2-HMAC-SHA256 (20,000 rounds) with a random salt,
      constant-time comparison, and random tokens from `Random.secure()`. The password
      itself is never stored.
- [x] `lib/src/database.dart` — accounts, tokens, contacts and messages in memory,
      saved to `data/db.json` 0.5 s after a change (written to a temporary file and
      renamed). `data/` is git-ignored.
- [x] Delivery: an online recipient gets the message pushed immediately and the sender
      gets `delivered`. An offline recipient gets it in their next `sync`, and the
      sender's tick turns double at that moment.
- [x] **17 server tests** (`dart test`), including one over a real WebSocket.

### 4b. The app

- [x] `services/socket_service.dart` — one connection: `request()` matches each reply by
      id and times out after 10 s; pushed frames come out of a stream; it reconnects
      after **1, 2, 4, 8, 15, then every 30 s**; and there's a Retry button. The
      transport is a seam (`WebSocketTransport` in the app, an in-memory pipe in tests).
      It also parses typed addresses (`192.168.1.20` → `ws://192.168.1.20:8080/ws`).
- [x] `services/connect_service.dart` — sign in, register and sign out. On **every**
      (re)connect it runs `resume` with the saved token, then `sync`, then sends the
      outbox. It also turns pushed events into store changes, and holds signal
      listeners for Phase 5.
- [x] `AuthStore` — keeps the user id, the token and the server address. The password
      is never saved. A pre-Phase-4 "sign-in" without a token no longer counts.
- [x] `ChatStore` — the phone's copy of the server data, for reading offline. The
      **sample contacts are gone**. It has an outbox (`status: sending`),
      `confirmSent`, `markDelivered`, `setPresence` and `applySync`, and a `changes`
      notifier so open screens redraw live. When a different account signs in on the
      same phone, the chats are wiped, and Sign out wipes them too.
- [x] `ChatMessage` gained `id`, `clientId` and `status`: a clock while sending, one
      tick once the server has it, two ticks once it's on the other phone. Each has a
      spoken label. `Contact` gained `isOnline`.
- [x] Screens:
  - Sign-in has a **Server address** field, a busy state and the server's own error
    messages.
  - Register creates the account on the server.
  - The Hub has a connection strip (Connected / Reconnecting… / Offline, with Retry),
    adds contacts through the server, shows an empty state and green online dots.
  - The chat redraws when messages arrive and shows ticks.
  - Profile → Sign out signs out on the server too.
  - Call summaries, Translate → Share to chat and Dictionary → Send to chat all go
    through the server.
  - The Preview note, both "Sample data" bars and the Firebase line in quick help are
    gone.
- [x] **SOS** — `services/phone_actions.dart` (`url_launcher`): "Call 1122 / 15" opens
      the dialler with the number filled in, and "Text <contact>" opens the SMS app with
      "I am deaf and need help." The user still presses call or send, so no
      `CALL_PHONE` or `SEND_SMS` permission is needed. A device without a dialler says
      "Dial 1122".
- [x] **No new Android permissions**: `INTERNET` and the `tel:` / `sms:` / `smsto:`
      queries have been there since Phase 1. `dart:io` sockets don't enforce Android's
      cleartext policy, so `ws://` to a laptop on the same Wi-Fi works without a manifest
      change.

### 4c. Tests — 256 app tests (+24) and 17 server tests

- [x] `test/server_harness.dart` runs the **real hub from `server/`** inside the app's
      tests through an in-memory pipe (`asl_coms_server` is a path **dev** dependency,
      so it is not shipped in the app). `RawClient` plays "the other phone", and
      `signInToDemo()` rebuilds the old storyboard (Aaiz, Sara, Ayesha, Hamza, Maryam)
      as real accounts.
- [x] `connect_screen_test` covers:
  - sign-in, a wrong password, an unreachable server, register, and a duplicate email
  - adding an unknown contact (refused), then a real one, with the other side notified
  - being added by somebody else
  - online dots following presence
  - a message reaching Sara with two ticks, and an incoming message appearing live
  - **offline → clock → automatic reconnect → sent exactly once, delivered**
  - Retry after start-up offline, an expired sign-in, and Sign out clearing the token
    on the server and the chats on the phone
- [x] `socket_service_test`: address parsing, the server's error words, the 10 s timeout,
      the **exact backoff schedule** (with `fake_async`), JSON mapping, and **an end-to-end
      run over a real WebSocket on localhost** (two accounts, one message delivered).
- [x] `sos_screen_test`: the exact `tel:1122`, `tel:15` and `sms:+92…?body=…` links, and the
      "no dialler" fallback. `persistence_test`: the token and server address survive a
      restart, old tokenless sign-ins and owner-less sample chats are dropped, and a
      different account starts empty.
- [x] Screen tests that only need something to show use `seedDemoChats()` (no server).

### 4d. Still to check on real phones (no device was available)

- [ ] Two phones on the same Wi-Fi as the laptop: sign up on both, add each other, chat,
      watch the ticks and the online dots, then switch one phone's Wi-Fi off and on.
- [ ] If the phone can't reach the laptop, allow port 8080 through the laptop firewall,
      and check `http://<laptop IP>:8080/` in the phone's browser.
- [ ] Before using it over the internet: put the server behind TLS (`wss://`). Plain
      `ws://` is only for a home or lab Wi-Fi.

---

## ✅ DONE — Phase 5: WebRTC Calls with Live Captions Both Ways

### 5a. How a call works

```
caller ── offer ──► server relay ──► callee rings (any tab)  → Accept
       ◄─────────────────────────── answer
       ◄── ICE candidates both ways (queued until the offer/answer is applied) ──►
       ◄══════════ audio + video, peer to peer (WebRTC, STUN; TURN optional) ══════════►
       ◄── caption lines both ways: speech (live, grows in place) and signs (confirmed) ──►
hangup / decline / busy / 30 s no answer / connection failed → ended (reason shown)
```

- [x] `services/call_media.dart` — `CallMedia` interface + `WebRtcCallMedia`
      (`flutter_webrtc` 1.8.0):
  - `getUserMedia` with echo cancellation and noise suppression.
  - A peer connection with Google STUN, plus TURN from `--dart-define=ASL_TURN_URL/USER/PASS`.
  - Renderers for both pictures, mute and camera on/off (`track.enabled`),
    `Helper.switchCamera`, and the loudspeaker for video calls.
  - `captureFrame()` takes a still picture from the local camera track.
  - Only a *failed* connection ends a call. "Disconnected" is ignored because WebRTC
    usually recovers from it.
- [x] `services/call_service.dart` — one call at a time:
  - Phases idle → calling / ringing → connecting → connected → ended, each with a plain
    reason ("Sara declined the call", "Sara is in another call", "No answer", "Sara is
    offline", "You are offline…", "The connection was lost", "Missed call from Sara").
  - **Busy reply** to a second caller.
  - **Early ICE candidates are queued.**
  - Seconds are counted while connected.
  - **The sound alerts lend it the microphone** (`suspend` / `resume`, now
    reference-counted so a call plus live captions can both hold it).
  - Every call saves a `CallRecord`. **Only the caller posts the transcript summary**,
    so the chat doesn't get it twice.
- [x] **Signs → captions** (`services/call_sign_reader.dart`): while the call camera is
      open, the camera plugin can't open it too. So about 3 times a second a picture
      is taken from the call's own video track and decoded with `dart:ui`
      (`instantiateImageCodec` → RGBA, already upright). It then goes through the
      Phase 2 model and smoother (3 frames). The committed letters, space and delete
      edit the **draft**, and **Confirm & Share** sends it, so a misread letter can be
      fixed first. In a voice call the camera opens only to read signs and is never sent.
      **Checked on 112 real dataset photos through this exact path: 106 correct.**
- [x] **Voice → captions** (`services/call_voice_captioner.dart`): speech to text runs on
      the *speaker's* phone, sends each sentence as it grows (same id, `final: false`)
      and once more when it is complete, then restarts after Android's pause cut-off.
      The other phone updates the line in place.
- [x] Screens:
  - **Call screen**: real status and timer, real video (remote big, self preview), and
    Mic / Video / **Flip** really work (no more "Camera is coming soon").
  - **My signs** card shows the "Seeing K" live letter.
  - **Live captions** card shows both people's lines, newest large, as a screen-reader
    live region, with a **Caption my voice** switch.
  - The in-call chat goes into the transcript.
  - The screen closes 2 s after a call ends, and the back button hangs up.
  - Hearing users start with voice captions on and signs off; deaf users the other
    way round.
  - **Incoming call screen** opens over any tab from HomeShell: a pulsing ring and a
    buzz every second at the Alerts vibration strength (a deaf user can't hear a ring
    tone), with Accept / Decline. It closes by itself if the caller gives up.
- [x] Removed: `sampleCaption = 'Hi Alex, how are you?'`, "Simulated connection", the
      video placeholders, the "Demo" and "Sample caption" tags.
- [x] Android: `MODIFY_AUDIO_SETTINGS` and `ACCESS_NETWORK_STATE` are declared.
      `flutter_webrtc`'s `audioswitch` adds `BLUETOOTH` (maxSdk 30, granted at install)
      for headset audio. The debug APK includes `libjingle_peerconnection_so.so`.

### 5b. Tests — 273 app tests (+17)

- [x] `test/call_fakes.dart` — `FakeCallMedia` connects once an offer and an answer have
      been exchanged, finds one ICE candidate, and records mute, camera and flip.
- [x] `call_screen_test` (20 tests): Sara's phone is a `RawClient` on the real in-memory
      hub, sending real signals. It covers:
  - a video call ringing, connecting, counting, ending, and its record and summary
  - a voice call, decline, busy, the 30 s no-answer, an offline contact, a refused
    microphone, a lost connection, and Sara hanging up
  - ICE relayed both ways
  - Sara's speech caption growing in place
  - a confirmed sign draft reaching Sara and the transcript
  - voice captions without speech to text
  - every button, and the in-call chat
  - **being called on any tab**: Accept (with an ICE candidate that arrived before
    the answer), Decline, the caller giving up (missed call), and a second caller
    hearing busy
  - the sound alerts pausing for the call and coming back after it
- [x] `call_pipeline_test` (5 tests): RGBA frames, decoding a real PNG upright, the sign
      reader running **the real model** on decoded pictures, skipping empty captures,
      and the voice captioner's fallback.

### 5c. Still to check on real phones (no device was available)

- [ ] A real two-phone call on the same Wi-Fi, then across networks (mobile data on
      one phone). If it never connects across networks, the network needs a TURN relay
      (`--dart-define=ASL_TURN_URL=…`).
- [ ] **Speech to text during a call.** Android may give the microphone to WebRTC *or* to
      the speech recogniser, not both. If captions stay empty on a phone, that phone
      can't do both at once, and typing in the chat is the fallback. Test on the phones
      you'll demo with.
- [ ] Sign reading speed: `captureFrame` writes a JPEG to disk, so check that 3 pictures
      a second keep up on a mid-range phone, and lengthen `interval` if needed.
- [ ] Calls only ring while the callee has the app open (no push notifications or
      background service).

---

## ✅ DONE — Phase 6: Final Cleanup & Documentation

### 6a. Content

- [x] **All 46 signs have real handshape notes and steps** (`lib/data/sign_content.dart`):
      26 letters (2 steps each) and 20 words (3 steps each, played one by one by the
      detail page's frame viewer, under the picture). `placeholderNotes` and
      `placeholderSteps` are deleted.
- [x] **Compare explains the difference** for all 8 presets and 10 more look-alike pairs
      (for example "M folds three fingers over the thumb, N only two"), with a general
      hint for other pairs. "Comparison notes coming soon." is gone.
- [x] **Real photos for the 26 letters** (`assets/signs/`, 149 KB, MIT, from the same
      project as the sign model, checked one by one on a contact sheet).
      `SignPlaceholderImage` became `SignImage`: a photo with a letter badge (no badge in
      quizzes, where it would give the answer away), or for words the styled box with
      "Follow the steps". It still has the Hero, and the screen reader hears "Photo of the
      ASL sign for the letter K".
- [x] Quick help: new tips for Compare, Find by camera, SOS Speak / Emergency and the
      speech settings. "Changes kept while the app is open" corrected to "they stay after
      the app closes". The only "soon" left is the honest **Words (soon)** chip.

### 6b. Fixes found by the new checks

- [x] **Incoming call screen overflowed** by 106 px (1.5× text) and 541 px (2× text) on a
      320×568 phone. The avatar and name now shrink together, and the button labels
      shrink to fit.
- [x] **One app font**: `appFontFamily` ('Roboto') on the theme and on the 12 styles that
      replace the theme's text style (button labels, the animated card labels). Every
      text now uses the same family on every phone.

### 6c. Build and release

- [x] **Release signing**: `android/app/build.gradle.kts` reads `android/key.properties`
      (git-ignored) and signs with `upload-keystore.jks`. Without the file it falls back
      to the debug key with a Gradle warning, so teammates can still build.
- [x] A release keystore was created on the build laptop (random password, kept only in
      `android/key.properties`). `flutter build apk --release --split-per-abi` builds
      and `apksigner` confirms the release certificate. **Back up the keystore and
      `key.properties`.** README "Release signing" shows how to make a new one.
- [x] `ios/Podfile` with `PERMISSION_CAMERA`, `PERMISSION_MICROPHONE` and
      `PERMISSION_SPEECH_RECOGNIZER` for permission_handler, on iOS 15. Not built here.

### 6d. Documentation

- [x] **`README.md`**: features per tab, 12 screenshots, prerequisites, running the app
      and the server, the server address, TURN for calls across networks, building,
      release signing, permissions and why, tests, structure, known limitations, credits
      and licences.
- [x] **`LECTURE_MAP.md`**: 18 course topics (Dart, widgets, theming, state, navigation,
      lists, forms, dialogs, async, lifecycle, animations, storage, networking, plugins,
      ML, accessibility, testing, release), each mapped to the files and classes that
      show it. Every path and symbol named in it was checked to exist.
- [x] **`DEVICE_TESTING.md`**: the real-device script.
- [x] **Screenshots without a phone**: `tool/screenshots_test.dart` runs the real app
      against the in-memory server with the real Roboto and Material Icons fonts and
      writes `screenshots/*.png` (translate, dictionary, sign detail, learn, hub, chat,
      call, live captions, incoming call, SOS, alerts, alert).

### 6e. Tests — 284 (+11)

- [x] `sign_content_test`: real notes and steps for all 46 signs, one frame per step,
      every letter photo in the bundle, and compare notes for every preset in both orders.
- [x] `phone_actions_test`: `tel:` / `sms:` link building.
- [x] `layout_test`: the incoming call screen on all 3 phone sizes and at 1.5× and 2× text.
- [x] The quiz test now checks that a question shows the photo without its letter.
- [x] Final gates: `flutter analyze` clean, `flutter test` 284/284, `dart test` 17/17. The
      whole codebase was put through one consistent `dart format` pass.

---

## ⏳ REMAINING

### Phase 6 — the one task left

- [ ] **Real-device pass on two Android phones**: follow [`DEVICE_TESTING.md`](DEVICE_TESTING.md)
      top to bottom. It gathers every "still to check on a real phone" item of
      Phases 2–5 into one ordered script, from the camera orientation and sound
      thresholds to a two-phone call across networks.

---

## Completed Log

- **Phase 0** — Flutter project created, Git initialised, GitHub remote
  (`binigami/ASL-Communication`) linked, `context.md` and `progress.md` created.
  Commit `e912289`.
- **Phase 1 (Frontend)** — All 6 tabs plus Profile implemented across 73 Dart files and
  12,187 lines, with 14 reusable widgets, 7 models, 7 singleton stores, the full theme
  system, and 162 widget/unit tests. Commit `c5a9fac`.
- **Audit (2026-12-26)** — Full repository audit recorded in `context.md`.
  `flutter analyze` clean, `flutter test` 162/162 green. Confirmed: plain
  `StatefulWidget` + `setState()` + singleton stores with **no** state-management
  package; **no** persistence (all 7 stores memory-only); **no** third-party
  dependencies; `minSdk` unpinned, app label `asl_coms`, and **zero** Android
  permissions declared. Commit `32d302e`.
- **Phase 1 Wiring (2026-12-26)** — Android configured (`minSdk 24`, `ASL Coms`,
  5 permissions, `tel:`/`sms:` queries, debug APK builds and merged manifest verified);
  `shared_preferences` persistence across all 7 stores with 6 models serialised and a
  defensive storage layer; UI polish (Translate landing tab, state-preserving tabs,
  6 kinds of built-in animation behind `AppMotion` tokens, semantics on the two
  canvas-drawn widgets, pinned Emergency button, haptics on 8 confirmations).
  6 new files, 31 modified. `flutter analyze` clean, `flutter test` 187/187 green,
  zero tap warnings. State management is unchanged: still plain `StatefulWidget` +
  `setState()` + singleton stores, with no state-management package.
- **Phase 2 (2026-12-26)** — MIT-licensed MobileNetV2 fingerspelling model (28 classes)
  bundled and verified (223/224 on sample photos, also through the simulated Android YUV
  path); camera, `flutter_litert`, `flutter_tts`, `speech_to_text`, `permission_handler`
  added; 5 services + the shared `SignCameraView`; Translate, Camera Practice, Find by
  Camera, Chat Read aloud and SOS Speak wired. `flutter analyze` clean, `flutter test`
  211/211 green, debug APK builds. Not yet run on a real device.
- **Phase 3 (2026-12-26)** — YAMNet (Apache-2.0) bundled and checked (it hears a
  synthetic smoke alarm at 0.85); `record`, `vibration`, `torch_light` added; an app-wide
  `SoundDetectionService` that opens alerts over any tab; real vibration strength and a
  blinking torch; Alerts page fully live. `flutter analyze` clean, `flutter test`
  232/232 green, debug APK builds with no new permissions. Not yet run on a real device.
- **Phase 4 (2026-12-26)** — Dart WebSocket server in `server/` (accounts with PBKDF2
  hashes, tokens, mutual contacts, presence, chat with delivery receipts, offline
  delivery, signalling relay, JSON-file persistence; 17 tests). App: `SocketService`
  with reconnect backoff, `ConnectService` with resume → sync → outbox on every
  reconnect, live chat with ticks, honest connection strip, sample data removed; SOS
  opens the dialler and the SMS app. `flutter test` 256/256, `dart test` 17/17, analyzer
  clean, debug APK builds with no new permissions. Not yet run on real devices.
- **Phase 5 (2026-12-26)** — `flutter_webrtc` calls through `CallMedia` / `CallService`
  (offer/answer/ICE over the Phase 4 relay, busy, decline, no answer, queued ICE,
  reference-counted microphone sharing), an incoming-call screen over any tab, live
  captions both ways (speech to text on the speaker's phone; signs read from the call
  camera through the Phase 2 model, 106/112 on real photos), real mute, camera and flip,
  and the transcript in the chat. `flutter test` 273/273, `dart test` 17/17, analyzer
  clean, debug APK builds. Not yet tested on two real phones.
- **Phase 6 (2026-12-26)** — Real notes and steps for all 46 signs, compare notes, real
  photos for the 26 letters (`SignImage`), refreshed quick help, an incoming-call
  overflow at large text fixed, one app font, release signing with a local keystore
  (signed R8 release APK verified), an iOS Podfile with permission flags, README with
  screenshots drawn by `tool/screenshots_test.dart`, `LECTURE_MAP.md`,
  `DEVICE_TESTING.md`. `flutter test` 284/284, `dart test` 17/17, analyzer clean.
  **Left: the real-device pass.**

---

## Notes for the next phase

- For the Phase 6 real-device pass, run the server on a laptop, install the debug APK on
  two phones on the same Wi-Fi, sign up on both and add each other. Then work through
  the "Still to check" lists of Phases 2–5, in order.
- Run the server before testing the Connect tab on a phone: `cd server && dart run
  bin/server.dart`, then type the printed address on the sign-in page (or build with
  `--dart-define=ASL_SERVER=ws://<ip>:8080/ws`).

- Phase 4/5 can reuse the Phase 2/3 patterns: one singleton service per connection,
  `ValueNotifier`s that screens listen to with `ValueListenableBuilder`, a factory seam
  like `SoundDetectionService.microphoneFactory` so the tests can swap in a fake, and
  `platform_fakes.dart` for faking new plugin channels.
- A rule learned in Phase 3: report a state change to the UI **before** awaiting the
  plugin that closes something, so a slow plugin cannot leave a button stuck.
- Routes are built offstage on their first frame. A test that opens a page from a
  stream event must pump a couple of frames before `find` can see it.
- Any new plugin needs a fake in `test/platform_fakes.dart`. Without one, a widget test
  that touches it hangs in `pumpAndSettle`.

- The write-through store rule (`unawaited(save())` inside mutators) is what let
  persistence land without touching a single screen call site. Keep it: a new store
  only needs `load()`, `save()`, and the `unawaited(save())` line in each mutator, plus
  one entry in `app_storage.dart`.
- `StorageService` is safe to use before `init()` on purpose. That is load-bearing for
  the widget tests — do not "fix" it by throwing when storage is closed.
- Tabs are kept alive behind `Offstage`. If a future tab root owns a `Timer`, cancel it
  when the tab goes offstage, or it will keep firing while hidden. None of the six
  current tab roots own one; the four screens that do are all pushed routes.
