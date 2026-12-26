// The real network side of the server: a dart:io HTTP server that upgrades
// requests on /ws to WebSockets and hands each one to the ChatHub. A plain
// GET on / answers "ASL Coms server", so a browser can check that the
// server is reachable from the phone's Wi-Fi.

import 'dart:async';
import 'dart:io';

import 'database.dart';
import 'hub.dart';

/// The biggest text frame the server accepts, so one app cannot make the
/// server read megabytes.
const int maximumFrameLength = 256 * 1024;

/// A running ASL Coms server.
class AslComsServer {
  AslComsServer._(this._http, this.hub);

  final HttpServer _http;

  /// The logic behind every connection.
  final ChatHub hub;

  /// The port the server listens on (useful when started on port 0).
  int get port => _http.port;

  /// Starts listening on [host]:[port]. [dataFile] is where accounts and
  /// messages are saved; leave it null to keep them in memory only.
  static Future<AslComsServer> start({
    Object host = '0.0.0.0',
    int port = 8080,
    String? dataFile,
    int? passwordRounds,
  }) async {
    HttpServer http = await HttpServer.bind(host, port);
    HubDatabase db = HubDatabase(filePath: dataFile);
    ChatHub hub = passwordRounds == null
        ? ChatHub(db)
        : ChatHub(db, passwordRounds: passwordRounds);
    AslComsServer server = AslComsServer._(http, hub);
    http.listen(server._onRequest);
    return server;
  }

  Future<void> _onRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      WebSocket socket = await WebSocketTransformer.upgrade(request);
      // Pings keep phone networks from dropping a quiet connection, and
      // let the server notice a phone that vanished without closing.
      socket.pingInterval = const Duration(seconds: 20);
      HubConnection connection = hub.connect(socket.add);
      socket.listen(
        (dynamic frame) {
          if (frame is String && frame.length <= maximumFrameLength) {
            connection.receive(frame);
          }
        },
        onDone: connection.close,
        onError: (Object error) => connection.close(),
        cancelOnError: true,
      );
      return;
    }
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.text
      ..write('ASL Coms server\n');
    await request.response.close();
  }

  /// Stops the server and writes any unsaved data.
  Future<void> close() async {
    await _http.close(force: true);
    hub.db.close();
  }
}
