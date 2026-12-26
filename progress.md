# ASL Coms — Development Progress Tracker

**Current state:** Frontend complete and green. Zero real integrations.
**Last audited:** 2026-12-26 against commit `c5a9fac`
**Toolchain:** Flutter 3.47.5 stable · Dart 3.13.4

| Gate | Result |
| --- | --- |
| `flutter analyze` | **No issues found!** (1.6s) — exit 0 |
| `flutter test` | **All tests passed!** — 162 tests — exit 0 |
| `lib/` | 73 Dart files · 12,187 lines |
| `test/` | 13 test files + 1 helper · 3,809 lines |
| Third-party packages | **0** |

---

## Phase Checklist

- [x] **Phase 0** — Flutter project, Git, GitHub remote, `context.md` + `progress.md`
- [x] **Phase 1 (Frontend)** — All 6 tabs + Profile, theme, 14 reusable widgets, 7 stores, 162 tests
- [ ] **Phase 1 (Wiring)** — Android config + real `shared_preferences` persistence + UI/microinteraction polish
- [ ] **Phase 2** — Live Camera + ASL TFLite (`flutter_litert`) + TTS/STT on Translate, Camera Practice, Find by Camera
- [ ] **Phase 3** — Real environmental sound alerts (YAMNet `.tflite` + mic stream + vibration + torch + overlay)
- [ ] **Phase 4** — Real-time backend (WebSockets for auth/contacts/chat + SOS `tel:`/`sms:` actions)
- [ ] **Phase 5** — Real WebRTC voice & video calls with live sign-to-text subtitles and speech-to-text captions
- [ ] **Phase 6** — Final cleanup, real-device testing, `README.md`, `LECTURE_MAP.md`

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

## ⏳ REMAINING PHASES

### Phase 1 — Android Config + Real Persistence + Polish

**1a. Android configuration**

- [ ] `android/app/build.gradle.kts`: replace `minSdk = flutter.minSdkVersion` with
      `minSdk = 24` (required by `flutter_webrtc` and the TFLite plugins).
- [ ] `AndroidManifest.xml`: `android:label="asl_coms"` → `android:label="ASL Coms"`.
- [ ] Add the permissions the later phases need — currently **not one is declared**:
      `CAMERA`, `RECORD_AUDIO`, `INTERNET`, `VIBRATE`, `FLASHLIGHT`, plus `<queries>`
      entries for the `tel:` and `sms:` intents.
- [ ] Verify the app still builds and installs on a real Android device.

**1b. Real `shared_preferences` persistence**

- [ ] Add `shared_preferences` to `pubspec.yaml` (first third-party dependency).
- [ ] Add `toJson` / `fromJson` to all 7 models — none have serialisation today.
- [ ] Write a `StorageService` singleton wrapping one `SharedPreferences` instance.
- [ ] Give each store `load()` / `save()`; make `main()` async with
      `WidgetsFlutterBinding.ensureInitialized()` and await every `load()` before `runApp`.
