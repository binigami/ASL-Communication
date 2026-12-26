// The heart of the server: what each message from an app means and what
// the server sends back. It knows nothing about sockets. A connection is
// just "a way to send text to one app", so the same hub runs behind the
// real WebSocket server and, in the app's tests, behind an in-memory pipe.
//
// The protocol is JSON text frames. An app sends requests:
//
//   {"type": "login", "id": 3, "email": "...", "password": "..."}
//
// and the hub answers each one with a reply carrying the same id:
//
//   {"type": "reply", "id": 3, "ok": true, "user": {...}, "token": "..."}
//   {"type": "reply", "id": 3, "ok": false, "error": "Wrong password"}
//
// Without being asked, the hub also pushes events: "message" (a new chat
// message), "delivered" (your message reached the other phone), "presence"
// (a contact came online or went offline), "contactAdded" (somebody added
// you) and "signal" (call set-up data, relayed for Phase 5).
//
// Requests: register, login, resume, logout, sync, addContact, send,
// signal, ping. Everything except register, login, resume and ping needs a
// signed-in connection.

import 'dart:convert';

import 'database.dart';
import 'passwords.dart';

/// The message types the hub accepts.
const List<String> chatMessageTypes = ['text', 'aslCard', 'callSummary'];

/// The longest chat text the hub stores.
const int maximumTextLength = 2000;

/// An error the app should show to the user, for example "Wrong password".
class HubError implements Exception {
  HubError(this.message);
  final String message;
}

/// One open app.
class HubConnection {
  HubConnection._(this._hub, this._send);

  final ChatHub _hub;
  final void Function(String text) _send;

  /// The signed-in user, or null before sign-in.
  String? userId;

  /// Hands one text frame from the app to the hub.
  void receive(String text) => _hub._handle(this, text);

  /// Tells the hub the app went away.
  void close() => _hub._disconnect(this);

  void _sendJson(Map<String, dynamic> json) {
    try {
      _send(jsonEncode(json));
    } catch (error) {
      // The socket closed under us; the close event cleans up.
    }
  }
}

/// The server logic, shared by every connection.
class ChatHub {
  ChatHub(this.db, {this.passwordRounds = passwordHashRounds});

  /// Where everything is remembered.
  final HubDatabase db;

  /// PBKDF2 rounds for new passwords. Tests lower it to stay fast.
  final int passwordRounds;

  final List<HubConnection> _connections = [];

  /// How many apps are connected right now.
  int get connectionCount => _connections.length;

  /// Registers a new app. [send] delivers one text frame to it.
  HubConnection connect(void Function(String text) send) {
    HubConnection connection = HubConnection._(this, send);
    _connections.add(connection);
    return connection;
  }

  /// True while [userId] has at least one app connected.
  bool isOnline(String userId) {
    return _connections.any(
      (HubConnection connection) => connection.userId == userId,
    );
  }

  void _disconnect(HubConnection connection) {
    _connections.remove(connection);
    String? userId = connection.userId;
    connection.userId = null;
    if (userId != null) {
      _userWentAway(userId);
    }
  }

  // ----- Dispatch ----------------------------------------------------------

  void _handle(HubConnection connection, String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (error) {
      connection._sendJson({'type': 'error', 'error': 'Not JSON'});
      return;
    }
    if (decoded is! Map<String, dynamic>) {
      connection._sendJson({'type': 'error', 'error': 'Not a JSON object'});
      return;
    }
    Object? id = decoded['id'];
    String type = decoded['type'] is String ? decoded['type'] as String : '';
    try {
      Map<String, dynamic> result = _answer(connection, type, decoded);
      connection._sendJson({'type': 'reply', 'id': id, 'ok': true, ...result});
    } on HubError catch (error) {
      connection._sendJson({
        'type': 'reply',
        'id': id,
        'ok': false,
        'error': error.message,
      });
    } catch (error) {
      connection._sendJson({
        'type': 'reply',
        'id': id,
        'ok': false,
        'error': 'The server could not handle that request',
      });
    }
  }

  Map<String, dynamic> _answer(
    HubConnection connection,
    String type,
    Map<String, dynamic> request,
  ) {
    switch (type) {
      case 'ping':
        return {};
      case 'register':
        return _register(connection, request);
      case 'login':
        return _login(connection, request);
      case 'resume':
        return _resume(connection, request);
    }
    String userId = connection.userId ?? (throw HubError('Sign in first'));
    switch (type) {
      case 'logout':
        return _logout(connection, request);
      case 'sync':
        return _sync(userId);
      case 'addContact':
        return _addContact(userId, request);
      case 'send':
        return _sendMessage(userId, request);
      case 'signal':
        return _signal(userId, request);
    }
    throw HubError('Unknown request "$type"');
  }

