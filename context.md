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
| `flutter test` | **All tests passed!** — 187 tests, exit code 0 |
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
| `lib/` | 79 Dart files | 13,362 |
| `test/` | 14 test files + 1 helper | 4,389 |

---

## 3. Dependencies — Current Reality

One third-party package, added in Phase 1:

```yaml
name: final_project
description: "ASL Coms - an American Sign Language translation and accessibility app."
publish_to: 'none'
version: 0.1.0+1

environment:
  sdk: ^3.13.4

dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.3.2   # resolves to 2.5.6

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
```

Notes:

- There is still **no `assets:` section**. No image, model, or font file is bundled;
  the TFLite models and their label files arrive in Phases 2 and 3.
- `camera`, `flutter_litert`, `flutter_tts`, `speech_to_text`, `web_socket_channel`,
  `flutter_webrtc`, `url_launcher`, `vibration` and any torch plugin are **still absent**.

---

## 4. Android Configuration — Current Reality

### `android/app/build.gradle.kts`

| Setting | Value | Note |
| --- | --- | --- |
| `namespace` | `com.group18.asl_coms` | |
| `applicationId` | `com.group18.asl_coms` | |
| `compileSdk` | `flutter.compileSdkVersion` | merges to 36 |
| `minSdk` | **`24`** (pinned in Phase 1) | required by `flutter_webrtc` and the TFLite runtime |
| `targetSdk` | `flutter.targetSdkVersion` | merges to 36 |
| `ndkVersion` | `flutter.ndkVersion` | pin once TFLite lands |
| Java / Kotlin JVM target | 17 / `JVM_17` | |
| `release` signing | signs with the **debug** keys (`TODO` still in file) | real keystore before submission (Phase 6) |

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
- Phase 5 will additionally need `MODIFY_AUDIO_SETTINGS` and `ACCESS_NETWORK_STATE`
  for `flutter_webrtc`. They are deliberately **not** declared yet, so the app never
  asks for a permission it does not use.

### Verified in the merged manifest

`flutter build apk --debug` succeeds, and
`build/app/intermediates/merged_manifests/debug/.../AndroidManifest.xml` confirms:
`android:label="ASL Coms"`, `android:minSdkVersion="24"`, `android:targetSdkVersion="36"`,
and all five permissions. (`DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` also appears —
AndroidX adds that one itself.)

---

## 5. Exact Folder Structure

