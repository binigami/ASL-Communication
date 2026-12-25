# ASL Coms — Project Context (Source of Truth)

## 1. Identity & Team (Group 18)
- **App Name:** ASL Coms
- **Course:** Mobile Application Development (Flutter & Dart)
- **Team Members:**
  - Muhammad Bilal (BSCS25073)
  - Aaiz Ahmad (BSCS25083)
  - Ahmar Hammad (BSCS25097)
- **Mission:** Eliminate everyday communication barriers for deaf and hard-of-hearing individuals using real-time ASL translation, accessible calling with subtitles, learning tools, emergency communication, and environmental sound alerts.
- **Origin:** Evolved from our 1st-place XR Hackathon 3.0 ASL Translation project (29 classes: A-Z, space, del, nothing; 87,000 Kaggle images; MobileNetV2).

## 2. Approved Technical Architecture
- **Framework:** Flutter (Dart 3, Material 3, null safety) — primary target: Android physical device.
- **Coding Style (Evaluation-Ready):**
  - Simple, readable Dart using `StatefulWidget` + `setState()` (NO Riverpod, Bloc, Provider, or GetX).
  - Plain Dart singleton service classes for shared logic (TTS, STT, ML, WebSockets, Calls).
  - Built-in Flutter animations & microinteractions (`AnimatedContainer`, `AnimatedSwitcher`, `Hero`, `TweenAnimationBuilder`) for a premium UI.
  - Every file starts with a short header comment and keeps `build()` split into small helper methods.
- **On-Device ML:**
  - Sign Recognition: `flutter_litert` running MobileNetV2 `.tflite` (29-class fingerspelling; "Words" mode clearly marked coming soon; user confirms recognized text before sharing/speaking).
  - Sound Alerts: `flutter_litert` running YAMNet `.tflite` (smoke/fire alarm, siren, doorbell, knocking, baby crying, shouting).
- **Real-Time Communication (Professor Approved):**
  - WebSockets (`web_socket_channel`) for real-time signaling, chat, and presence.
  - WebRTC (`flutter_webrtc`) for P2P voice/video calls with bidirectional live subtitles (speech-to-text captions for the deaf user + real-time sign recognition subtitles for the hearing user).
- **Local Storage:** `shared_preferences` (profile, saved phrases, favorites, quiz progress, sound log).

## 3. Six Master Screens (Bottom Navigation)
1. **Translate (Front Page):** Live camera ASL fingerspelling translator, prediction smoother, word suggestions, TTS playback, hearing-person STT reply mic, full-screen large text.
2. **Connect:** Contacts, real-time WebSocket chat, ASL card sharing, and WebRTC voice/video calls with live subtitles & in-call chat.
3. **Learn:** Lessons, interactive multiple-choice & reverse quizzes, live camera letter practice, and progress tracking.
4. **Dictionary:** Searchable, filterable 3-column ASL sign grid, step-by-step detail viewer, side-by-side look-alike comparison, favorites, and camera lookup.
5. **SOS:** High-contrast "I AM DEAF" ID badge, auto-scaled message canvas with 180-degree flip and ASL fingerspelling slideshow, color-coded quick phrases, and Pakistan emergency shortcuts (1122 Rescue, 15 Police, SMS).
6. **Alerts:** Environmental sound monitor with live amplitude meter, full-screen flashing overlay, vibration, torch blink, and sound history log.

## 4. Visual Design Tokens
- Header Gradient: `#1B3A3D` -> `#2C5559`
- Primary Accent: `#3B8689` | Primary Dark: `#1F4A4D`
- Background: `#F4F6F6` | Surface Cards: `#FFFFFF` | Borders: `#D9DEDF`
- Text Primary: `#16211F` | Text Muted: `#5F6B6A`
- Semantic: Danger/SOS `#C62828` | Success `#2E7D32` | Warning `#F9A825`