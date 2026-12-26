// Everything the server remembers: accounts, sign-in tokens, who is in
// whose contact list, and every chat message. It lives in memory and, when
// a file path is given, is written to one JSON file half a second after
// each change, so a restart of the server loses nothing.
//
// A JSON file is plenty for a class project with a handful of users; the
// rest of the server only talks to this class, so it could be swapped for a
// real database without touching the protocol.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// One account.
class UserRecord {
  UserRecord({
    required this.id,
    required this.name,
    required this.email,
    required this.hearingStatus,
    required this.salt,
    required this.passwordHash,
    required this.lastSeen,
  });

  final String id;
  String name;
  final String email;
  String hearingStatus;
  final String salt;
  final String passwordHash;

  /// When the user was last connected, in milliseconds since the epoch.
  int lastSeen;

  /// What other users may see about this account.
  Map<String, dynamic> publicJson({required bool online}) {
    return {
      'id': id,
      'name': name,
      'email': email,
      'hearingStatus': hearingStatus,
      'online': online,
      'lastSeen': lastSeen,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'hearingStatus': hearingStatus,
      'salt': salt,
      'passwordHash': passwordHash,
      'lastSeen': lastSeen,
    };
  }

  factory UserRecord.fromJson(Map<String, dynamic> json) {
    return UserRecord(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      hearingStatus: (json['hearingStatus'] as String?) ?? 'Deaf',
      salt: json['salt'] as String,
      passwordHash: json['passwordHash'] as String,
      lastSeen: (json['lastSeen'] as int?) ?? 0,
    );
  }
}

/// The fields a chat message carries, besides who and when.
const List<String> messageContentFields = [
  'type',
  'text',
  'signId',
  'replyToText',
  'callDurationSeconds',
  'isVideoCall',
  'transcriptLines',
];

/// The server's memory.
class HubDatabase {
  HubDatabase({this.filePath}) {
    _load();
  }

  /// Where the data is saved, or null to keep it in memory only (tests).
  final String? filePath;

  /// Accounts by id.
  final Map<String, UserRecord> users = {};

  /// Sign-in tokens: token -> user id.
  final Map<String, String> sessions = {};

  /// Contact lists: user id -> the ids of their contacts. Always mutual.
  final Map<String, Set<String>> contacts = {};

  /// Every message, oldest first. Each one is a JSON map with id, from,
  /// to, time, delivered and the [messageContentFields].
  final List<Map<String, dynamic>> messages = [];

  int _nextNumber = 1;
  Timer? _saveTimer;

  /// Returns a new id such as 'u7' or 'm42'.
  String newId(String prefix) {
    String id = '$prefix$_nextNumber';
    _nextNumber++;
    _scheduleSave();
    return id;
  }

  /// Returns the account that uses [email], or null.
  UserRecord? userByEmail(String email) {
    String wanted = email.trim().toLowerCase();
    for (UserRecord user in users.values) {
      if (user.email == wanted) {
        return user;
      }
    }
    return null;
  }

  /// Returns the contact ids of [userId] (never null).
  Set<String> contactsOf(String userId) {
    return contacts.putIfAbsent(userId, () => <String>{});
  }

  /// Every message [userId] sent or received, oldest first.
  List<Map<String, dynamic>> messagesOf(String userId) {
    return messages
        .where(
          (Map<String, dynamic> message) =>
              message['from'] == userId || message['to'] == userId,
        )
        .toList();
  }

  /// Call after any change: the file is written shortly afterwards, once
  /// for a burst of changes instead of once per change.
  void changed() => _scheduleSave();

  void _scheduleSave() {
    if (filePath == null) {
      return;
    }
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), saveNow);
  }

  /// Writes the file now. The write goes to a temporary file first and is
  /// then renamed, so a crash in the middle cannot leave half a file.
  void saveNow() {
    String? path = filePath;
    if (path == null) {
      return;
    }
    _saveTimer?.cancel();
    Map<String, dynamic> data = {
      'nextNumber': _nextNumber,
      'users': users.values.map((UserRecord user) => user.toJson()).toList(),
      'sessions': sessions,
      'contacts': contacts.map(
        (String id, Set<String> ids) => MapEntry(id, ids.toList()),
      ),
      'messages': messages,
    };
    File file = File(path);
    file.parent.createSync(recursive: true);
    File temporary = File('$path.tmp');
    temporary.writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert(data),
    );
    temporary.renameSync(path);
  }

  void _load() {
    String? path = filePath;
    if (path == null || !File(path).existsSync()) {
      return;
    }
    Map<String, dynamic> data =
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    _nextNumber = (data['nextNumber'] as int?) ?? 1;
    for (dynamic json in (data['users'] as List<dynamic>? ?? [])) {
      UserRecord user = UserRecord.fromJson(json as Map<String, dynamic>);
      users[user.id] = user;
    }
    (data['sessions'] as Map<String, dynamic>? ?? {}).forEach((
      String token,
      dynamic userId,
    ) {
      sessions[token] = userId as String;
    });
    (data['contacts'] as Map<String, dynamic>? ?? {}).forEach((
      String userId,
      dynamic ids,
    ) {
      contacts[userId] = (ids as List<dynamic>).cast<String>().toSet();
    });
    for (dynamic message in (data['messages'] as List<dynamic>? ?? [])) {
      messages.add(Map<String, dynamic>.from(message as Map));
    }
  }

  /// Stops the pending save timer, writing first. Called on shutdown.
  void close() {
    if (_saveTimer?.isActive ?? false) {
      saveNow();
    }
    _saveTimer?.cancel();
  }
}
