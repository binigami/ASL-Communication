// Small helpers shared by our widget tests.
// They give every test a tall phone sized window, wrap a page in the real
// app theme, and empty the shared stores, so no test depends on another.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/app_storage.dart';
import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/favorites_store.dart';
import 'package:final_project/data/phrase_store.dart';
import 'package:final_project/data/profile_store.dart';
import 'package:final_project/data/progress_store.dart';
import 'package:final_project/data/storage_service.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/theme/app_theme.dart';

/// Gives the test a tall window, so a long page is not cut off and taps
/// land on the button the test is aiming at. The size is put back after
/// the test by addTearDown.
void useTallTestScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(440, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Wraps one page in a MaterialApp with our theme, the way the real app
/// does, so pushed screens and SnackBars work inside a test.
Widget wrapPage(Widget page) {
  return MaterialApp(
    theme: AppTheme.buildLightTheme(),
    home: Scaffold(body: page),
  );
}

/// Removes any SnackBar that is still on screen. Flutter keeps the next
/// SnackBar in a queue behind the one before it, so a test that checks
/// several messages in a row has to clear each one first.
Future<void> clearSnackBars(WidgetTester tester) async {
  ScaffoldMessengerState messenger = tester.state<ScaffoldMessengerState>(
    find.byType(ScaffoldMessenger).first,
  );
  messenger.clearSnackBars();
  await tester.pumpAndSettle();
}

/// Empties every shared store. Tests call this in setUp, because a
/// singleton keeps its values for the whole test run otherwise.
///
/// The storage service is closed as well, so a store that saves itself
/// during a test writes nowhere. A test that wants to check saving opens
/// storage itself with useMockStorage().
void clearAllStores() {
  StorageService.instance.reset();
  AlertStore.instance.clearAll();
  AuthStore.instance.clearAll();
  ChatStore.instance.clearAll();
  FavoritesStore.instance.clearAll();
  PhraseStore.instance.clearAll();
  ProfileStore.instance.clearAll();
  ProgressStore.instance.clearAll();
}

/// Opens an empty in-memory shared_preferences for one test and gives the
/// stores their default values. The round-trip tests use this before they
/// change something and read it back.
Future<void> useMockStorage() async {
  SharedPreferences.setMockInitialValues({});
  StorageService.instance.reset();
  await StorageService.instance.init();
  await StorageService.instance.clear();
  clearAllStoresInMemory();
}

/// Empties every store in memory without closing the storage service, so a
/// round-trip test can simulate a restart: clear memory, then load() reads
/// the saved values back.
void clearAllStoresInMemory() {
  AlertStore.instance.clearAll();
  AuthStore.instance.clearAll();
  ChatStore.instance.clearAll();
  FavoritesStore.instance.clearAll();
  PhraseStore.instance.clearAll();
  ProfileStore.instance.clearAll();
  ProgressStore.instance.clearAll();
}

/// Pretends the app was closed and opened again: every store is emptied in
/// memory and then read back from the storage that is already open.
Future<void> restartAppStores() async {
  clearAllStoresInMemory();
  await loadAllStores();
}

/// Signs the app in as Aaiz and fills the chats with our storyboard, with
/// no server: Sara, Ayesha, Hamza and Maryam, and Sara's two opening
/// messages. For screen tests that only need something to show. Messages
/// sent in such a test wait in the outbox, because nothing is connected;
/// tests of the real server flow use signInToDemo() from server_harness.
void seedDemoChats() {
  AuthStore.instance.signIn(
    userId: 'me',
    email: 'aaiz@example.com',
    name: 'Aaiz',
    token: 'test-token',
  );
  ChatStore store = ChatStore.instance;
  store.ownerUserId = 'me';
  store.contacts
    ..clear()
    ..addAll(const [
      Contact(
        id: 'sara',
        name: 'Sara',
        email: 'sara@example.com',
        hearingStatus: 'Hearing',
        statusLine: 'Online',
        isOnline: true,
      ),
      Contact(
        id: 'ayesha',
        name: 'Ayesha',
        email: 'ayesha@example.com',
        hearingStatus: 'Deaf',
        statusLine: 'Last seen 10:20',
      ),
      Contact(
        id: 'hamza',
        name: 'Hamza',
        email: 'hamza@example.com',
        hearingStatus: 'Hard of hearing',
        statusLine: 'Online',
        isOnline: true,
      ),
      Contact(
        id: 'maryam',
        name: 'Maryam',
        email: 'maryam@example.com',
        hearingStatus: 'Deaf',
        statusLine: 'Last seen 09:40',
      ),
    ]);
  store.messagesByContactId
    ..clear()
    ..['sara'] = [
      ChatMessage(
        type: messageTypeText,
        text: 'Shall we meet tomorrow?',
        isMine: false,
        time: DateTime(2026, 5, 4, 10, 15),
        id: 'm1',
        status: messageStatusReceived,
      ),
      ChatMessage(
        type: messageTypeText,
        text: 'Yes, at the library.',
        isMine: true,
        time: DateTime(2026, 5, 4, 10, 17),
        id: 'm2',
        status: messageStatusDelivered,
      ),
    ];
}
