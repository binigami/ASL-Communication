# ASL Coms — Real-Device Test Script

Everything the automated tests cannot check, in one pass. It needs a laptop
and **two Android phones** (Android 7.0 / API 24 or newer) on the same Wi-Fi.
Tick each box; write down the phone model next to anything that fails.

Phone A: ______________________ (Android __)  ·  Phone B: ______________________ (Android __)

---

## 0. Set-up

- [ ] Laptop: `cd server && dart pub get && dart run bin/server.dart`. Note the
      "Phone on Wi-Fi" address it prints: `ws://______________:8080/ws`.
- [ ] On both phones, open `http://<laptop IP>:8080/` in the browser and check it says
      "ASL Coms server". If it doesn't, allow port 8080 through the laptop firewall.
- [ ] Install the app on both phones: `flutter install`, or
      `adb install build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.
- [ ] Profile on Phone A: hearing status **Deaf**. On Phone B: **Hearing**.

## 1. Translate (camera, sign model, speech)

- [ ] Start → the camera permission is asked; **Don't allow** → "Camera permission
      needed" and an **Allow** button. Allow → the live preview appears.
- [ ] Deny twice ("don't ask again") → **Open settings** works, and coming back turns the
      camera on.
- [ ] The preview is **upright** on the front camera and after **Flip camera**.
- [ ] Sign A, B, C, L, Y inside the square: each is typed once after about half a
      second. Hold a letter: it is not typed again until you relax your hand.
- [ ] Sign the space and delete signs: a space is added and a letter is removed.
- [ ] Developer mode (Profile) shows label · confidence · latency. Latency: ____ ms.
- [ ] **Speak** reads the message aloud (English). Switch the Profile to Urdu (ur-PK)
      and try again: works / "not available" (write down which).
- [ ] The reply microphone writes down a spoken sentence live; the red stop icon shows
      while it listens.
- [ ] Switch to another tab → the camera light goes off. Come back → it comes back on.
- [ ] Home button with the camera on → the camera light goes off.

## 2. Learn and Dictionary

- [ ] Learn → Camera Practice: "Turn camera on", sign the target letter →
      "Correct! That is K." Sign another letter → "That looks like …".
- [ ] Dictionary → Find by Camera: sign a letter → its page opens; back → the camera
      comes back on.
- [ ] Letter photos appear in the dictionary grid, the detail page, lessons and quizzes.
- [ ] Words: Replay walks through the three steps under the picture.

## 3. Sound alerts

- [ ] Alerts → Start listening → the microphone permission is asked; the meter moves
      when you talk.
- [ ] Play a **smoke alarm** sound (a YouTube video from another phone or a laptop, at
      normal volume, 1–2 m away) → the flashing alert opens within about 2 s.
      ✔ / ✘ ______
- [ ] The same for **siren** ______, **doorbell** ______, **knocking** ______,
      **baby crying** ______ and **shouting** ______.
- [ ] Ordinary talking and music for one minute do **not** open an alert.
- [ ] The alert opens on another tab too (for example while on Dictionary).
- [ ] The vibration slider changes how strongly the phone buzzes (Light / Medium / Strong).
- [ ] Flashlight on → the torch blinks with the screen and goes off when you dismiss it.
      Try it at the Fast flash speed too.
- [ ] Developer mode shows "Hearing: …". If alerts are too eager or too shy, write down
      the scores and adjust `soundRules` in `lib/services/sound_event_detector.dart`.

## 4. Connect (server, chat)

- [ ] Phone A: Create account (server address from step 0). Phone B: create another one.
- [ ] A adds B by email → B appears on A's list **and** A appears on B's list by itself.
- [ ] Online dots: green on both. Close the app on B → A sees "Last seen hh:mm".
- [ ] A sends a text: one tick, then two ticks as soon as it is on B. B sees it appear
      without touching anything.
- [ ] Wi-Fi off on A, send a message → a clock icon and "Reconnecting…". Wi-Fi on → it
      sends by itself and turns into two ticks.
- [ ] Share a sign card (Attach) and a saved phrase; Translate → Share to chat;
      Dictionary → Send to chat. All arrive on B.
- [ ] Restart the server → both phones reconnect by themselves.
- [ ] Sign out on A → its chats are gone; signing in again brings them back from the
      server.

## 5. Calls

- [ ] A video-calls B → B rings on **any tab** (pulsing ring + buzzing). Accept → both see
      each other; the timer counts.
- [ ] Mic Off / Video Off / Flip work, and the other phone sees the change.
- [ ] **Signs → captions**: on A (Deaf), sign letters → they fill the draft → Confirm &
      Share → B sees "Aaiz (signs): …".
- [ ] **Voice → captions**: on B (Hearing), "Caption my voice" on, talk → A sees the
      sentence grow live.
      ✔ works / ✘ captions stay empty (this phone can't share the microphone between
      the call and speech recognition; note the model).
- [ ] End the call on either phone → both close; the chat on A shows the call summary
      with the transcript; both Calls tabs list the call.
- [ ] Decline, and let it ring 30 s ("No answer"); call a phone that is already in a
      call ("is in another call").
- [ ] A voice call: the camera light comes on only while "Signs" is on (the camera is
      read, not sent).
- [ ] Across networks: B on mobile data, A on Wi-Fi. Connects ✔ / never connects ✘
      (if ✘, the network needs a TURN relay, see README "Calls across networks").
- [ ] Bluetooth headset: call audio goes to it.

## 6. SOS and Profile

- [ ] SOS → Emergency → "Call 1122" opens the dialler with 1122 filled in (do **not**
      press call); "Call 15" the same.
- [ ] Save an emergency contact on Profile → "Text <name>" opens the SMS app with
      "I am deaf and need help." filled in.
- [ ] Speak reads the SOS message aloud; Flip 180° and Full screen work.

## 7. Everywhere

- [ ] Android settings → Display → font size **largest**: every tab and the call screen
      still fit, with nothing cut off.
- [ ] TalkBack on: the letter photos, the online dots, the delivery ticks and new
      captions are read out.
- [ ] Kill the app and reopen it: profile, favourites, phrases, quiz progress, alert
      settings and the sign-in are all still there.

Tester: ____________  Date: ____________
