# ASL Coms

**An American Sign Language communication app for deaf and hard-of-hearing
people and the hearing people they talk to.** Built in Flutter for the
Mobile Application Development course by **Group 18**:

| Name | Roll number |
| --- | --- |
| Muhammad Bilal | BSCS25073 |
| Aaiz Ahmad | BSCS25083 |
| Ahmar Hammad | BSCS25097 |

ASL Coms reads fingerspelling from the camera with an on-device model,
speaks and listens for the user, warns about sounds the user cannot hear,
and carries chats and video calls with live captions in both directions.

<p>
  <img src="screenshots/01_translate.png" width="200" alt="Live Translator">
  <img src="screenshots/02_dictionary.png" width="200" alt="ASL Dictionary">
  <img src="screenshots/03_sign_detail.png" width="200" alt="Sign detail for K">
  <img src="screenshots/04_learn.png" width="200" alt="Learn">
</p>
<p>
  <img src="screenshots/05_connect.png" width="200" alt="Communication Hub">
  <img src="screenshots/06_chat.png" width="200" alt="Chat with delivery ticks">
  <img src="screenshots/07_call.png" width="200" alt="Video call">
  <img src="screenshots/07b_call_captions.png" width="200" alt="Live captions in a call">
</p>
<p>
  <img src="screenshots/08_incoming_call.png" width="200" alt="Incoming call">
  <img src="screenshots/09_sos.png" width="200" alt="SOS">
  <img src="screenshots/10_alerts.png" width="200" alt="Sound alerts">
  <img src="screenshots/11_alert.png" width="200" alt="A flashing alert">
</p>

