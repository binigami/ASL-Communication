# ASL Coms server

The real-time server of the ASL Coms app (Group 18): accounts, contacts,
presence, chat with delivery receipts, and the call-signalling relay that
the WebRTC calls use. Plain Dart: one `dart:io` WebSocket server plus one
dependency, `crypto`, for password hashing.

## Run it

```sh
cd server
dart pub get
dart run bin/server.dart            # port 8080, data saved in data/db.json
```

It prints the address to type into the app's **Server address** field
(Connect tab → sign-in page):

- Android emulator: `ws://10.0.2.2:8080/ws`
- A phone on the same Wi-Fi as the laptop: `ws://<laptop IP>:8080/ws`

Open `http://<laptop IP>:8080/` in the phone's browser to check that the
phone can reach the server (it answers "ASL Coms server"). If it cannot,
allow port 8080 through the laptop's firewall.

## Test it

```sh
dart test
```

## Protocol

JSON text frames on `/ws`. Requests carry an `id`; each gets a
`{"type": "reply", "id": …, "ok": true|false, …}` answer.

| Request | Fields | Reply |
| --- | --- | --- |
| `register` | name, email, password, hearingStatus | user, token |
| `login` | email, password | user, token |
| `resume` | token | user, token |
| `logout` | token | — |
| `sync` | — | contacts, messages |
| `addContact` | email | contact |
| `send` | to, clientId, message {type, text, signId, replyToText, callDurationSeconds, isVideoCall, transcriptLines} | message |
| `signal` | to, data | — |
| `ping` | — | — |

Pushed events: `message`, `delivered`, `presence`, `contactAdded`, `signal`.

Passwords are stored as PBKDF2-HMAC-SHA256 hashes with a random salt.
Traffic is plain `ws://`, which is fine on a home or lab Wi-Fi; put the
server behind TLS (`wss://`) before using it over the internet.