  // ----- Accounts ----------------------------------------------------------

  Map<String, dynamic> _register(
    HubConnection connection,
    Map<String, dynamic> request,
  ) {
    String name = _string(request, 'name').trim();
    String email = _string(request, 'email').trim().toLowerCase();
    String password = _string(request, 'password');
    String hearingStatus = _string(request, 'hearingStatus').trim();
    if (name.length < 2 || name.length > 40) {
      throw HubError('Enter a name of 2 to 40 characters');
    }
    if (!_isEmail(email)) {
      throw HubError('Enter a valid email');
    }
    if (password.length < 6) {
      throw HubError('Use a password of at least 6 characters');
    }
    if (db.userByEmail(email) != null) {
      throw HubError('An account with that email already exists');
    }
    String salt = randomToken(16);
    UserRecord user = UserRecord(
      id: db.newId('u'),
      name: name,
      email: email,
      hearingStatus: hearingStatus.isEmpty ? 'Deaf' : hearingStatus,
      salt: salt,
      passwordHash: hashPassword(password, salt, rounds: passwordRounds),
      lastSeen: DateTime.now().millisecondsSinceEpoch,
    );
    db.users[user.id] = user;
    db.changed();
    return _startSession(connection, user);
  }

  Map<String, dynamic> _login(
    HubConnection connection,
    Map<String, dynamic> request,
  ) {
    String email = _string(request, 'email').trim().toLowerCase();
    String password = _string(request, 'password');
    UserRecord? user = db.userByEmail(email);
    // The same words for "no such account" and "wrong password", so the
    // server does not tell strangers which emails have accounts.
    const String failure = 'Wrong email or password';
    if (user == null) {
      throw HubError(failure);
    }
    String hash = hashPassword(password, user.salt, rounds: passwordRounds);
    if (!constantTimeEquals(hash, user.passwordHash)) {
      throw HubError(failure);
    }
    return _startSession(connection, user);
  }

  Map<String, dynamic> _resume(
    HubConnection connection,
    Map<String, dynamic> request,
  ) {
    String token = _string(request, 'token');
    String? userId = db.sessions[token];
    UserRecord? user = userId == null ? null : db.users[userId];
    if (user == null) {
      throw HubError('Your sign-in has expired. Sign in again');
    }
    _attach(connection, user.id);
    return {'user': user.publicJson(online: true), 'token': token};
  }

  Map<String, dynamic> _logout(
    HubConnection connection,
    Map<String, dynamic> request,
  ) {
    String token = _string(request, 'token');
    if (db.sessions[token] == connection.userId) {
      db.sessions.remove(token);
      db.changed();
    }
    String? userId = connection.userId;
    connection.userId = null;
    if (userId != null) {
      _userWentAway(userId);
    }
    return {};
  }

  Map<String, dynamic> _startSession(
    HubConnection connection,
    UserRecord user,
  ) {
    String token = randomToken();
    db.sessions[token] = user.id;
    db.changed();
    _attach(connection, user.id);
    return {'user': user.publicJson(online: true), 'token': token};
  }

  /// Marks [connection] as [userId], and tells their contacts they are
  /// online if this is their first open app.
  void _attach(HubConnection connection, String userId) {
    String? previous = connection.userId;
    if (previous == userId) {
      return;
    }
    connection.userId = null;
    if (previous != null) {
      _userWentAway(previous);
    }
    bool wasOnline = isOnline(userId);
    connection.userId = userId;
    if (!wasOnline) {
      _broadcastPresence(userId, online: true);
    }
  }

  void _userWentAway(String userId) {
    if (isOnline(userId)) {
      return;
    }
    UserRecord? user = db.users[userId];
    if (user != null) {
      user.lastSeen = DateTime.now().millisecondsSinceEpoch;
      db.changed();
    }
    _broadcastPresence(userId, online: false);
  }

  void _broadcastPresence(String userId, {required bool online}) {
    UserRecord? user = db.users[userId];
    for (String contactId in db.contactsOf(userId)) {
      _push(contactId, {
        'type': 'presence',
        'userId': userId,
        'online': online,
        'lastSeen': user?.lastSeen ?? 0,
      });
    }
  }

  // ----- Contacts and chat -------------------------------------------------

