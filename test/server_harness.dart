// Runs the real ASL Coms server logic (the ChatHub from server/) inside the
// tests, with no network. The app's SocketService gets an in-memory pipe
// instead of a WebSocket, so a test checks the app against the true
// protocol: real accounts, real contacts, real delivery ticks.
//
// "Other phones" (Sara, Ayesha, …) are RawClients: they speak the protocol
// directly, the way server/test/hub_test.dart does.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:asl_coms_server/asl_coms_server.dart';

import 'package:final_project/services/connect_service.dart';
import 'package:final_project/services/socket_service.dart';

/// The address the tests "connect" to. Nothing listens there; the pipe
/// below is used instead.
const String testServerUrl = 'ws://test.server:8080/ws';

/// The password every test account uses.
const String testPassword = 'secret1';

/// One end of an in-memory connection between the app and the hub.
class InMemoryTransport implements SocketTransport {
  InMemoryTransport(ChatHub hub) {
    _connection = hub.connect(_fromServer.add);
  }

  late final HubConnection _connection;
  final StreamController<String> _fromServer = StreamController<String>();
  bool _isClosed = false;

  @override
  Stream<String> get incoming => _fromServer.stream;

  @override
  void send(String text) {
    if (_isClosed) {
      throw StateError('closed');
    }
    // A real network never answers inside send(); a microtask keeps that.
    scheduleMicrotask(() {
      if (!_isClosed) {
        _connection.receive(text);
      }
    });
  }

  @override
  Future<void> close() async {
    _end();
  }

  /// Pretends the Wi-Fi dropped: both sides see the connection end.
  void drop() => _end();

  void _end() {
    if (_isClosed) {
      return;
    }
    _isClosed = true;
    _connection.close();
    unawaited(_fromServer.close());
  }
}

/// Another user's phone, speaking the protocol directly.
class RawClient {
  RawClient(ChatHub hub) {
    connection = hub.connect((String text) {
      received.add(jsonDecode(text) as Map<String, dynamic>);
    });
  }

  late final HubConnection connection;
  final List<Map<String, dynamic>> received = [];
  int _nextId = 1;

  /// The server's id for this user, after register or login.
  String userId = '';

  /// Sends one request and returns its reply. The hub answers at once.
  Map<String, dynamic> request(String type, [Map<String, dynamic>? fields]) {
    int id = _nextId++;
    connection.receive(jsonEncode({'type': type, 'id': id, ...?fields}));
    Map<String, dynamic> reply = received.lastWhere(
      (Map<String, dynamic> frame) =>
          frame['type'] == 'reply' && frame['id'] == id,
    );
    if (reply['user'] is Map) {
      userId = (reply['user'] as Map)['id'] as String;
    }
    return reply;
  }

  /// Sends a text message to [toUserId].
  void sendText(String toUserId, String text) {
    request('send', {
      'to': toUserId,
      'message': {'type': 'text', 'text': text},
    });
  }

  /// The pushed events of [type], oldest first.
  List<Map<String, dynamic>> events(String type) => received
      .where((Map<String, dynamic> frame) => frame['type'] == type)
      .toList();
}

/// A server for one test.
class TestServer {
  TestServer() : hub = ChatHub(HubDatabase(), passwordRounds: 1);

  final ChatHub hub;

  /// False makes every connection attempt fail, like a laptop that is off.
  bool isReachable = true;

  /// Every pipe the app opened, newest last.
  final List<InMemoryTransport> transports = [];

  /// Makes SocketService use this server.
  void install() {
    SocketService.instance.transportFactory = (Uri uri) async {
      if (!isReachable) {
        throw const SocketException('Connection refused');
      }
      InMemoryTransport transport = InMemoryTransport(hub);
      transports.add(transport);
      return transport;
    };
  }

  /// Registers an account from "another phone" and returns that phone.
  RawClient registerUser(String name, String email, {String hearing = 'Deaf'}) {
    RawClient client = RawClient(hub);
    client.request('register', {
      'name': name,
      'email': email,
      'password': testPassword,
      'hearingStatus': hearing,
    });
    return client;
  }

  /// Pretends the app's Wi-Fi dropped.
  void dropAppConnection() {
    if (transports.isNotEmpty) {
      transports.last.drop();
    }
  }
}

/// The people of our storyboard, as other phones that stay online.
class DemoPeople {
  DemoPeople(this.sara, this.ayesha, this.hamza, this.maryam);
  final RawClient sara;
  final RawClient ayesha;
  final RawClient hamza;
  final RawClient maryam;
}

/// Builds the storyboard on [server]: the user Aaiz with the contacts
/// Sara, Ayesha, Hamza and Maryam, and Sara's two opening messages, then
/// signs the app in as Aaiz. Returns the other four phones.
Future<DemoPeople> signInToDemo(TestServer server) async {
  server.install();
  RawClient aaiz = server.registerUser(
    'Aaiz',
    'aaiz@example.com',
    hearing: 'Deaf',
  );
  RawClient sara = server.registerUser(
    'Sara',
    'sara@example.com',
    hearing: 'Hearing',
  );
  RawClient ayesha = server.registerUser('Ayesha', 'ayesha@example.com');
  RawClient hamza = server.registerUser(
    'Hamza',
    'hamza@example.com',
    hearing: 'Hard of hearing',
  );
  RawClient maryam = server.registerUser('Maryam', 'maryam@example.com');
  for (String email in [
    'sara@example.com',
    'ayesha@example.com',
    'hamza@example.com',
    'maryam@example.com',
  ]) {
    aaiz.request('addContact', {'email': email});
  }
  sara.sendText(aaiz.userId, 'Shall we meet tomorrow?');
  aaiz.sendText(sara.userId, 'Yes, at the library.');
  aaiz.connection.close();

  String? problem = await ConnectService.instance.signIn(
    serverUrl: testServerUrl,
    email: 'aaiz@example.com',
    password: testPassword,
  );
  if (problem != null) {
    throw StateError('Demo sign-in failed: $problem');
  }
  return DemoPeople(sara, ayesha, hamza, maryam);
}
