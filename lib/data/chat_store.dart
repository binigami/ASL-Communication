// The one shared copy of the contacts, the chats and the call history.
// The ASL Coms server owns the contacts and the messages; this store is the
// phone's copy of them. ConnectService fills it from the server ("sync"
// after every sign-in or reconnect) and from the events the server pushes
// (a new message, a delivery tick, a contact coming online).
//
// The copy is saved in shared_preferences, so the chats can still be read
// with no connection, and a message written while offline waits here with
// the status "sending" until the connection comes back.
//
// Screens listen to [changes] and redraw, because a message can now arrive
// while a chat is open, without the user doing anything.

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/storage_service.dart';
import 'package:final_project/models/call_record.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';

/// A message waiting to be sent, with the chat it belongs to.
class PendingMessage {
  const PendingMessage(this.contactId, this.message);
  final String contactId;
  final ChatMessage message;
}

/// Keeps the contacts, their messages and the finished calls.
class ChatStore {
  // The one shared copy of the chats for the whole app.
  static final ChatStore instance = ChatStore._internal();
  ChatStore._internal();

  /// The people the user can chat with, in the order the server sent them.
  final List<Contact> contacts = [];

  /// The messages of each chat, keyed by contact id, oldest first.
  final Map<String, List<ChatMessage>> messagesByContactId = {};

  /// The finished calls, newest first.
  final List<CallRecord> callRecords = [];

  /// The account the saved chats belong to.
  String ownerUserId = '';

  /// Goes up by one after every change, so screens can listen and redraw.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Reads the saved contacts, messages and calls back.
  Future<void> load() async {
    StorageService storage = StorageService.instance;
    DateTime fallback = DateTime.now();
    ownerUserId = storage.readString(StorageKeys.chatOwner, '');

    contacts.clear();
    List<dynamic> savedContacts = storage.readJsonArray(StorageKeys.contacts);
    for (Map<String, dynamic> json in jsonObjectList(savedContacts)) {
      contacts.add(Contact.fromJson(json));
    }

    messagesByContactId.clear();
    Map<String, dynamic> savedMessages = storage.readJsonObject(
      StorageKeys.messages,
    );
    for (String contactId in savedMessages.keys) {
      List<ChatMessage> thread = [];
      Object? entries = savedMessages[contactId];
      if (entries is List) {
        for (Map<String, dynamic> json in jsonObjectList(entries)) {
          thread.add(ChatMessage.fromJson(json, fallback));
        }
      }
      messagesByContactId[contactId] = thread;
    }

    callRecords.clear();
    List<dynamic> savedCalls = storage.readJsonArray(StorageKeys.callRecords);
    for (Map<String, dynamic> json in jsonObjectList(savedCalls)) {
      callRecords.add(CallRecord.fromJson(json, fallback));
    }

    // Contacts saved before Phase 4 were sample data with ids like 'sara'
    // and no owner. They are not real accounts, so they are dropped.
    if (ownerUserId.isEmpty) {
      contacts.clear();
      messagesByContactId.clear();
      callRecords.clear();
    }
  }

  /// Writes the contacts, the messages and the calls to the phone.
  Future<void> save() async {
    StorageService storage = StorageService.instance;
    await storage.writeString(StorageKeys.chatOwner, ownerUserId);

    List<dynamic> contactMaps = [];
    for (Contact contact in contacts) {
      contactMaps.add(contact.toJson());
    }
    await storage.writeJsonArray(StorageKeys.contacts, contactMaps);

    Map<String, dynamic> messageMap = {};
    for (String contactId in messagesByContactId.keys) {
      List<dynamic> thread = [];
      for (ChatMessage message in messagesFor(contactId)) {
        thread.add(message.toJson());
      }
      messageMap[contactId] = thread;
    }
    await storage.writeJsonObject(StorageKeys.messages, messageMap);

    List<dynamic> callMaps = [];
    for (CallRecord record in callRecords) {
      callMaps.add(record.toJson());
    }
    await storage.writeJsonArray(StorageKeys.callRecords, callMaps);
  }

  /// Saves and tells the listening screens that something changed.
  void _changed() {
    changes.value = changes.value + 1;
    unawaited(save());
  }

  /// Makes sure the saved chats belong to [userId]. Another account's
  /// chats are wiped, so one person never sees another person's messages
  /// on a shared phone.
  void useAccount(String userId) {
    if (ownerUserId == userId) {
      return;
    }
    ownerUserId = userId;
    contacts.clear();
    messagesByContactId.clear();
    callRecords.clear();
    _changed();
  }

  /// Returns the contact with this id, or null when the id is unknown.
  Contact? findContact(String contactId) {
    for (Contact contact in contacts) {
      if (contact.id == contactId) {
        return contact;
      }
    }
    return null;
  }

  /// Returns the messages of one chat, oldest first. A chat that has no
  /// messages yet gets an empty list, so the screens never see null.
  List<ChatMessage> messagesFor(String contactId) {
    List<ChatMessage>? messages = messagesByContactId[contactId];
    if (messages != null) {
      return messages;
    }
    List<ChatMessage> newMessages = [];
    messagesByContactId[contactId] = newMessages;
    return newMessages;
  }

