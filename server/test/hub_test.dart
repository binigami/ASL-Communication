// Tests for the ASL Coms server: accounts, contacts, presence, chat with
// delivery, offline delivery, signalling, saving to disk, and one test over
// a real WebSocket.
//
//   cd server && dart test

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:asl_coms_server/asl_coms_server.dart';
import 'package:test/test.dart';

/// A fake app: it records everything the hub sends it.
class FakeApp {
  FakeApp(ChatHub hub) {
    connection = hub.connect((String text) {
      received.add(jsonDecode(text) as Map<String, dynamic>);
    });
  }

  late final HubConnection connection;
  final List<Map<String, dynamic>> received = [];
  int _nextId = 1;

  /// Sends one request and returns its reply.
  Map<String, dynamic> request(String type, [Map<String, dynamic>? fields]) {
    int id = _nextId++;
    connection.receive(jsonEncode({'type': type, 'id': id, ...?fields}));
    return received.lastWhere(
      (Map<String, dynamic> frame) =>
          frame['type'] == 'reply' && frame['id'] == id,
    );
  }

  /// The pushed events of [type], oldest first.
  List<Map<String, dynamic>> events(String type) =>
      received.where((Map<String, dynamic> f) => f['type'] == type).toList();
}

ChatHub newHub() => ChatHub(HubDatabase(), passwordRounds: 10);

Map<String, dynamic> register(FakeApp app, String name, String email) {
  return app.request('register', {
    'name': name,
    'email': email,
    'password': 'secret1',
    'hearingStatus': 'Deaf',
  });
}

