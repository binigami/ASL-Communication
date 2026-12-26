// The plain data class for one person in the Connect tab. The list comes
// from the ASL Coms server; ChatStore keeps a copy in shared_preferences so
// the chats can still be read without a connection.

import 'package:final_project/data/json_read.dart';

/// One person the user can chat with or call.
class Contact {
  const Contact({
    required this.id,
    required this.name,
    required this.email,
    required this.hearingStatus,
    required this.statusLine,
    this.isOnline = false,
  });

  /// A short unique name, for example 'sara'.
  final String id;

  /// The name shown in the chat list, for example 'Sara'.
  final String name;

  /// The email the contact was added with.
  final String email;

  /// 'Deaf', 'Hard of hearing' or 'Hearing'.
  final String hearingStatus;

  /// 'Online' or a line such as 'Last seen 10:20'.
  final String statusLine;

  /// True while the contact has the app open, as the server last said.
  final bool isOnline;

  /// Returns the one or two letters shown in the round avatar.
  String initials() {
    if (name.isEmpty) {
      return '?';
    }
    return name[0].toUpperCase();
  }

  /// Turns the contact into the map that gets saved.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'hearingStatus': hearingStatus,
      'statusLine': statusLine,
      'isOnline': isOnline,
    };
  }

  /// Rebuilds a contact from a saved map.
  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: jsonString(json, 'id', ''),
      name: jsonString(json, 'name', ''),
      email: jsonString(json, 'email', ''),
      hearingStatus: jsonString(json, 'hearingStatus', 'Deaf'),
      statusLine: jsonString(json, 'statusLine', ''),
      isOnline: jsonBool(json, 'isOnline', false),
    );
  }
}