  /// Adds one message to the end of a chat.
  void addMessage(String contactId, ChatMessage message) {
    messagesFor(contactId).add(message);
    _changed();
  }

  /// Adds a message the server pushed, unless it is already there.
  void receiveMessage(String contactId, ChatMessage message) {
    List<ChatMessage> thread = messagesFor(contactId);
    for (ChatMessage existing in thread) {
      if (message.id.isNotEmpty && existing.id == message.id) {
        return;
      }
    }
    thread.add(message);
    _changed();
  }

  /// Replaces the "sending" bubble with [clientId] by the server's copy.
  void confirmSent(String contactId, String clientId, ChatMessage stored) {
    List<ChatMessage> thread = messagesFor(contactId);
    for (int index = 0; index < thread.length; index++) {
      if (thread[index].clientId == clientId) {
        // A delivery tick can arrive before the reply to the send, so a
        // message already marked delivered is not set back to sent.
        String status = thread[index].status == messageStatusDelivered
            ? messageStatusDelivered
            : stored.status;
        thread[index] = stored.copyWith(status: status);
        _changed();
        return;
      }
    }
    receiveMessage(contactId, stored);
  }

  /// Marks the message with this server id as delivered.
  void markDelivered(String messageId) {
    for (List<ChatMessage> thread in messagesByContactId.values) {
      for (int index = 0; index < thread.length; index++) {
        if (thread[index].id == messageId) {
          thread[index] = thread[index].copyWith(
            status: messageStatusDelivered,
          );
          _changed();
          return;
        }
      }
    }
  }

  /// Every message still waiting to be sent, oldest first.
  List<PendingMessage> pendingMessages() {
    List<PendingMessage> pending = [];
    for (String contactId in messagesByContactId.keys) {
      for (ChatMessage message in messagesFor(contactId)) {
        if (message.isMine && message.status == messageStatusSending) {
          pending.add(PendingMessage(contactId, message));
        }
      }
    }
    pending.sort(
      (PendingMessage a, PendingMessage b) =>
          a.message.time.compareTo(b.message.time),
    );
    return pending;
  }

  /// Puts in the contacts and messages the server sent after a sign-in.
  /// Messages still waiting on this phone are kept at the end of their
  /// chats, because the server has not seen them yet.
  void applySync(
    List<Contact> serverContacts,
    Map<String, List<ChatMessage>> serverMessages,
  ) {
    List<PendingMessage> pending = pendingMessages();
    contacts
      ..clear()
      ..addAll(serverContacts);
    messagesByContactId.clear();
    serverMessages.forEach((String contactId, List<ChatMessage> thread) {
      messagesByContactId[contactId] = List<ChatMessage>.of(thread);
    });
    for (PendingMessage waiting in pending) {
      messagesFor(waiting.contactId).add(waiting.message);
    }
    _changed();
  }

  /// Adds a contact, or updates it when it is already in the list.
  void upsertContact(Contact contact) {
    for (int index = 0; index < contacts.length; index++) {
      if (contacts[index].id == contact.id) {
        contacts[index] = contact;
        _changed();
        return;
      }
    }
    contacts.add(contact);
    _changed();
  }

  /// Adds a new contact to the end of the list.
  void addContact(Contact contact) => upsertContact(contact);

  /// Updates whether a contact is online.
  void setPresence(String contactId, bool isOnline, String statusLine) {
    Contact? contact = findContact(contactId);
    if (contact == null) {
      return;
    }
    upsertContact(
      Contact(
        id: contact.id,
        name: contact.name,
        email: contact.email,
        hearingStatus: contact.hearingStatus,
        statusLine: statusLine,
        isOnline: isOnline,
      ),
    );
  }

  /// Returns the text of the newest message of a chat, or '' when the chat
  /// is still empty. The chat list shows it under the name.
  String lastMessageText(String contactId) {
    List<ChatMessage> messages = messagesFor(contactId);
    if (messages.isEmpty) {
      return '';
    }
    ChatMessage last = messages[messages.length - 1];
    if (last.type == messageTypeAslCard) {
      return 'Sign card: ${last.text}';
    }
    if (last.type == messageTypeCallSummary) {
      return last.callSummaryTitle();
    }
    return last.text;
  }

  /// Returns the time of the newest message, or '' for an empty chat.
  String lastMessageTime(String contactId) {
    List<ChatMessage> messages = messagesFor(contactId);
    if (messages.isEmpty) {
      return '';
    }
    return messages[messages.length - 1].clockTime();
  }

  /// Tells whether a contact with this email already exists.
  bool hasContactWithEmail(String email) {
    String wanted = email.trim().toLowerCase();
    for (Contact contact in contacts) {
      if (contact.email.toLowerCase() == wanted) {
        return true;
      }
    }
    return false;
  }

  /// Saves one finished call at the top of the call history.
  void addCallRecord(CallRecord record) {
    callRecords.insert(0, record);
    _changed();
  }

  /// Forgets everything on screen and on the phone, for Sign out.
  void forgetEverything() {
    ownerUserId = '';
    contacts.clear();
    messagesByContactId.clear();
    callRecords.clear();
    _changed();
  }

  /// Empties the store in memory only. The tests call this in setUp.
  void clearAll() {
    ownerUserId = '';
    contacts.clear();
    messagesByContactId.clear();
    callRecords.clear();
  }
}
