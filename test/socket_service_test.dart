// Unit tests for the app's side of the server connection: reading the
// server address, request and reply, reconnecting with backoff, request
// time-outs, and turning the server's JSON into contacts and messages.

import 'dart:async';
import 'dart:io';

import 'package:asl_coms_server/asl_coms_server.dart';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/services/connect_service.dart';
import 'package:final_project/services/socket_service.dart';

import 'server_harness.dart';
import 'test_helpers.dart';

/// A transport that never answers, to test time-outs.
class SilentTransport implements SocketTransport {
  final StreamController<String> _frames = StreamController<String>();

  @override
  Stream<String> get incoming => _frames.stream;

  @override
  void send(String text) {}

  @override
  Future<void> close() async {
    await _frames.close();
  }
}

void main() {
  setUp(clearAllStores);

  group('server address', () {
    test('a bare IP gets ws://, the port and /ws', () {
      expect(
        parseServerUrl('192.168.1.20').toString(),
        'ws://192.168.1.20:8080/ws',
      );
      expect(
        parseServerUrl(' 192.168.1.20:9000 ').toString(),
        'ws://192.168.1.20:9000/ws',
      );
    });

    test('a full address is kept, and http becomes ws', () {
      expect(
        parseServerUrl('ws://10.0.2.2:8080/ws').toString(),
        'ws://10.0.2.2:8080/ws',
      );
      expect(
        parseServerUrl('https://asl.example.com').toString(),
        'wss://asl.example.com:443/ws',
      );
    });
  });

  test('request returns the reply and throws the server\'s words', () async {
    TestServer server = TestServer()..install();
    server.registerUser('Sara', 'sara@example.com');
    expect(await SocketService.instance.connect(testServerUrl), isTrue);

    Map<String, dynamic> ping = await SocketService.instance.request('ping');
    expect(ping['ok'], isTrue);

    await expectLater(
      SocketService.instance.request('login', {
        'email': 'sara@example.com',
        'password': 'nope!!',
      }),
      throwsA(
        isA<ServerError>().having(
          (ServerError error) => error.message,
          'message',
          'Wrong email or password',
        ),
      ),
    );
    await SocketService.instance.disconnect();
  });

  test('requests without a connection fail politely', () async {
    await expectLater(
      SocketService.instance.request('ping'),
      throwsA(isA<ServerError>()),
    );
  });

  test('a request with no answer times out after ten seconds', () {
    fakeAsync((FakeAsync async) {
      SocketService.instance.transportFactory = (Uri uri) async =>
          SilentTransport();
      SocketService.instance.connect(testServerUrl);
      async.flushMicrotasks();

      Object? failure;
      SocketService.instance.request('ping').catchError((Object error) {
        failure = error;
        return <String, dynamic>{};
      });
      async.elapse(const Duration(seconds: 9));
      expect(failure, isNull);
      async.elapse(const Duration(seconds: 2));
      expect((failure as ServerError).message, 'The server did not answer');
      SocketService.instance.disconnect();
      async.flushMicrotasks();
    });
  });

  test('reconnecting waits 1, 2, 4, 8, 15, then 30 seconds', () {
    fakeAsync((FakeAsync async) {
      int attempts = 0;
      SocketService.instance.transportFactory = (Uri uri) async {
        attempts++;
        throw StateError('server is off');
      };
      SocketService.instance.connect(testServerUrl);
      async.flushMicrotasks();
      expect(attempts, 1);
      expect(SocketService.instance.status.value, ConnectionStatus.connecting);

      List<int> waits = [1, 2, 4, 8, 15, 30, 30];
      for (int wait in waits) {
        // Just before the wait is over nothing happens; just after it, one
        // more attempt. Each step ends 10 ms late, which stays far inside
        // the shortest wait.
        int before = attempts;
        async.elapse(
          Duration(seconds: wait) - const Duration(milliseconds: 100),
        );
        expect(attempts, before, reason: 'too early for the $wait s retry');
        async.elapse(const Duration(milliseconds: 110));
        expect(attempts, before + 1, reason: 'retry after $wait s');
      }

      SocketService.instance.disconnect();
      async.flushMicrotasks();
      expect(SocketService.instance.status.value, ConnectionStatus.offline);
      int stopped = attempts;
      async.elapse(const Duration(minutes: 5));
      expect(attempts, stopped, reason: 'no retries after disconnect');
    });
  });

  group('server JSON', () {
    test('a contact keeps its online state and last-seen line', () {
      Contact online = contactFromServer({
        'id': 'u2',
        'name': 'Sara',
        'email': 'sara@example.com',
        'hearingStatus': 'Hearing',
        'online': true,
        'lastSeen': 0,
      });
      expect(online.isOnline, isTrue);
      expect(online.statusLine, 'Online');

      Contact away = contactFromServer({
        'id': 'u3',
        'name': 'Hamza',
        'online': false,
        'lastSeen': DateTime(2026, 5, 4, 9, 40).millisecondsSinceEpoch,
      });
      expect(away.statusLine, 'Last seen 09:40');
      expect(presenceLine(false, 0), 'Offline');
    });

    test('a message is mine or theirs, with the right ticks', () {
      Map<String, dynamic> json = {
        'id': 'm7',
        'from': 'u1',
        'to': 'u2',
        'time': DateTime(2026, 5, 4, 10, 15).millisecondsSinceEpoch,
        'delivered': true,
        'type': 'aslCard',
        'text': 'Thank you',
        'signId': 'thank_you',
      };
      ChatMessage mine = messageFromServer(json, 'u1');
      expect(mine.isMine, isTrue);
      expect(mine.status, messageStatusDelivered);
      expect(mine.signId, 'thank_you');
      expect(chatIdOfServerMessage(json, 'u1'), 'u2');

      ChatMessage theirs = messageFromServer(json, 'u2');
      expect(theirs.isMine, isFalse);
      expect(theirs.status, messageStatusReceived);
      expect(chatIdOfServerMessage(json, 'u2'), 'u1');
    });
  });

  test('end to end over a real WebSocket on this computer', () async {
    AslComsServer server = await AslComsServer.start(
      host: InternetAddress.loopbackIPv4,
      port: 0,
      passwordRounds: 10,
    );
    String url = 'ws://127.0.0.1:${server.port}/ws';
    SocketService.instance.transportFactory = WebSocketTransport.open;

    // Sara registers from "another phone" over a second real socket.
    WebSocket sara = await WebSocket.connect(url);
    List<String> saraFrames = [];
    sara.listen((dynamic frame) => saraFrames.add(frame as String));
    sara.add(
      '{"type":"register","id":1,"name":"Sara","email":"sara@example.com",'
      '"password":"secret1"}',
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));

    String? problem = await ConnectService.instance.register(
      serverUrl: url,
      name: 'Aaiz',
      email: 'aaiz@example.com',
      password: 'secret1',
      hearingStatus: 'Deaf',
    );
    expect(problem, isNull);
    expect(AuthStore.instance.isSignedIn, isTrue);
    expect(
      await ConnectService.instance.addContact('sara@example.com'),
      isNull,
    );

    String saraId = ChatStore.instance.contacts.single.id;
    ConnectService.instance.sendMessage(
      saraId,
      ChatMessage(
        type: messageTypeText,
        text: 'Over a real socket',
        isMine: true,
        time: DateTime.now(),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));

    expect(
      saraFrames.any((String f) => f.contains('Over a real socket')),
      isTrue,
    );
    expect(
      ChatStore.instance.messagesFor(saraId).single.status,
      messageStatusDelivered,
    );

    await ConnectService.instance.signOut();
    await sara.close();
    await server.close();
  });
}