  /// Everything an app needs after signing in: the contact list and every
  /// message. Messages to this user that were waiting are now delivered.
  Map<String, dynamic> _sync(String userId) {
    List<Map<String, dynamic>> contactList = [];
    for (String contactId in db.contactsOf(userId)) {
      UserRecord? contact = db.users[contactId];
      if (contact != null) {
        contactList.add(contact.publicJson(online: isOnline(contactId)));
      }
    }
    List<Map<String, dynamic>> messages = db.messagesOf(userId);
    for (Map<String, dynamic> message in messages) {
      if (message['to'] == userId && message['delivered'] != true) {
        message['delivered'] = true;
        db.changed();
        _push(message['from'] as String, {
          'type': 'delivered',
          'messageId': message['id'],
        });
      }
    }
    return {'contacts': contactList, 'messages': messages};
  }

  Map<String, dynamic> _addContact(
    String userId,
    Map<String, dynamic> request,
  ) {
    String email = _string(request, 'email').trim().toLowerCase();
    UserRecord? other = db.userByEmail(email);
    if (other == null) {
      throw HubError('No ASL Coms account uses that email yet');
    }
    if (other.id == userId) {
      throw HubError('That is your own email');
    }
    if (db.contactsOf(userId).contains(other.id)) {
      throw HubError('That contact is already in your list');
    }
    // Contacts are mutual: adding somebody puts you in their list too.
    db.contactsOf(userId).add(other.id);
    db.contactsOf(other.id).add(userId);
    db.changed();
    UserRecord? me = db.users[userId];
    if (me != null) {
      _push(other.id, {
        'type': 'contactAdded',
        'contact': me.publicJson(online: true),
      });
    }
    return {'contact': other.publicJson(online: isOnline(other.id))};
  }

  Map<String, dynamic> _sendMessage(
    String userId,
    Map<String, dynamic> request,
  ) {
    String to = _string(request, 'to');
    if (!db.contactsOf(userId).contains(to)) {
      throw HubError('You can only message your contacts');
    }
    Object? content = request['message'];
    if (content is! Map<String, dynamic>) {
      throw HubError('The message is missing');
    }
    String type = _string(content, 'type');
    if (!chatMessageTypes.contains(type)) {
      throw HubError('Unknown message type');
    }
    String text = _string(content, 'text');
    if (text.isEmpty || text.length > maximumTextLength) {
      throw HubError('A message needs 1 to $maximumTextLength characters');
    }
    Map<String, dynamic> message = {
      'id': db.newId('m'),
      'from': userId,
      'to': to,
      'time': DateTime.now().millisecondsSinceEpoch,
      'delivered': false,
      'type': type,
      'text': text,
      'signId': _string(content, 'signId'),
      'replyToText': _string(content, 'replyToText'),
      'callDurationSeconds': content['callDurationSeconds'] is int
          ? content['callDurationSeconds']
          : 0,
      'isVideoCall': content['isVideoCall'] == true,
      'transcriptLines': content['transcriptLines'] is List
          ? (content['transcriptLines'] as List)
                .whereType<String>()
                .take(500)
                .toList()
          : <String>[],
      // The app's own id for the message, so it can match the reply to the
      // bubble it already shows.
      'clientId': _string(request, 'clientId'),
    };
    db.messages.add(message);
    db.changed();

    // An online recipient gets it at once, which also counts as delivered.
    if (isOnline(to)) {
      message['delivered'] = true;
      _push(to, {'type': 'message', 'message': message});
      _push(userId, {'type': 'delivered', 'messageId': message['id']});
    }
    return {'message': message};
  }

  /// Relays call set-up data to a contact (WebRTC offers, answers and ICE
  /// candidates in Phase 5). Nothing is stored.
  Map<String, dynamic> _signal(String userId, Map<String, dynamic> request) {
    String to = _string(request, 'to');
    if (!db.contactsOf(userId).contains(to)) {
      throw HubError('You can only call your contacts');
    }
    if (!isOnline(to)) {
      throw HubError('That contact is offline');
    }
    _push(to, {'type': 'signal', 'from': userId, 'data': request['data']});
    return {};
  }

  // ----- Helpers -----------------------------------------------------------

  void _push(String userId, Map<String, dynamic> event) {
    for (HubConnection connection in List<HubConnection>.of(_connections)) {
      if (connection.userId == userId) {
        connection._sendJson(event);
      }
    }
  }

  static String _string(Map<String, dynamic> json, String key) {
    Object? value = json[key];
    return value is String ? value : '';
  }

  static bool _isEmail(String email) {
    return RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)*\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }
}