void main() {
  test('register, then login with the right and wrong password', () {
    ChatHub hub = newHub();
    FakeApp app = FakeApp(hub);
    Map<String, dynamic> reply = register(app, 'Aaiz', 'Aaiz@Example.com');
    expect(reply['ok'], isTrue);
    expect(reply['user']['email'], 'aaiz@example.com');
    expect(reply['token'], isNotEmpty);

    FakeApp other = FakeApp(hub);
    expect(
      other.request('login', {
        'email': 'aaiz@example.com',
        'password': 'wrong!!',
      })['error'],
      'Wrong email or password',
    );
    expect(
      other.request('login', {
        'email': 'aaiz@example.com',
        'password': 'secret1',
      })['ok'],
      isTrue,
    );
  });

  test('the password is stored only as a salted hash', () {
    ChatHub hub = newHub();
    register(FakeApp(hub), 'Aaiz', 'aaiz@example.com');
    UserRecord user = hub.db.users.values.single;
    expect(user.passwordHash, isNot(contains('secret1')));
    expect(user.salt, isNotEmpty);
  });

  test('bad registrations are refused with a reason', () {
    FakeApp app = FakeApp(newHub());
    expect(
      app.request('register', {
        'name': 'A',
        'email': 'a@b.co',
        'password': 'secret1',
      })['error'],
      contains('name'),
    );
    expect(
      app.request('register', {
        'name': 'Ali',
        'email': 'not-an-email',
        'password': 'secret1',
      })['error'],
      contains('email'),
    );
    expect(
      app.request('register', {
        'name': 'Ali',
        'email': 'ali@example.com',
        'password': '123',
      })['error'],
      contains('6 characters'),
    );
    expect(app.connection.userId, isNull);
  });

  test('a duplicate email is refused', () {
    ChatHub hub = newHub();
    register(FakeApp(hub), 'Ali', 'ali@example.com');
    expect(
      register(FakeApp(hub), 'Ali Two', 'ALI@example.com')['error'],
      'An account with that email already exists',
    );
  });

  test('requests need a signed-in connection', () {
    FakeApp app = FakeApp(newHub());
    expect(app.request('sync')['error'], 'Sign in first');
  });

  test('resume signs a new connection in with the token', () {
    ChatHub hub = newHub();
    String token = register(FakeApp(hub), 'Ali', 'ali@example.com')['token'];
    FakeApp later = FakeApp(hub);
    expect(later.request('resume', {'token': token})['ok'], isTrue);
    expect(later.request('resume', {'token': 'nope'})['ok'], isFalse);
  });

  test('logout ends the token', () {
    ChatHub hub = newHub();
    FakeApp app = FakeApp(hub);
    String token = register(app, 'Ali', 'ali@example.com')['token'];
    app.request('logout', {'token': token});
    expect(
      FakeApp(hub).request('resume', {'token': token})['error'],
      contains('expired'),
    );
  });

  group('contacts and chat', () {
    late ChatHub hub;
    late FakeApp aaiz;
    late FakeApp sara;
    late String saraId;
    late String aaizId;

    setUp(() {
      hub = newHub();
      aaiz = FakeApp(hub);
      sara = FakeApp(hub);
      aaizId = register(aaiz, 'Aaiz', 'aaiz@example.com')['user']['id'];
      saraId = register(sara, 'Sara', 'sara@example.com')['user']['id'];
    });

    test('adding a contact is mutual and tells the other side', () {
      Map<String, dynamic> reply = aaiz.request('addContact', {
        'email': 'sara@example.com',
      });
      expect(reply['contact']['name'], 'Sara');
      expect(reply['contact']['online'], isTrue);
      expect(sara.events('contactAdded').single['contact']['id'], aaizId);
      expect((sara.request('sync')['contacts'] as List).single['name'], 'Aaiz');
    });

    test('unknown, own and repeated contacts are refused', () {
      expect(
        aaiz.request('addContact', {'email': 'nobody@example.com'})['error'],
        contains('No ASL Coms account'),
      );
      expect(
        aaiz.request('addContact', {'email': 'aaiz@example.com'})['error'],
        'That is your own email',
      );
      aaiz.request('addContact', {'email': 'sara@example.com'});
      expect(
        aaiz.request('addContact', {'email': 'sara@example.com'})['error'],
        contains('already'),
      );
    });

    test('a message to an online contact is pushed and delivered', () {
      aaiz.request('addContact', {'email': 'sara@example.com'});
      Map<String, dynamic> reply = aaiz.request('send', {
        'to': saraId,
        'clientId': 'c1',
        'message': {'type': 'text', 'text': 'Hello Sara'},
      });
      expect(reply['ok'], isTrue);
      expect(reply['message']['clientId'], 'c1');
      Map<String, dynamic> pushed = sara.events('message').single['message'];
      expect(pushed['text'], 'Hello Sara');
      expect(pushed['from'], aaizId);
      expect(
        aaiz.events('delivered').single['messageId'],
        reply['message']['id'],
      );
    });

    test('a message to an offline contact waits and is delivered on sync', () {
      aaiz.request('addContact', {'email': 'sara@example.com'});
      String token = sara.request('login', {
        'email': 'sara@example.com',
        'password': 'secret1',
      })['token'];
      sara.connection.close();

      aaiz.request('send', {
        'to': saraId,
        'message': {
          'type': 'aslCard',
          'text': 'Thank you',
          'signId': 'thank_you',
        },
      });
      expect(aaiz.events('delivered'), isEmpty);

      FakeApp saraAgain = FakeApp(hub);
      saraAgain.request('resume', {'token': token});
      List<dynamic> messages = saraAgain.request('sync')['messages'];
      expect(messages.single['signId'], 'thank_you');
      expect(aaiz.events('delivered'), hasLength(1));
    });

    test('only contacts can be messaged, and empty messages are refused', () {
      expect(
        aaiz.request('send', {
          'to': saraId,
          'message': {'type': 'text', 'text': 'Hi'},
        })['error'],
        contains('contacts'),
      );
      aaiz.request('addContact', {'email': 'sara@example.com'});
      expect(
        aaiz.request('send', {
          'to': saraId,
          'message': {'type': 'text', 'text': ''},
        })['ok'],
        isFalse,
      );
      expect(
        aaiz.request('send', {
          'to': saraId,
          'message': {'type': 'virus', 'text': 'x'},
        })['error'],
        'Unknown message type',
      );
    });

    test('presence goes to contacts when the last app closes', () {
      aaiz.request('addContact', {'email': 'sara@example.com'});
      sara.connection.close();
      Map<String, dynamic> presence = aaiz.events('presence').last;
      expect(presence['userId'], saraId);
      expect(presence['online'], isFalse);
    });

    test('signals are relayed to an online contact only', () {
      aaiz.request('addContact', {'email': 'sara@example.com'});
      aaiz.request('signal', {
        'to': saraId,
        'data': {'kind': 'offer', 'sdp': 'x'},
      });
      expect(sara.events('signal').single['data']['kind'], 'offer');
      sara.connection.close();
      expect(
        aaiz.request('signal', {'to': saraId, 'data': {}})['error'],
        'That contact is offline',
      );
    });
  });

  test('broken frames get an error, not a crash', () {
    ChatHub hub = newHub();
    List<String> sent = [];
    HubConnection connection = hub.connect(sent.add);
    connection.receive('not json');
    connection.receive('[1,2]');
    connection.receive('{"type":"nonsense","id":1}');
    expect(sent, hasLength(3));
    expect(sent.last, contains('Sign in first'));
  });

  test('accounts, tokens, contacts and messages survive a restart', () {
    Directory folder = Directory.systemTemp.createTempSync('asl_coms_test');
    String path = '${folder.path}/db.json';
    ChatHub hub = ChatHub(HubDatabase(filePath: path), passwordRounds: 10);
    FakeApp a = FakeApp(hub);
    FakeApp b = FakeApp(hub);
    String token = register(a, 'Aaiz', 'aaiz@example.com')['token'];
    String bId = register(b, 'Sara', 'sara@example.com')['user']['id'];
    a.request('addContact', {'email': 'sara@example.com'});
    a.request('send', {
      'to': bId,
      'message': {'type': 'text', 'text': 'Saved?'},
    });
    hub.db.saveNow();

    ChatHub restarted = ChatHub(
      HubDatabase(filePath: path),
      passwordRounds: 10,
    );
    FakeApp again = FakeApp(restarted);
    expect(again.request('resume', {'token': token})['ok'], isTrue);
    Map<String, dynamic> sync = again.request('sync');
    expect((sync['contacts'] as List).single['name'], 'Sara');
    expect((sync['messages'] as List).single['text'], 'Saved?');
    // New ids do not collide with old ones after a restart.
    expect(
      restarted.db.newId('m'),
      isNot((sync['messages'] as List).single['id']),
    );
    folder.deleteSync(recursive: true);
  });

  test('a real WebSocket client can register and ping', () async {
    AslComsServer server = await AslComsServer.start(
      host: InternetAddress.loopbackIPv4,
      port: 0,
      passwordRounds: 10,
    );
    WebSocket socket = await WebSocket.connect(
      'ws://127.0.0.1:${server.port}/ws',
    );
    StreamIterator<dynamic> frames = StreamIterator<dynamic>(socket);
    socket.add(
      jsonEncode({
        'type': 'register',
        'id': 1,
        'name': 'Net',
        'email': 'net@example.com',
        'password': 'secret1',
      }),
    );
    expect(await frames.moveNext(), isTrue);
    Map<String, dynamic> reply = jsonDecode(frames.current as String);
    expect(reply['ok'], isTrue);

    HttpClient http = HttpClient();
    HttpClientResponse health = await (await http.getUrl(
      Uri.parse('http://127.0.0.1:${server.port}/'),
    )).close();
    expect(await utf8.decodeStream(health), contains('ASL Coms server'));
    http.close();

    await socket.close();
    await server.close();
  });
}
