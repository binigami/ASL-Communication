// The app's one connection to the ASL Coms server: a WebSocket that stays
// open while the user is signed in.
//
// It does three jobs:
//  1. request(): sends {"type": ..., "id": n, ...} and waits for the reply
//     with the same id, so callers can simply `await` an answer.
//  2. events: every frame that is not a reply (a pushed chat message, a
//     delivery tick, a presence change) comes out of this stream.
//  3. Reconnecting: if the connection drops while it is wanted, it tries
//     again after 1, 2, 4, 8, 15 and then every 30 seconds, and calls
//     onConnected each time it is back, so ConnectService can sign in again
//     and catch up.
//
// How the bytes travel is hidden behind SocketTransport. The app uses a
// real WebSocket; the tests plug in a pipe straight into the server's hub.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// How long a request may wait for its reply.
const Duration requestTimeout = Duration(seconds: 10);

/// The waits between reconnect attempts; the last one repeats.
const List<Duration> reconnectDelays = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
  Duration(seconds: 8),
  Duration(seconds: 15),
  Duration(seconds: 30),
];

/// What the connection is doing.
enum ConnectionStatus {
  /// Not connected, and not trying.
  offline,

  /// Opening the connection, or waiting to try again.
  connecting,

  /// Connected to the server.
  online,
}

/// A request the server answered with "ok": false, or one that could not
/// be sent. [message] is written for the user.
class ServerError implements Exception {
  ServerError(this.message);
  final String message;

  @override
  String toString() => message;
}

/// An open two-way text pipe to the server.
abstract class SocketTransport {
  /// Text frames from the server. Closes when the connection ends.
  Stream<String> get incoming;

  /// Sends one text frame.
  void send(String text);

  /// Closes the connection.
  Future<void> close();
}

/// The real transport: a WebSocket from web_socket_channel.
class WebSocketTransport implements SocketTransport {
  WebSocketTransport._(this._channel);

  final WebSocketChannel _channel;

  /// Opens a WebSocket to [uri] and waits until it is connected.
  static Future<SocketTransport> open(Uri uri) async {
    WebSocketChannel channel = WebSocketChannel.connect(uri);
    await channel.ready.timeout(const Duration(seconds: 8));
    return WebSocketTransport._(channel);
  }

  @override
  Stream<String> get incoming =>
      _channel.stream.where((dynamic frame) => frame is String).cast<String>();

  @override
  void send(String text) => _channel.sink.add(text);

  @override
  Future<void> close() async {
    await _channel.sink.close();
  }
}

/// The one shared server connection.
class SocketService {
  // The one shared copy for the whole app.
  static final SocketService instance = SocketService._internal();
  SocketService._internal();

  /// Opens a transport. The tests swap in an in-memory pipe.
  Future<SocketTransport> Function(Uri uri) transportFactory =
      WebSocketTransport.open;

  /// What the connection is doing.
  final ValueNotifier<ConnectionStatus> status =
      ValueNotifier<ConnectionStatus>(ConnectionStatus.offline);

  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();

  /// Every pushed frame from the server (anything that is not a reply).
  Stream<Map<String, dynamic>> get events => _events.stream;

  /// Called every time the connection opens, first time or reconnect.
  Future<void> Function()? onConnected;

  SocketTransport? _transport;
  StreamSubscription<String>? _subscription;
  Uri? _uri;
  bool _isWanted = false;
  int _attempt = 0;
  Timer? _retryTimer;
  int _nextRequestId = 1;
  final Map<int, Completer<Map<String, dynamic>>> _waiting = {};

  /// Counts openings, so a slow open overtaken by disconnect() gives up.
  int _generation = 0;

  /// True while connected.
  bool get isOnline => status.value == ConnectionStatus.online;

  /// The address in use, or null.
  Uri? get address => _uri;

  /// Connects to [url] and keeps the connection up until [disconnect].
  /// Returns true once connected, false if the first attempt failed (it
  /// keeps retrying in the background either way).
  Future<bool> connect(String url) async {
    Uri uri = parseServerUrl(url);
    if (_isWanted && _uri == uri && isOnline) {
      return true;
    }
    await _drop();
    _uri = uri;
    _isWanted = true;
    _attempt = 0;
    return _open();
  }

  /// Closes the connection and stops reconnecting.
  Future<void> disconnect() async {
    _isWanted = false;
    await _drop();
    status.value = ConnectionStatus.offline;
  }