```
ASL-Communication/
├── context.md                  ← this file
├── progress.md
├── README.md                   ← still the default Flutter stub (17 lines)
├── pubspec.yaml
├── analysis_options.yaml
├── docs/
│   └── Group18_ASM1.pdf        ← untracked at audit time
├── android/  ios/  web/  linux/  macos/  windows/
├── lib/
│   ├── main.dart                       (18)   loads storage, then runApp
│   ├── app.dart                        (22)   MaterialApp → HomeShell
│   │
│   ├── data/                           22 files — stores + storage + content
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
│   │   ├── sign_data.dart              (243)  46 signs + compare presets + labels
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
│   │   ├── connect/                    8 files
│   │   │   ├── connect_screen.dart          (58)   auth gate
│   │   │   ├── login_screen.dart            (200)
│   │   │   ├── register_screen.dart         (228)
│   │   │   ├── connect_home_screen.dart     (391)  contacts + calls tabs
│   │   │   ├── chat_screen.dart             (547)
│   │   │   ├── call_screen.dart             (340)
│   │   │   ├── call_cards.dart              (218)
│   │   │   ├── call_controls.dart           (151)
│   │   │   └── call_video_area.dart         (142)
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
│   └── widgets/                        14 reusable presentation widgets
│       ├── app_card.dart               (40)
│       ├── asl_header.dart             (205)  gradient header + help + Profile
│       ├── contact_picker_sheet.dart   (99)
│       ├── dashed_box.dart             (85)   CustomPainter dashed border
│       ├── message_bubble.dart         (205)
│       ├── outlined_action_button.dart (64)
│       ├── phrase_button.dart          (65)
│       ├── primary_button.dart         (63)
│       ├── section_label.dart          (26)
│       ├── sign_card.dart              (83)
│       ├── sign_placeholder_image.dart (115)  "Image coming soon" box
│       ├── sound_meter.dart            (75)
│       ├── status_badge.dart           (56)
│       └── tag_pill.dart               (42)
│
└── test/                               14 test files + test_helpers.dart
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
    └── test_helpers.dart               (95)   store resets + mock storage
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

- **24** files extend `StatefulWidget`; **88** `setState(` call sites.
- **7** plain Dart singleton stores, every one shaped as
  `static final X instance = X._internal();` + a private `X._internal()` constructor.
- **No Provider, Riverpod, Bloc, GetX, get_it, MobX or Redux** — verified by grep over
  `lib/` and `pubspec.yaml`. The only matches for "provider" are
  `SingleTickerProviderStateMixin` in `learn_screen.dart` and `connect_home_screen.dart`,
  which is a Flutter framework mixin for `TabController`, not the Provider package.
- Every store exposes `clearAll()` purely so `test_helpers.clearAllStores()` can reset
  global state in `setUp`, keeping the 162 tests independent of each other.

### The seven stores

| Store | Holds | Storage key(s) |
| --- | --- | --- |
| `AuthStore` | `isSignedIn`, `email`, `name` | `auth` |
| `ProfileStore` | `currentProfile` (`UserProfile`) | `profile` |
| `ChatStore` | `contacts`, `messagesByContactId`, `callRecords` | `contacts`, `messages`, `call_records` |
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
- **`ChatStore` keeps the sample storyboard on a fresh install.** A storage key that
  was never written leaves the four sample contacts and Sara's two opening messages in
  place, so a brand new install still opens on the storyboard we designed.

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
| 0 | **Connect** | Auth gate, login, register, contacts + call-history tabs, chat, call screen | Auth accepts **any** valid email/password and says so on screen. 4 sample contacts; only Sara's thread is seeded. Calls are a `Timer` with one hard-coded `sampleCaption`. |
| 1 | **Translate** | Letter strip, prediction card, word suggestions, situation phrases, message canvas, share-to-chat, large-text view | Camera frame is a "Camera preview coming soon" placeholder. Speak, flip-camera and reply-mic all show "coming soon". Word suggestions and message assembly are **fully real**. |
| 2 | **Learn** | Lessons tab, `PageView` lesson walkthrough, quiz tab, result screen, progress tab, camera practice | Quizzes, scoring, mistake tracking and weakest-sign ranking are **fully real**. Camera practice is a placeholder view. |
| 3 | **Dictionary** | 3-column grid, search + category + hands filters, favorites chip, detail page with replay, side-by-side compare | Search, filtering, favorites and compare are **fully real**. All 46 signs share `placeholderNotes` ("Handshape notes coming soon.") and `placeholderSteps`; images are drawn `SignPlaceholderImage` boxes. |
| 4 | **SOS** | I AM DEAF badge, auto-scaled message canvas, animated 180° flip, fingerspell slideshow, 6 colour-coded phrase categories, emergency sheet, **Emergency button pinned to the bottom** | Phrases, badge, flip and the timed fingerspelling slideshow are **fully real**, and saved phrases now survive a restart. "Call 1122 (Rescue)", "Call 15 (Police)" and the text-contact button are snackbar stubs — no `tel:`/`sms:` intent yet. |
| 5 | **Alerts** | Listening toggle, level meter, 6 category switches, vibration/flash sliders, test alert, 50-entry log | Settings and log are **fully real and persisted**, as is the full-screen flashing `AlertOverlayScreen` (with real `HapticFeedback`). Nothing touches the microphone; the meter is flat; the Flashlight switch is deliberately disabled (`onChanged: null`). |
| — | **Profile** | Name, hearing status, badge text, emergency contact, speech language + rate, developer mode, About card with Group 18 | Form, validation **and saving** are fully real — the profile now survives a restart. |

### Mock inventory (exact strings in the code)

- `'Camera preview coming soon'` — `translate_cards.dart:71`
- `'Camera practice coming soon'` — `camera_practice_view.dart:151`
- `'Camera recognition coming soon'` — `find_by_camera_screen.dart:29`
- `'Speaking aloud is coming soon'` ×3 — `live_translator_screen.dart:471`, `chat_screen.dart:121`, `sos_screen.dart:304`
- `'Speech to text is coming soon'` — `live_translator_screen.dart:586`
- `'Camera is coming soon'` — `live_translator_screen.dart:563`, `call_screen.dart:271`
- `'Calling is coming soon'` / `'Texting is coming soon'` — `emergency_sheet.dart:71`, `:111`
- `'Comparison notes coming soon.'` — `compare_screen.dart:198`
- `'Image coming soon'` — `sign_placeholder_image.dart:106`
- `sampleCaption = 'Hi Alex, how are you?'` — `call_screen.dart:24`
- `restingSoundLevels` — 20 flat values of `0.05` — `sound_alerts_screen.dart:22`

---

## 10. Target Backend & ML Plan

Nothing in this section exists in the repository yet. It is the contract for Phases 1–5.

### 10.1 Local persistence — `shared_preferences` ✅ **done in Phase 1**

See §6 "The seven stores" and "Storage layer" above for how it was built. Shapes:

| Store | Key | Shape |
| --- | --- | --- |
| `ProfileStore` | `profile` | JSON object |
| `AuthStore` | `auth` | JSON object (email, name, signed-in flag) |
| `FavoritesStore` | `favorites` | `List<String>` of sign ids |
| `PhraseStore` | `saved_phrases` | `List<String>` |
| `ProgressStore` | `quiz_attempts`, `sign_mistakes` | JSON array / JSON map |
| `AlertStore` | `alert_settings`, `sound_log` | JSON object / JSON array (≤50) |
| `ChatStore` | `contacts`, `messages`, `call_records` | JSON, until the server owns them |

### 10.2 On-device ML — sign recognition

- **`camera`** supplies the live preview and a frame stream from the front camera.
- **`flutter_litert`** runs our hackathon **MobileNetV2** `.tflite` classifier over
  **29 classes** — A–Z plus `space`, `del`, `nothing` — bundled under `assets/models/`
  and declared in the `assets:` block that `pubspec.yaml` still lacks.
- A prediction smoother requires N consecutive agreeing frames above a confidence floor
  before a letter is committed, which kills the flicker a raw per-frame argmax produces.
- `space` appends a word break, `del` backspaces, `nothing` is ignored.
- The existing `word_suggester.dart` + `word_list.dart` already turn committed letters
  into word suggestions, so that half is done.
- **Words mode stays explicitly marked "coming soon"** — the model is fingerspelling-only.
- The user always confirms recognised text before it is spoken or shared.
- The same pipeline backs three surfaces: **Translate**, **Learn → Camera Practice**
  (compare prediction against the target letter) and **Dictionary → Find by Camera**
  (jump to the matching sign detail page).
- `developerMode` on the Profile page is the existing flag for showing raw confidence
  and inference latency on these screens.

### 10.3 Speech

- **`flutter_tts`** speaks the confirmed message. It reads `speechLanguage`
  (`en-US` / `ur-PK`) and `speechRate` (0.25–1.0) straight from `ProfileStore`, which
  is why those fields already exist. It replaces all three
  "Speaking aloud is coming soon" snackbars.
- **`speech_to_text`** powers the hearing-person reply mic on Translate and the live
  caption track in calls, replacing "Speech to text is coming soon".

### 10.4 Environmental sound alerts — YAMNet

- A microphone stream feeds **YAMNet `.tflite`** through `flutter_litert`, mapping its
  AudioSet classes onto our six `soundCategories`.
- A detection above threshold, for an enabled category, pushes a real `SoundEvent` into
  `AlertStore` and launches `AlertOverlayScreen` — which already flashes at
  `flashInterval(flashSpeed)` and buzzes via `HapticFeedback`.
- `vibrationStrength` drives a real vibration plugin; the currently-disabled
  **Flashlight** switch gets wired to a torch plugin and blinks in step with the flash.
- The flat `restingSoundLevels` constant is replaced by the live amplitude stream.
- Requires `RECORD_AUDIO`, `VIBRATE` and `FLASHLIGHT` in the manifest.

### 10.5 Real-time backend — WebSockets

- **`web_socket_channel`** against a small self-hosted server for auth, contacts,
  presence, chat delivery and WebRTC signalling.
- One `SocketService` singleton owns the connection, reconnect/backoff, and a stream per
  topic; screens keep using `setState()` on top of a `StreamSubscription`, so the plain
  architecture survives intact.
- `ChatStore`'s sample contacts and messages give way to server data; `shared_preferences`
  keeps the last-known copy for offline viewing.
- `AuthStore` starts enforcing real credentials, and the "Preview: no real account yet"
  caption on the login screen comes out.
- SOS gains genuine `tel:` and `sms:` intents (`CALL_PHONE` is not needed if we hand the
  dialler a pre-filled number rather than placing the call ourselves).

### 10.6 Calls — WebRTC with bidirectional live subtitles

- **`flutter_webrtc`** carries P2P voice and video; the WebSocket channel carries the
  offer/answer/ICE signalling.
- The subtitle track runs **both ways at once**, which is the whole point of the feature:
  - the hearing peer's audio → `speech_to_text` → captions the deaf user reads;
  - the deaf user's signing → the MobileNetV2 pipeline → subtitles the hearing peer reads.
- `CallScreen` already owns `_captionLines`, `_areCaptionsOn`, the transcript list and
  the in-call chat, so real streams drop into existing plumbing rather than new UI.
- `CallRecord` and the `messageTypeCallSummary` chat message already exist for transcripts.
- Requires `CAMERA`, `RECORD_AUDIO` and `INTERNET`.

---

## 11. Known Gaps After Phase 1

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

### Still open

1. **No camera, ML, speech, sockets or WebRTC** — the whole of Phases 2–5. The 14
   "coming soon" strings listed in §9 are still accurate.
2. **No bundled assets** — `pubspec.yaml` has no `assets:` block; the MobileNetV2 and
   YAMNet `.tflite` files and their labels arrive in Phases 2 and 3.
3. All 46 signs still share `placeholderNotes` / `placeholderSteps`, and images are
   still drawn `SignPlaceholderImage` boxes (Phase 6).
4. **Light theme only; no dark mode** — deliberately out of scope, matching Phase 0's
   single light palette.
5. `README.md` is still the 17-line Flutter stub; `LECTURE_MAP.md` does not exist (Phase 6).
6. Release builds are signed with the **debug** keystore (Phase 6).
7. Phase 5 will need `MODIFY_AUDIO_SETTINGS` and `ACCESS_NETWORK_STATE` added to the
   manifest for `flutter_webrtc`.
8. `ChatStore` writes all three of its lists on every single message. That is fine at
   storyboard size and will stop mattering when the WebSocket server takes ownership of
   contacts and messages in Phase 4; it is not worth optimising before then.