*The screenshots are drawn by `tool/screenshots_test.dart` from the real
app (see [Screenshots](#screenshots)). The camera does not exist there, so
the camera boxes show their "off" state, and in the call the "video" of
both people is a letter photo.*

---

## What it does

| Tab | Features |
| --- | --- |
| **Translate** | Live camera reads fingerspelled letters (MobileNetV2, on the phone); a letter held still for a moment is typed, plus the space and delete signs; word suggestions; situation phrases; **Speak** (text to speech); the hearing person answers by typing or **talking** (speech to text); Show large; Share to chat; Save. |
| **Learn** | Lessons, multiple-choice and reverse quizzes with photos, progress and weakest signs, and **Camera Practice** that checks your sign against the target letter. |
| **Dictionary** | 46 signs (A–Z with photos, 20 everyday words), search, filters, favourites, handshape notes and steps, step-by-step replay, Compare look-alike letters, **Find by Camera**. |
| **Connect** | Accounts on the ASL Coms server, contacts, presence, chat with delivery ticks and an offline outbox, sign cards and saved phrases, and **voice and video calls** (WebRTC) with **live captions both ways**: the hearing person's speech becomes text on the deaf person's screen, and the deaf person's signs are read by the call camera, confirmed and shared. |
| **SOS** | I AM DEAF badge, quick phrases, big flippable message, Speak, fingerspelling slideshow, **Call 1122 / 15** and **Text the emergency contact**. |
| **Alerts** | Listens for smoke alarms, sirens, the doorbell, knocking, a crying baby and shouting (YAMNet, on the phone) on every tab; flashes the screen, buzzes at the chosen strength and can blink the torch. |
| **Profile** | Name, hearing status, badge text, emergency contact, speech language (en-US / ur-PK) and rate, developer mode (model confidence and latency), sign-out. |

Everything is saved on the phone (`shared_preferences`); the chats can be
read offline.

---

## Getting started

### Prerequisites

| Tool | Version used |
| --- | --- |
| Flutter | 3.47.5 (stable) |
| Dart | 3.13.4 |
| Android SDK | platform 37 installed (the app compiles against API 37; runs on API 24+) |
| JDK | 17 (the one inside Android Studio works) |
| A phone or emulator | Android 7.0 (API 24) or newer, with a camera and a microphone |

### Run the app

```sh
flutter pub get
flutter run
```

The camera, microphone and call features need a real phone; the emulator has
no usable camera for sign reading.

### Run the server (for Connect and calls)

The **Connect** tab and calls need the ASL Coms server, a small Dart program
in `server/`. Run it on a laptop on the same Wi-Fi as the phones:

```sh
cd server
dart pub get
dart run bin/server.dart          # port 8080, data saved in server/data/db.json
```

It prints the address to type into **Server address** on the Connect
sign-in page, for example `ws://192.168.1.20:8080/ws` (the Android emulator
uses `ws://10.0.2.2:8080/ws`). The address can also be built in:

```sh
flutter run --dart-define=ASL_SERVER=ws://192.168.1.20:8080/ws
```

If a phone cannot connect, open `http://<laptop IP>:8080/` in its browser:
it should say "ASL Coms server". If it does not, allow port 8080 through the
laptop's firewall. Protocol details: [`server/README.md`](server/README.md).

### Calls across networks

Calls go straight from phone to phone (WebRTC) and use a public STUN server
to find each other. Two phones on very strict networks (some mobile
carriers) may also need a TURN relay, which is passed at build time:

```sh
flutter run --dart-define=ASL_TURN_URL=turn:turn.example.com:3478 \
            --dart-define=ASL_TURN_USER=user --dart-define=ASL_TURN_PASS=secret
```

---

## Building

```sh
flutter build apk --release --split-per-abi
# build/app/outputs/flutter-apk/app-arm64-v8a-release.apk  (~56 MB, most phones)
```

A single APK for every phone (`flutter build apk --release`) is about 133 MB,
because it carries the LiteRT and WebRTC libraries for four CPU types.

### Release signing

Release builds are signed with the key described in `android/key.properties`.
That file and the keystore are **never committed** (see `android/.gitignore`).
To make your own:

```sh
# keytool comes with the JDK, for example inside Android Studio:
#   /Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool
keytool -genkeypair -keystore android/app/upload-keystore.jks -storetype JKS \
        -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

then create `android/key.properties`:

```properties
storeFile=upload-keystore.jks
storePassword=<the password you chose>
keyAlias=upload
keyPassword=<the password you chose>
```

**Back up both files somewhere safe.** An app signed with a lost key can
never be updated. Without `key.properties` a release build still works but
is signed with the debug key, and Gradle prints a warning saying so.

---

## Permissions

| Permission | Why |
| --- | --- |
| `CAMERA` | Reading signs (Translate, Camera Practice, Find by Camera), video calls, the torch of alerts |
| `RECORD_AUDIO` | Sound alerts, speech to text, calls |
| `INTERNET`, `ACCESS_NETWORK_STATE` | The ASL Coms server and calls |
| `MODIFY_AUDIO_SETTINGS` | Switching calls between the earpiece and the loudspeaker |
| `VIBRATE`, `FLASHLIGHT` | Alerts and the ringing of incoming calls |
| `BLUETOOTH` (Android 11 and older) | Call audio on a Bluetooth headset (added by `flutter_webrtc`) |

Camera, microphone and speech are asked for at the moment they are first
needed. Refusing shows what the feature needs and an **Allow** or **Open
settings** button. Nothing is recorded or uploaded: frames and audio are
processed on the phone and thrown away. Calls and SOS never dial or text by
themselves: they open the phone's dialler or SMS app with everything filled
in, and the user presses call or send.

---

## Tests

```sh
flutter analyze                       # no issues
flutter test                          # 284 tests
cd server && dart test                # 17 server tests
```

* Plugins (camera permission, TTS, STT, vibration, torch, microphone, dialler)
  are faked in `test/platform_fakes.dart`, installed before every test by
  `test/flutter_test_config.dart`.
* The Connect and call tests run the **real server logic** from `server/`
  in memory (`test/server_harness.dart`), so they check the real protocol.
* `test/sign_classifier_test.dart`, `test/sound_detection_test.dart` and
  `test/call_pipeline_test.dart` run the **real models** on the computer.
* `test/layout_test.dart` draws every page on 320×568, 360×800 and 412×915
  screens and at 1.5× and 2× system text.

What only a real phone can check is listed, step by step, in
[`DEVICE_TESTING.md`](DEVICE_TESTING.md).

### Screenshots

```sh
flutter test tool/screenshots_test.dart     # writes screenshots/*.png
```

---

## Project structure

```
lib/
  main.dart, app.dart        start-up: load the saved data, then the app
  data/                      stores (shared_preferences), sign content, phrases
  models/                    Sign, Contact, ChatMessage, CallRecord, …
  services/                  camera → model, speech, sound alerts, server, calls
  screens/                   one folder per tab, plus shell/ and shared/
  widgets/                   reusable widgets (SignImage, SignCameraView, …)
  theme/                     colours, motion, the one ThemeData
assets/models/               the two TFLite models, labels and licences
assets/signs/                photos of the 26 letters and their licence
server/                      the ASL Coms WebSocket server (Dart)
test/                        unit, widget and integration tests
tool/screenshots_test.dart   draws the README screenshots
```

State management is plain `StatefulWidget` + `setState()`, singleton stores
and Flutter's own `ValueNotifier`. No state-management package is used.

* [`context.md`](context.md): the full architecture and design rules.
* [`progress.md`](progress.md): what was built in each phase, and how it was checked.
* [`LECTURE_MAP.md`](LECTURE_MAP.md): where each course topic appears in the code.
* [`docs/Group18_ASM1.pdf`](docs/Group18_ASM1.pdf): assignment 01, the original
  wireframes and storyboards the app was built from.

---

## Known limitations

* **Words mode** is not available: the sign model reads the 26 letters (plus space
  and delete) only. Words are fingerspelled.
* The sign model has 28 classes and no "nothing" class; a guess below 85%
  confidence counts as "no hand".
* **Sound alerts and calls only work while the app is open.** There is no
  background service and no push notification.
* **Speech to text during a call** needs the phone to let the call and the speech
  recogniser share the microphone; some Android phones do not. The in-call chat is
  the fallback.
* The 20 word signs have written steps but no photos.
* The server uses plain `ws://` and keeps its data in one JSON file. That's fine on a
  home or lab Wi-Fi; put it behind TLS (`wss://`) before using it on the internet.
* iOS is configured (usage texts, Podfile permission flags) but was not built or
  tested; Android is the target platform.

---

## Credits and licences

* **Fingerspelling model** and **letter photos**:
  [priyanka-maz/sign-language-detection](https://github.com/priyanka-maz/sign-language-detection),
  MIT licence. See `assets/models/LICENSE_model.txt` and `assets/signs/LICENSE_signs.txt`.
* **YAMNet** sound classifier and its AudioSet labels: Google, Apache 2.0.
  See `assets/models/LICENSE_yamnet.txt`.
* Flutter packages: `camera`, `flutter_litert`, `flutter_tts`, `speech_to_text`,
  `permission_handler`, `record`, `vibration`, `torch_light`,
  `web_socket_channel`, `url_launcher`, `flutter_webrtc`, `shared_preferences`.
  Each is under its own licence on pub.dev.
* Handshape notes and steps follow standard ASL as taught to beginners, written by
  the team for this app.
