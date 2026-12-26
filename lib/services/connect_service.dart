// Everything the Connect tab asks of the server, in one place. Screens
// call this service; it talks to the server through SocketService and
// keeps AuthStore and ChatStore up to date.
//
// Each time the connection opens (the first time, or after a drop) it:
//   1. signs in again with the saved token ("resume"),
//   2. downloads the contacts and the messages ("sync"),
//   3. sends the messages that were written while offline.
// So a user who walks out of Wi-Fi and back in finds everything caught up
// without pressing anything.
//
// Sending a message puts it on screen at once with a clock icon
// (status "sending"); the server's answer turns it into one tick (sent),
// and the "delivered" event into two ticks.

import 'dart:async';

import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/time_format.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/services/socket_service.dart';

/// Turns the server's "lastSeen" into the line under a contact's name.
String presenceLine(bool isOnline, int lastSeenMillis) {
  if (isOnline) {
    return 'Online';
  }
  if (lastSeenMillis <= 0) {
    return 'Offline';
  }
  DateTime lastSeen = DateTime.fromMillisecondsSinceEpoch(lastSeenMillis);
  return 'Last seen ${clockTimeOf(lastSeen)}';
}

/// Builds a Contact from the server's user JSON.
Contact contactFromServer(Map<String, dynamic> json) {
  bool isOnline = jsonBool(json, 'online', false);
  return Contact(
    id: jsonString(json, 'id', ''),
    name: jsonString(json, 'name', ''),
    email: jsonString(json, 'email', ''),
    hearingStatus: jsonString(json, 'hearingStatus', 'Deaf'),
    statusLine: presenceLine(isOnline, jsonInt(json, 'lastSeen', 0)),
    isOnline: isOnline,
  );
}

/// Builds a ChatMessage from the server's message JSON, as seen by [myId].
ChatMessage messageFromServer(Map<String, dynamic> json, String myId) {
  bool isMine = jsonString(json, 'from', '') == myId;
  bool isDelivered = jsonBool(json, 'delivered', false);
  String status = messageStatusReceived;
  if (isMine) {
    status = isDelivered ? messageStatusDelivered : messageStatusSent;
  }
  return ChatMessage(
    type: jsonString(json, 'type', messageTypeText),
    text: jsonString(json, 'text', ''),
    isMine: isMine,
    time: jsonTime(json, 'time', DateTime.now()),
    signId: jsonString(json, 'signId', ''),
    replyToText: jsonString(json, 'replyToText', ''),
    callDurationSeconds: jsonInt(json, 'callDurationSeconds', 0),
    isVideoCall: jsonBool(json, 'isVideoCall', false),
    transcriptLines: jsonStringList(json, 'transcriptLines'),
    id: jsonString(json, 'id', ''),
    clientId: jsonString(json, 'clientId', ''),
    status: status,
  );
}

/// Returns which chat a server message belongs to, as seen by [myId].
String chatIdOfServerMessage(Map<String, dynamic> json, String myId) {
  String from = jsonString(json, 'from', '');
  return from == myId ? jsonString(json, 'to', '') : from;
}

/// The Connect tab's link to the server.
class ConnectService {
  // The one shared copy for the whole app.
  static final ConnectService instance = ConnectService._internal();
  ConnectService._internal();

  StreamSubscription<Map<String, dynamic>>? _events;
  int _nextClientNumber = 0;

  /// Listeners for "signal" events (call set-up), for Phase 5.
  final List<void Function(String fromUserId, Object? data)> signalListeners =
      [];

  /// Set when the server refused the saved token; the Connect tab shows
  /// it on the sign-in form.
  String sessionProblem = '';

  void _listen() {
    SocketService socket = SocketService.instance;
    socket.onConnected = _onConnected;
    _events ??= socket.events.listen(_onEvent);
  }

  /// Called once at start-up: a saved sign-in reconnects by itself.
  Future<void> start() async {
    _listen();
    AuthStore auth = AuthStore.instance;
    if (auth.isSignedIn) {
      await SocketService.instance.connect(auth.serverUrl);
    }
  }