  /// Sends one request and returns the reply's fields. Throws [ServerError]
  /// with a message for the user when the server says no, or when there is
  /// no connection.
  Future<Map<String, dynamic>> request(
    String type, [
    Map<String, dynamic> fields = const {},
  ]) async {
    SocketTransport? transport = _transport;
    if (transport == null || !isOnline) {
      throw ServerError('Not connected to the server');
    }
    int id = _nextRequestId++;
    Completer<Map<String, dynamic>> reply = Completer<Map<String, dynamic>>();
    _waiting[id] = reply;
    try {
      transport.send(jsonEncode({...fields, 'type': type, 'id': id}));
    } catch (error) {
      _waiting.remove(id);
      throw ServerError('Not connected to the server');
    }
    Map<String, dynamic> answer;
    try {
      answer = await reply.future.timeout(requestTimeout);
    } on TimeoutException {
      _waiting.remove(id);
      throw ServerError('The server did not answer');
    }
    if (answer['ok'] != true) {
      Object? error = answer['error'];
      throw ServerError(error is String ? error : 'The server said no');
    }
    return answer;
  }

  Future<bool> _open() async {
    Uri? uri = _uri;
    if (uri == null) {
      return false;
    }
    int generation = ++_generation;
    status.value = ConnectionStatus.connecting;
    SocketTransport transport;
    try {
      transport = await transportFactory(uri);
    } catch (error) {
      if (generation == _generation) {
        _scheduleRetry();
      }
      return false;
    }
    if (generation != _generation || !_isWanted) {
      await transport.close();
      return false;
    }
    _transport = transport;
    _subscription = transport.incoming.listen(
      _onFrame,
      onDone: () => _onLost(generation),
      onError: (Object error) => _onLost(generation),
      cancelOnError: true,
    );
    _attempt = 0;
    status.value = ConnectionStatus.online;
    Future<void> Function()? connected = onConnected;
    if (connected != null) {
      try {
        await connected();
      } catch (error) {
        // ConnectService reports its own problems; the connection stays.
      }
    }
    return isOnline;
  }

  void _onFrame(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (error) {
      return;
    }
    if (decoded is! Map<String, dynamic>) {
      return;
    }
    if (decoded['type'] == 'reply') {
      Object? id = decoded['id'];
      Completer<Map<String, dynamic>>? waiting = id is int
          ? _waiting.remove(id)
          : null;
      if (waiting != null && !waiting.isCompleted) {
        waiting.complete(decoded);
      }
      return;
    }
    _events.add(decoded);
  }

  void _onLost(int generation) {
    if (generation != _generation) {
      return;
    }
    _transport = null;
    _subscription = null;
    _failWaiting();
    if (_isWanted) {
      _scheduleRetry();
    } else {
      status.value = ConnectionStatus.offline;
    }
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    if (!_isWanted) {
      status.value = ConnectionStatus.offline;
      return;
    }
    status.value = ConnectionStatus.connecting;
    int index = _attempt < reconnectDelays.length
        ? _attempt
        : reconnectDelays.length - 1;
    _attempt++;
    _retryTimer = Timer(reconnectDelays[index], () {
      if (_isWanted) {
        _open();
      }
    });
  }

  /// Tries again straight away, for a "Retry now" button.
  void retryNow() {
    if (!_isWanted || isOnline) {
      return;
    }
    _retryTimer?.cancel();
    _attempt = 0;
    _open();
  }

  Future<void> _drop() async {
    _generation++;
    _retryTimer?.cancel();
    _retryTimer = null;
    StreamSubscription<String>? subscription = _subscription;
    SocketTransport? transport = _transport;
    _subscription = null;
    _transport = null;
    _failWaiting();
    unawaited(subscription?.cancel());
    try {
      await transport?.close();
    } catch (error) {
      // Already closed.
    }
  }

  void _failWaiting() {
    List<Completer<Map<String, dynamic>>> waiting = _waiting.values.toList();
    _waiting.clear();
    for (Completer<Map<String, dynamic>> completer in waiting) {
      if (!completer.isCompleted) {
        completer.complete({'ok': false, 'error': 'The connection was lost'});
      }
    }
  }

  /// Puts the service back to "offline" at once. Only the tests use this.
  void forgetForTests() {
    _isWanted = false;
    _generation++;
    _retryTimer?.cancel();
    _retryTimer = null;
    _subscription?.cancel();
    _subscription = null;
    _transport = null;
    _uri = null;
    _waiting.clear();
    onConnected = null;
    status.value = ConnectionStatus.offline;
  }
}

/// Turns what the user typed into a WebSocket address. "192.168.1.20" and
/// "192.168.1.20:8080" both become ws://192.168.1.20:8080/ws; a full ws:// or
/// wss:// address is kept as it is.
Uri parseServerUrl(String text) {
  String value = text.trim();
  if (!value.contains('://')) {
    value = 'ws://$value';
  }
  Uri uri = Uri.parse(value);
  if (uri.scheme == 'http') {
    uri = uri.replace(scheme: 'ws');
  } else if (uri.scheme == 'https') {
    uri = uri.replace(scheme: 'wss');
  }
  if (!uri.hasPort) {
    uri = uri.replace(port: uri.scheme == 'wss' ? 443 : 8080);
  }
  if (uri.path.isEmpty || uri.path == '/') {
    uri = uri.replace(path: '/ws');
  }
  return uri;
}
