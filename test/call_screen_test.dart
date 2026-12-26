// Tests for calls, against the real ASL Coms server logic in memory
// (server_harness.dart) and a pretend WebRTC (call_fakes.dart). Sara's
// phone is a RawClient: it answers, declines, sends captions and hangs up
// by sending the same signals a real phone would.
//
// Covered: calling and being called, ringing on any tab, decline, busy, no
// answer, an offline contact, a refused microphone, a dropped connection,
// ICE relay, live captions both ways (speech lines that grow in place and
// confirmed sign drafts), the buttons, the in-call chat, the call record,
// the transcript in the chat, and the sound alerts giving the microphone
// to the call and getting it back.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/app.dart';
import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/models/call_record.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/screens/connect/call_screen.dart';
import 'package:final_project/screens/connect/chat_screen.dart';
import 'package:final_project/screens/connect/incoming_call_screen.dart';
import 'package:final_project/services/call_service.dart';
import 'package:final_project/services/sound_detection_service.dart';

import 'call_fakes.dart';
import 'platform_fakes.dart';
import 'server_harness.dart';
import 'test_helpers.dart';

void main() {
  late TestServer server;
  late DemoPeople people;

  setUp(() {
    clearAllStores();
    server = TestServer();
    PlatformFakes.permissionAnswer = permissionGranted;
  });

  /// The contact Sara, as the app knows her.
  Contact sara() => ChatStore.instance.findContact(people.sara.userId)!;

  /// The last call signal Sara's phone received, or an empty map.
  Map<String, dynamic> lastSignalToSara([String? kind]) {
    List<Map<String, dynamic>> signals = people.sara.events('signal');
    for (Map<String, dynamic> signal in signals.reversed) {
      Map<String, dynamic> data = Map<String, dynamic>.from(
        signal['data'] as Map,
      );
      if (kind == null || data['kind'] == kind) {
        return data;
      }
    }
    return {};
  }

  /// Sara's phone sends one call signal to the app.
  void saraSignals(Map<String, dynamic> data) {
    people.sara.request('signal', {
      'to': AuthStore.instance.userId,
      'data': data,
    });
  }

  /// Pushes [page] over an empty home page, the way the app opens the
  /// call screen, so the page can close itself.
  Future<void> pushPage(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(wrapPage(const SizedBox.shrink()));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (BuildContext context) => page));
    await tester.pumpAndSettle();
  }

  /// Signs in, then opens a call to Sara and lets it ring.
  Future<void> callSara(WidgetTester tester, {bool isVideo = true}) async {
    useTallTestScreen(tester);
    people = await signInToDemo(server);
    await pushPage(tester, CallScreen(contact: sara(), isVideo: isVideo));
  }

  /// Sara's phone answers the ringing call.
  Future<void> saraAnswers(WidgetTester tester) async {
    Map<String, dynamic> offer = lastSignalToSara('offer');
    saraSignals({
      'kind': 'answer',
      'callId': offer['callId'],
      'sdp': {'sdp': 'sara-answer', 'type': 'answer'},
    });
    saraSignals({
      'kind': 'ice',
      'callId': offer['callId'],
      'candidate': {'candidate': 'candidate:sara', 'sdpMid': '0'},
    });
    await tester.pumpAndSettle();
  }

  /// Ends the call from the app and waits for the page to close.
  Future<void> endCall(WidgetTester tester) async {
    await tester.tap(find.text('End call'));
    await tester.pumpAndSettle();
  }

  group('calling', () {
    testWidgets('a video call rings, connects, counts and ends', (
      WidgetTester tester,
    ) async {
      await callSara(tester);

      expect(find.text('Video call'), findsOneWidget);
      expect(find.text('Sara · Calling…'), findsOneWidget);
      Map<String, dynamic> offer = lastSignalToSara('offer');
      expect(offer['isVideo'], isTrue);
      expect(offer['sdp'], {'sdp': 'fake-offer', 'type': 'offer'});
      expect(lastFakeMedia!.sendsVideo, isTrue);
      // The app's network candidate was relayed to Sara.
      expect(
        lastSignalToSara('ice')['candidate']['candidate'],
        contains('fake'),
      );

      await saraAnswers(tester);
      expect(find.text('Sara · Connected · 00:00'), findsOneWidget);
      expect(find.text('Remote video'), findsOneWidget);
      expect(find.text('My video'), findsOneWidget);
      // Sara's candidate reached the WebRTC side.
      expect(
        lastFakeMedia!.addedCandidates.single['candidate'],
        'candidate:sara',
      );

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Sara · Connected · 00:03'), findsOneWidget);

      await endCall(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(lastSignalToSara('hangup'), isNotEmpty);
      expect(lastFakeMedia!.isClosed, isTrue);

      CallRecord record = ChatStore.instance.callRecords.single;
      expect(record.isOutgoing, isTrue);
      expect(record.isVideo, isTrue);
      expect(record.durationSeconds, greaterThanOrEqualTo(3));
      // The caller posts the summary, and it reached Sara's phone.
      Map<String, dynamic> summary = people.sara
          .events('message')
          .last['message'];
      expect(summary['type'], messageTypeCallSummary);
      expect(summary['callDurationSeconds'], greaterThanOrEqualTo(3));
      CallService.instance.reset();
    });

    testWidgets('a voice call sends no video and shows the avatar', (
      WidgetTester tester,
    ) async {
      await callSara(tester, isVideo: false);
      expect(find.text('Voice call'), findsWidgets);
      expect(lastSignalToSara('offer')['isVideo'], isFalse);
      expect(lastFakeMedia!.sendsVideo, isFalse);
      expect(find.text('Remote video'), findsNothing);
      await endCall(tester);
    });

    testWidgets('a declined call says so and closes by itself', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      saraSignals({
        'kind': 'decline',
        'callId': lastSignalToSara('offer')['callId'],
      });
      await tester.pump();
      await tester.pump();
      expect(find.text('Sara declined the call'), findsOneWidget);

      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
      expect(find.byType(CallScreen), findsNothing);
      expect(ChatStore.instance.callRecords.single.durationSeconds, 0);
      // An unanswered call leaves no summary in the chat.
      expect(
        ChatStore.instance
            .messagesFor(people.sara.userId)
            .where((ChatMessage m) => m.type == messageTypeCallSummary),
        isEmpty,
      );
    });

    testWidgets('a busy contact says so', (WidgetTester tester) async {
      await callSara(tester);
      saraSignals({
        'kind': 'busy',
        'callId': lastSignalToSara('offer')['callId'],
      });
      await tester.pump();
      await tester.pump();
      expect(find.text('Sara is in another call'), findsOneWidget);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
    });

    testWidgets('nobody answering for 30 seconds ends the call', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await tester.pump(const Duration(seconds: 31));
      expect(find.text('No answer'), findsOneWidget);
      expect(lastSignalToSara('hangup'), isNotEmpty);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
    });

    testWidgets('an offline contact cannot be called', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      people = await signInToDemo(server);
      people.sara.connection.close();
      await pushPage(tester, CallScreen(contact: sara(), isVideo: true));
      expect(find.text('Sara is offline'), findsOneWidget);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
    });

    testWidgets('a refused microphone explains what to do', (
      WidgetTester tester,
    ) async {
      PlatformFakes.permissionAnswer = permissionDenied;
      await callSara(tester);
      expect(
        find.text('Calls need the microphone. Allow it in Settings.'),
        findsOneWidget,
      );
      expect(people.sara.events('signal'), isEmpty);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
    });

    testWidgets('a lost connection ends the call honestly', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);
      lastFakeMedia!.failConnection();
      await tester.pump();
      expect(find.text('The connection was lost'), findsOneWidget);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
    });

    testWidgets('Sara hanging up ends the call on this phone', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);
      saraSignals({
        'kind': 'hangup',
        'callId': lastSignalToSara('offer')['callId'],
      });
      await tester.pump();
      await tester.pump();
      expect(find.text('Sara ended the call'), findsOneWidget);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();
      expect(find.byType(CallScreen), findsNothing);
    });
  });

  group('captions', () {
    testWidgets('Sara\'s speech appears and grows in place', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);
      String callId = lastSignalToSara('offer')['callId'];
      expect(find.text('Live captions'), findsOneWidget);

      saraSignals({
        'kind': 'caption',
        'callId': callId,
        'id': 'v1',
        'source': 'speech',
        'text': 'Hi Aaiz',
        'final': false,
      });
      await tester.pump();
      await tester.pump();
      expect(find.text('Sara (speech): Hi Aaiz'), findsOneWidget);

      saraSignals({
        'kind': 'caption',
        'callId': callId,
        'id': 'v1',
        'source': 'speech',
        'text': 'Hi Aaiz, how are you?',
        'final': true,
      });
      await tester.pump();
      await tester.pump();
      expect(find.text('Sara (speech): Hi Aaiz, how are you?'), findsOneWidget);
      expect(find.text('Sara (speech): Hi Aaiz'), findsNothing);
      expect(CallService.instance.captions.value, hasLength(1));
      await endCall(tester);
    });

    testWidgets('a confirmed sign draft reaches Sara and the transcript', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);
      expect(find.text('My signs'), findsOneWidget);

      await tester.tap(find.text('Confirm & Share'));
      await tester.pump();
      expect(find.text('The draft is empty'), findsOneWidget);
      await clearSnackBars(tester);

      await tester.enterText(find.byType(TextField).first, 'HELLO');
      await tester.pump();
      expect(find.textContaining('Draft ready'), findsOneWidget);
      await tester.tap(find.text('Confirm & Share'));
      await tester.pumpAndSettle();
      expect(find.text('You (signs): HELLO'), findsOneWidget);
      expect(find.textContaining('Sent ✓'), findsOneWidget);

      Map<String, dynamic> caption = lastSignalToSara('caption');
      expect(caption['source'], 'signs');
      expect(caption['text'], 'HELLO');

      saraSignals({
        'kind': 'caption',
        'callId': lastSignalToSara('offer')['callId'],
        'id': 'v1',
        'source': 'speech',
        'text': 'Hello to you too',
        'final': true,
      });
      await tester.pumpAndSettle();
      List<String> transcript = CallService.instance.transcript();
      expect(transcript[0], endsWith('You (signs): HELLO'));
      expect(transcript[1], endsWith('Sara (speech): Hello to you too'));

      await endCall(tester);
      List<ChatMessage> thread = ChatStore.instance.messagesFor(
        people.sara.userId,
      );
      ChatMessage summary = thread.lastWhere(
        (ChatMessage m) => m.type == messageTypeCallSummary,
      );
      expect(summary.transcriptLines, hasLength(2));
    });

    testWidgets('voice captions say when speech to text is missing', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);

      await tester.ensureVisible(find.text('Caption my voice'));
      await tester.tap(find.text('Caption my voice'));
      await tester.pumpAndSettle();
      expect(
        find.text('Speech to text is not available on this phone'),
        findsOneWidget,
      );
      SwitchListTile toggle = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Caption my voice'),
      );
      expect(toggle.value, isFalse);
      await clearSnackBars(tester);
      await endCall(tester);
    });
  });

  group('buttons', () {
    testWidgets('mic, video, flip, signs and captions really switch', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);

      await tester.tap(find.text('Mic On'));
      await tester.pump();
      expect(find.text('Mic Off'), findsOneWidget);
      expect(lastFakeMedia!.isMicrophoneOn, isFalse);

      await tester.tap(find.text('Video On'));
      await tester.pump();
      expect(find.text('Video Off'), findsOneWidget);
      expect(lastFakeMedia!.isCameraOn, isFalse);
      expect(find.text('Camera off'), findsOneWidget);

      await tester.tap(find.text('Flip'));
      await tester.pump();
      expect(lastFakeMedia!.cameraSwitches, 1);
      expect(find.text('Camera is coming soon'), findsNothing);

      await tester.tap(find.text('Signs: On'));
      await tester.pump();
      expect(find.text('My signs'), findsNothing);

      await tester.tap(find.text('Captions: On'));
      await tester.pump();
      expect(find.text('Live captions'), findsNothing);
      await endCall(tester);
    });

    testWidgets('the in-call chat reaches Sara and the transcript', (
      WidgetTester tester,
    ) async {
      await callSara(tester);
      await saraAnswers(tester);

      await tester.tap(find.text('Chat during call'));
      await tester.pumpAndSettle();
      expect(find.textContaining('You: Yes, at the library.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'I can see you');
      await tester.tap(find.byTooltip('Send in call'));
      await tester.pumpAndSettle();

      expect(
        people.sara.events('message').last['message']['text'],
        'I can see you',
      );
      expect(
        CallService.instance.transcript().last,
        endsWith('You (chat): I can see you'),
      );
      await endCall(tester);
    });

    testWidgets('the chat call buttons open the call screen', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      people = await signInToDemo(server);
      await tester.pumpWidget(wrapPage(ChatScreen(contact: sara())));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Video call'));
      await tester.pumpAndSettle();
      expect(find.byType(CallScreen), findsOneWidget);
      expect(lastSignalToSara('offer')['isVideo'], isTrue);
      await endCall(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
    });
  });

  group('being called', () {
    /// Opens the whole app signed in, then Sara calls.
    Future<String> saraCalls(WidgetTester tester, {bool isVideo = true}) async {
      useTallTestScreen(tester);
      people = await signInToDemo(server);
      await tester.pumpWidget(const AslComsApp());
      await tester.pumpAndSettle();
      String callId = 'call-from-sara';
      saraSignals({
        'kind': 'offer',
        'callId': callId,
        'isVideo': isVideo,
        'sdp': {'sdp': 'sara-offer', 'type': 'offer'},
      });
      // Sara's candidate arrives before the user even answers; it waits.
      saraSignals({
        'kind': 'ice',
        'callId': callId,
        'candidate': {'candidate': 'candidate:early', 'sdpMid': '0'},
      });
      // The ringing page slides in; its first frame is built offstage.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      return callId;
    }

    testWidgets('a call rings on any tab and can be answered', (
      WidgetTester tester,
    ) async {
      await saraCalls(tester);
      expect(find.byType(IncomingCallScreen), findsOneWidget);
      expect(find.text('Sara'), findsOneWidget);
      expect(find.text('Incoming video call'), findsOneWidget);

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(find.byType(CallScreen), findsOneWidget);
      expect(find.text('Sara · Connected · 00:00'), findsOneWidget);
      expect(lastSignalToSara('answer')['sdp'], {
        'sdp': 'fake-answer',
        'type': 'answer',
      });
      // The early candidate was applied once the offer was.
      expect(
        lastFakeMedia!.addedCandidates.single['candidate'],
        'candidate:early',
      );

      saraSignals({'kind': 'hangup', 'callId': 'call-from-sara'});
      await tester.pump();
      await tester.pump();
      expect(find.text('Sara ended the call'), findsOneWidget);
      await tester.pump(callEndedPause);
      await tester.pumpAndSettle();

      CallRecord record = ChatStore.instance.callRecords.single;
      expect(record.isOutgoing, isFalse);
      // Only the caller posts the summary, so it is not here twice.
      expect(
        people.sara
            .events('message')
            .where(
              (Map<String, dynamic> e) =>
                  e['message']['type'] == messageTypeCallSummary,
            ),
        isEmpty,
      );
    });

    testWidgets('Decline tells the caller', (WidgetTester tester) async {
      await saraCalls(tester, isVideo: false);
      expect(find.text('Incoming voice call'), findsOneWidget);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.byType(IncomingCallScreen), findsNothing);
      expect(lastSignalToSara('decline')['callId'], 'call-from-sara');
    });

    testWidgets('the caller giving up closes the ringing screen', (
      WidgetTester tester,
    ) async {
      await saraCalls(tester);
      saraSignals({'kind': 'hangup', 'callId': 'call-from-sara'});
      await tester.pumpAndSettle();
      expect(find.byType(IncomingCallScreen), findsNothing);
      expect(find.text('Missed call from Sara'), findsOneWidget);
      expect(ChatStore.instance.callRecords.single.durationSeconds, 0);
      await clearSnackBars(tester);
    });

    testWidgets('a second caller hears busy', (WidgetTester tester) async {
      await saraCalls(tester);
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      people.hamza.request('signal', {
        'to': AuthStore.instance.userId,
        'data': {
          'kind': 'offer',
          'callId': 'call-from-hamza',
          'isVideo': false,
          'sdp': {'sdp': 'x', 'type': 'offer'},
        },
      });
      await tester.pumpAndSettle();
      Map<String, dynamic> reply = Map<String, dynamic>.from(
        people.hamza.events('signal').last['data'] as Map,
      );
      expect(reply['kind'], 'busy');
      expect(find.byType(IncomingCallScreen), findsNothing);
      await endCall(tester);
    });
  });

  testWidgets('the sound alerts lend the microphone to the call', (
    WidgetTester tester,
  ) async {
    AlertStore.instance.isListening = true;
    await SoundDetectionService.instance.start();
    expect(
      SoundDetectionService.instance.status.value,
      SoundListeningStatus.listening,
    );

    await callSara(tester);
    expect(
      SoundDetectionService.instance.status.value,
      SoundListeningStatus.paused,
    );
    await saraAnswers(tester);
    await endCall(tester);
    expect(
      SoundDetectionService.instance.status.value,
      SoundListeningStatus.listening,
    );
    await SoundDetectionService.instance.stop();
  });
}