  /// Signs in with email and password. Returns null on success, or a
  /// message for the user.
  Future<String?> signIn({
    required String serverUrl,
    required String email,
    required String password,
  }) async {
    return _authenticate(serverUrl, 'login', {
      'email': email.trim(),
      'password': password,
    });
  }

  /// Creates an account and signs it in. Returns null on success, or a
  /// message for the user.
  Future<String?> register({
    required String serverUrl,
    required String name,
    required String email,
    required String password,
    required String hearingStatus,
  }) async {
    return _authenticate(serverUrl, 'register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'hearingStatus': hearingStatus,
    });
  }

  Future<String?> _authenticate(
    String serverUrl,
    String type,
    Map<String, dynamic> fields,
  ) async {
    _listen();
    AuthStore.instance.setServerUrl(serverUrl);
    bool isConnected;
    try {
      isConnected = await SocketService.instance.connect(serverUrl);
    } on FormatException {
      return 'That server address is not valid';
    }
    if (!isConnected) {
      // Nobody is signed in, so there is no point in retrying for ever.
      await SocketService.instance.disconnect();
      return 'Cannot reach the server at '
          '${SocketService.instance.address ?? serverUrl}. Check the address '
          'and that the phone is on the same Wi-Fi.';
    }
    try {
      Map<String, dynamic> reply = await SocketService.instance.request(
        type,
        fields,
      );
      _keepAccount(reply);
      sessionProblem = '';
      await _syncAndFlush();
      return null;
    } on ServerError catch (error) {
      if (!AuthStore.instance.isSignedIn) {
        await SocketService.instance.disconnect();
      }
      return error.message;
    }
  }

  void _keepAccount(Map<String, dynamic> reply) {
    Map<String, dynamic> user = jsonObject(reply, 'user');
    String userId = jsonString(user, 'id', '');
    ChatStore.instance.useAccount(userId);
    AuthStore.instance.signIn(
      userId: userId,
      email: jsonString(user, 'email', ''),
      name: jsonString(user, 'name', ''),
      hearingStatus: jsonString(user, 'hearingStatus', ''),
      token: jsonString(reply, 'token', AuthStore.instance.token),
    );
  }

  /// Signs out on the server and on this phone.
  Future<void> signOut() async {
    String token = AuthStore.instance.token;
    if (SocketService.instance.isOnline && token.isNotEmpty) {
      try {
        await SocketService.instance.request('logout', {'token': token});
      } on ServerError {
        // Signed out on this phone anyway.
      }
    }
    await SocketService.instance.disconnect();
    AuthStore.instance.signOut();
    ChatStore.instance.forgetEverything();
  }

  /// Runs on every (re)connection while signed in.
  Future<void> _onConnected() async {
    AuthStore auth = AuthStore.instance;
    if (!auth.isSignedIn) {
      return;
    }
    try {
      Map<String, dynamic> reply = await SocketService.instance.request(
        'resume',
        {'token': auth.token},
      );
      _keepAccount(reply);
    } on ServerError catch (error) {
      if (error.message.contains('expired')) {
        // The server no longer knows this sign-in (for example its data
        // was wiped), so the user must sign in again.
        sessionProblem = error.message;
        await SocketService.instance.disconnect();
        auth.signOut();
        ChatStore.instance.changes.value++;
      }
      return;
    }
    await _syncAndFlush();
  }

  Future<void> _syncAndFlush() async {
    String myId = AuthStore.instance.userId;
    Map<String, dynamic> reply = await SocketService.instance.request('sync');
    List<Contact> contacts = [];
    for (Map<String, dynamic> json in jsonObjectList(
      reply['contacts'] as List<dynamic>? ?? [],
    )) {
      contacts.add(contactFromServer(json));
    }
    Map<String, List<ChatMessage>> threads = {};
    for (Map<String, dynamic> json in jsonObjectList(
      reply['messages'] as List<dynamic>? ?? [],
    )) {
      String chatId = chatIdOfServerMessage(json, myId);
      threads.putIfAbsent(chatId, () => []).add(messageFromServer(json, myId));
    }
    ChatStore.instance.applySync(contacts, threads);
    for (PendingMessage waiting in ChatStore.instance.pendingMessages()) {
      await _deliver(waiting.contactId, waiting.message);
    }
  }

  /// Adds a contact by the email of their ASL Coms account. Returns null
  /// on success, or a message for the user.
  Future<String?> addContact(String email) async {
    try {
      Map<String, dynamic> reply = await SocketService.instance.request(
        'addContact',
        {'email': email.trim()},
      );
      ChatStore.instance.upsertContact(
        contactFromServer(jsonObject(reply, 'contact')),
      );
      return null;
    } on ServerError catch (error) {
      if (error.message == 'Not connected to the server') {
        return 'You are offline. Adding a contact needs the server.';
      }
      return error.message;
    }
  }

  /// Sends a message. It shows at once; it travels now if the server is
  /// reachable, or as soon as the connection comes back.
  void sendMessage(String contactId, ChatMessage draft) {
    _nextClientNumber++;
    ChatMessage message = ChatMessage(
      type: draft.type,
      text: draft.text,
      isMine: true,
      time: draft.time,
      signId: draft.signId,
      replyToText: draft.replyToText,
      callDurationSeconds: draft.callDurationSeconds,
      isVideoCall: draft.isVideoCall,
      transcriptLines: draft.transcriptLines,
      clientId: 'c${DateTime.now().microsecondsSinceEpoch}-$_nextClientNumber',
      status: messageStatusSending,
    );
    ChatStore.instance.addMessage(contactId, message);
    if (SocketService.instance.isOnline) {
      unawaited(_deliver(contactId, message));
    }
  }

  Future<void> _deliver(String contactId, ChatMessage message) async {
    try {
      Map<String, dynamic> reply = await SocketService.instance.request(
        'send',
        {
          'to': contactId,
          'clientId': message.clientId,
          'message': {
            'type': message.type,
            'text': message.text,
            'signId': message.signId,
            'replyToText': message.replyToText,
            'callDurationSeconds': message.callDurationSeconds,
            'isVideoCall': message.isVideoCall,
            'transcriptLines': message.transcriptLines,
          },
        },
      );
      ChatMessage stored = messageFromServer(
        jsonObject(reply, 'message'),
        AuthStore.instance.userId,
      );
      ChatStore.instance.confirmSent(contactId, message.clientId, stored);
    } on ServerError {
      // It stays "sending" and is tried again after the next reconnect.
    }
  }

  /// Sends call set-up data to a contact (Phase 5). Returns null on
  /// success, or a message for the user.
  Future<String?> sendSignal(String contactId, Object? data) async {
    try {
      await SocketService.instance.request('signal', {
        'to': contactId,
        'data': data,
      });
      return null;
    } on ServerError catch (error) {
      return error.message;
    }
  }

  void _onEvent(Map<String, dynamic> event) {
    String myId = AuthStore.instance.userId;
    String type = jsonString(event, 'type', '');
    ChatStore chats = ChatStore.instance;
    if (type == 'message') {
      Map<String, dynamic> json = jsonObject(event, 'message');
      chats.receiveMessage(
        chatIdOfServerMessage(json, myId),
        messageFromServer(json, myId),
      );
    } else if (type == 'delivered') {
      chats.markDelivered(jsonString(event, 'messageId', ''));
    } else if (type == 'presence') {
      bool isOnline = jsonBool(event, 'online', false);
      chats.setPresence(
        jsonString(event, 'userId', ''),
        isOnline,
        presenceLine(isOnline, jsonInt(event, 'lastSeen', 0)),
      );
    } else if (type == 'contactAdded') {
      chats.upsertContact(contactFromServer(jsonObject(event, 'contact')));
    } else if (type == 'signal') {
      for (void Function(String, Object?) listener in List.of(
        signalListeners,
      )) {
        listener(jsonString(event, 'from', ''), event['data']);
      }
    }
  }

  /// Forgets the event subscription. Only the tests use this.
  void forgetForTests() {
    _events?.cancel();
    _events = null;
    sessionProblem = '';
    signalListeners.clear();
  }
}