- [ ] Persist, per the key table in `context.md` §10.1: profile, auth, favorites,
      saved phrases, quiz attempts + mistakes, alert settings + sound log, and
      contacts/messages/call records (until Phase 4's server takes them over).
- [ ] Keep `clearAll()` working so the 162 tests stay isolated; add
      `SharedPreferences.setMockInitialValues({})` to `test_helpers`.
- [ ] Add round-trip tests: save → restart → values survive.

**1c. UI & microinteraction polish**

- [ ] **Add the animations the design rules already promise** — the audit found *zero*
      animated widgets in `lib/`. Introduce `AnimatedContainer` on selected chips and
      cards, `AnimatedSwitcher` on the prediction and message canvases, `AnimatedOpacity`
      on empty states, `Hero` on the dictionary-grid → detail transition, and
      `TweenAnimationBuilder` on the progress figures.
- [ ] Decide the landing tab: the app opens on **Dictionary (index 3)**, while the
      planning notes called Translate the front page. Make code and docs agree.
- [ ] Wrap the tab body in an `IndexedStack` so scroll offset and in-progress quiz state
      survive a tab switch.
- [ ] Add `Semantics` / `semanticLabel` to icon-only buttons, the sound meter, the SOS
      badge and the sign placeholders — currently **zero** in an accessibility-first app.
- [ ] Fix the two 320×568 reachability problems the `warnIfMissed` warnings expose:
      "Flip 180°" and "Emergency" both sit below the fold on the smallest phone.
- [ ] Add `HapticFeedback` to primary confirmations (currently only in `AlertOverlayScreen`).
- [ ] Consider a dark theme — the app is light-only today.
- [ ] Re-run `flutter analyze` and `flutter test`; both must stay green.

### Phase 2 — Live Camera + ASL TFLite + TTS/STT

- [ ] Add `camera`, `flutter_litert`, `flutter_tts`, `speech_to_text`, `permission_handler`.
- [ ] Bundle the MobileNetV2 29-class `.tflite` + labels under `assets/models/` and add
      the `assets:` block — `pubspec.yaml` currently has none.
- [ ] Build `CameraService` (lifecycle-aware front-camera preview + frame stream) and
      `SignRecognitionService` (preprocess → inference → argmax + confidence).
- [ ] Implement the prediction smoother: N consecutive agreeing frames above a confidence
      floor before a letter commits. Handle `space` (word break), `del` (backspace) and
      `nothing` (ignore).
- [ ] **Translate** — replace `'Camera preview coming soon'` with the live preview; feed
      committed letters into the existing word suggester.
- [ ] **Learn → Camera Practice** — replace `'Camera practice coming soon'`; compare the
      prediction against the target letter and give correct/incorrect feedback.
- [ ] **Dictionary → Find by Camera** — replace `'Camera recognition coming soon'`; open
      the matching sign detail page on a confident match.
- [ ] Wire `flutter_tts` to `speechLanguage` + `speechRate` from `ProfileStore`, killing
      all three `'Speaking aloud is coming soon'` snackbars.
- [ ] Wire `speech_to_text` to the Translate reply mic, killing
      `'Speech to text is coming soon'`.
- [ ] Keep **Words mode explicitly "coming soon"** — the model is fingerspelling-only.
- [ ] Keep the confirm-before-speak/share step; surface raw confidence and latency when
      `developerMode` is on.
- [ ] Runtime permission prompts with a graceful denied state.

### Phase 3 — Real Environmental Sound Alerts

- [ ] Add the microphone-stream, vibration and torch packages.
- [ ] Bundle YAMNet `.tflite` + the AudioSet label map.
- [ ] Build `SoundDetectionService`: mic stream → mel features → YAMNet → map AudioSet
      classes onto our 6 categories (smoke, siren, doorbell, knocking, baby, shouting).
- [ ] Make the `Start listening` button start a real foreground mic stream and replace the
      flat `restingSoundLevels` with the live amplitude feed.
- [ ] On a confident detection of an **enabled** category, push a real `SoundEvent` into
      `AlertStore` and launch `AlertOverlayScreen`.
- [ ] Drive real vibration from `vibrationStrength`.
- [ ] **Enable the Flashlight switch** (today it is deliberately disabled with
      `onChanged: null`) and blink the torch in step with the flash.
- [ ] Remove the `'Preview'` tag and the "Microphone detection comes in a later version"
      caption once the feature is real.
- [ ] Verify the 50-entry log cap and persistence from Phase 1 still hold.
- [ ] Test against real smoke-alarm, doorbell and siren audio on a physical device.

### Phase 4 — Real-Time Backend (WebSockets) + SOS Actions

- [ ] Add `web_socket_channel` and `url_launcher`.
- [ ] Stand up the WebSocket server (auth, contacts, presence, chat relay, and the
      signalling channel Phase 5 will reuse).
- [ ] Build `SocketService`: one connection, reconnect with backoff, a stream per topic.
      Screens keep `setState()` on top of a `StreamSubscription` — no state-management
      package enters the project.
- [ ] **Auth** — make `AuthStore` enforce real credentials; delete the
      "Preview: no real account yet. Any valid email and password works." caption.
- [ ] **Contacts** — replace the 4 sample contacts with server data; keep the
      `shared_preferences` copy for offline viewing.
- [ ] **Chat** — real delivery and receipt for text, ASL-card and call-summary messages;
      remove the "sample data" captions from `chat_screen` and `connect_home_screen`.
- [ ] **SOS** — launch genuine `tel:` intents for 1122 (Rescue) and 15 (Police) and a
      pre-filled `sms:` to the emergency contact, replacing `'Calling is coming soon'`
      and `'Texting is coming soon'`.
- [ ] Handle offline/reconnect states honestly in the UI.

### Phase 5 — Real WebRTC Voice & Video Calls with Live Subtitles

- [ ] Add `flutter_webrtc` (this is what forces `minSdk 24`).
- [ ] Build `CallService`: peer connection, local/remote media streams, and
      offer/answer/ICE signalling over the Phase 4 socket.
- [ ] Replace the mocked video area with real local and remote renderers; make mute,
      camera-off and flip-camera real (removing `'Camera is coming soon'`).
- [ ] **Bidirectional live subtitles — the headline feature:**
  - [ ] hearing peer's audio → `speech_to_text` → captions the deaf user reads;
  - [ ] deaf user's signing → the Phase 2 MobileNetV2 pipeline → subtitles the hearing
        peer reads.
  - [ ] Both tracks run simultaneously into the existing `_captionLines`.
- [ ] Delete the hard-coded `sampleCaption = 'Hi Alex, how are you?'`.
- [ ] Save real `CallRecord`s and post the `messageTypeCallSummary` transcript into the
      chat thread — both already exist in the models.
- [ ] Test a real two-device call on the same network, then across networks.

### Phase 6 — Final Cleanup, Real-Device Testing & Documentation

- [ ] Delete every remaining "coming soon" string that now has a real implementation; keep
      only the genuinely deferred ones (Words mode, comparison notes, sign images).
- [ ] Replace `placeholderNotes` and `placeholderSteps` with real handshape notes and
      movement steps for all 46 signs; add real sign images to retire
      `SignPlaceholderImage`.
- [ ] Full real-device pass on Android: all 6 tabs, every permission flow, camera,
      microphone, torch, calls, and behaviour on permission denial.
- [ ] Re-check all 3 phone sizes and large system font sizes.
- [ ] Replace the 17-line default `README.md` stub with real setup, build, permission and
      server instructions plus screenshots.
- [ ] Write **`LECTURE_MAP.md`** mapping each course lecture topic to the files that
      demonstrate it (widgets, state, navigation, lists & grids, forms & validation,
      async/`Future`, `Timer`/lifecycle, local storage, plugins, networking, testing).
- [ ] Replace the debug signing config with a real release keystore.
- [ ] Final `flutter analyze` (zero issues) and `flutter test` (all green), with new tests
      covering every service added in Phases 1–5.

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
  permissions declared.
