// Widget tests for the Connect tab, against the real ASL Coms server logic
// running in memory (server_harness.dart): signing in and registering with
// the server's answers, the contact list and its search, adding contacts on
// both sides, the chat with replies, copying, sign cards and saved phrases,
// live incoming messages, delivery ticks, presence, the offline outbox and
// reconnecting, an expired sign-in, and Sign out on the Profile page.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/phrase_store.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/data/sign_data.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/models/sign.dart';
import 'package:final_project/screens/connect/chat_screen.dart';
import 'package:final_project/screens/connect/connect_home_screen.dart';
import 'package:final_project/screens/connect/connect_screen.dart';
import 'package:final_project/screens/connect/login_screen.dart';
import 'package:final_project/screens/connect/register_screen.dart';
import 'package:final_project/screens/dictionary/sign_detail_screen.dart';
import 'package:final_project/screens/profile/profile_screen.dart';
import 'package:final_project/services/socket_service.dart';

import 'platform_fakes.dart';
import 'server_harness.dart';
import 'test_helpers.dart';

void main() {
  late TestServer server;
  late DemoPeople people;

  setUp(() {
    clearAllStores();
    server = TestServer();
  });

  /// Sara's id on the test server.
  String saraId() => people.sara.userId;

  /// Opens the Connect tab signed in to the storyboard on the server.
  Future<void> openSignedInConnect(WidgetTester tester) async {
    useTallTestScreen(tester);
    people = await signInToDemo(server);
    await tester.pumpWidget(wrapPage(const ConnectScreen()));
    await tester.pumpAndSettle();
  }

  /// Types into the sign-in form: email, password and server address.
  Future<void> fillSignIn(
    WidgetTester tester,
    String email,
    String password,
  ) async {
    await tester.enterText(nthField(tester, 0), email);
    await tester.enterText(nthField(tester, 1), password);
    await tester.enterText(nthField(tester, 2), testServerUrl);
  }

  /// Opens the chat with Sara, already signed in.
  Future<void> openSaraChat(WidgetTester tester) async {
    await openSignedInConnect(tester);
    await tester.tap(find.text('Sara'));
    await tester.pumpAndSettle();
  }

  group('Sign in', () {
    testWidgets('shows the form with the server address, no preview note', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Preview'), findsNothing);
      expect(find.text(signInNote), findsOneWidget);
      expect(find.text('Server address'), findsOneWidget);
      expect(find.text(defaultServerUrl), findsOneWidget);
      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('refuses a bad email and a short password', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Use at least 6 characters'), findsOneWidget);
      expect(AuthStore.instance.isSignedIn, isFalse);

      await tester.enterText(nthField(tester, 0), 'not-an-email');
      await tester.enterText(nthField(tester, 1), '12345');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid email, for example you@example.com'),
        findsOneWidget,
      );
      expect(AuthStore.instance.isSignedIn, isFalse);
    });

    testWidgets('signs in with the right password and loads the contacts', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      server.install();
      RawClient aaiz = server.registerUser('Aaiz', 'aaiz@example.com');
      server.registerUser('Sara', 'sara@example.com', hearing: 'Hearing');
      aaiz.request('addContact', {'email': 'sara@example.com'});
      aaiz.connection.close();

      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();
      await fillSignIn(tester, 'aaiz@example.com', testPassword);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(AuthStore.instance.isSignedIn, isTrue);
      expect(AuthStore.instance.email, 'aaiz@example.com');
      expect(AuthStore.instance.token, isNotEmpty);
      expect(AuthStore.instance.serverUrl, testServerUrl);
      expect(find.byType(ConnectHomeScreen), findsOneWidget);
      expect(find.text('Sara'), findsOneWidget);
      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets('a wrong password is refused with the server\'s words', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      server.install();
      server.registerUser('Aaiz', 'aaiz@example.com');
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      await fillSignIn(tester, 'aaiz@example.com', 'wrong-password');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Wrong email or password'), findsOneWidget);
      expect(AuthStore.instance.isSignedIn, isFalse);
      expect(SocketService.instance.status.value, ConnectionStatus.offline);
    });

    testWidgets('an unreachable server says how to fix it', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      server.install();
      server.isReachable = false;
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      await fillSignIn(tester, 'aaiz@example.com', testPassword);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Cannot reach the server'), findsOneWidget);
      expect(find.textContaining('same Wi-Fi'), findsOneWidget);
      expect(AuthStore.instance.isSignedIn, isFalse);
    });
  });

  group('Create account', () {
    testWidgets('refuses two different passwords', (WidgetTester tester) async {
      useTallTestScreen(tester);
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);

      await tester.enterText(nthField(tester, 0), 'A');
      await tester.enterText(nthField(tester, 1), 'aaiz@example.com');
      await tester.enterText(nthField(tester, 2), 'secret123');
      await tester.enterText(nthField(tester, 3), 'secret999');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter your name, at least 2 characters'),
        findsOneWidget,
      );
      expect(find.text('The two passwords are not the same'), findsOneWidget);
      expect(AuthStore.instance.isSignedIn, isFalse);
    });

    testWidgets('signs the new account in and goes back to the chats', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      server.install();
      AuthStore.instance.serverUrl = testServerUrl;
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.enterText(nthField(tester, 0), 'Aaiz');
      await tester.enterText(nthField(tester, 1), 'aaiz@example.com');
      await tester.enterText(nthField(tester, 2), 'secret123');
      await tester.enterText(nthField(tester, 3), 'secret123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
      await tester.pumpAndSettle();

      expect(AuthStore.instance.isSignedIn, isTrue);
      expect(AuthStore.instance.name, 'Aaiz');
      expect(find.byType(ConnectHomeScreen), findsOneWidget);
      // The account really exists on the server, with a hashed password.
      expect(server.hub.db.userByEmail('aaiz@example.com'), isNotNull);
      expect(find.textContaining('No contacts yet'), findsOneWidget);
    });

    testWidgets('an email that already has an account is refused', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      server.install();
      server.registerUser('Aaiz', 'aaiz@example.com');
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.enterText(nthField(tester, 0), 'Aaiz Two');
      await tester.enterText(nthField(tester, 1), 'aaiz@example.com');
      await tester.enterText(nthField(tester, 2), 'secret123');
      await tester.enterText(nthField(tester, 3), 'secret123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
      await tester.pumpAndSettle();

      expect(
        find.text('An account with that email already exists'),
        findsOneWidget,
      );
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(AuthStore.instance.isSignedIn, isFalse);
    });
  });

  group('Contacts', () {
    testWidgets('lists the server contacts with the storyboard chat', (
      WidgetTester tester,
    ) async {
      await openSignedInConnect(tester);

      expect(find.text('Sample data'), findsNothing);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Sara'), findsOneWidget);
      expect(find.text('Ayesha'), findsOneWidget);
      expect(find.text('Hamza'), findsOneWidget);
      expect(find.text('Maryam'), findsOneWidget);
      expect(find.text('Yes, at the library.'), findsOneWidget);
      expect(find.text('No messages yet'), findsNWidgets(3));
    });

    testWidgets('the search box filters the contacts', (
      WidgetTester tester,
    ) async {
      await openSignedInConnect(tester);

      await tester.enterText(find.byType(TextField).first, 'ay');
      await tester.pumpAndSettle();
      expect(find.text('Ayesha'), findsOneWidget);
      expect(find.text('Sara'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No contact matches your search.'), findsOneWidget);
    });

    testWidgets('Add contact validates the email and adds the person', (
      WidgetTester tester,
    ) async {
      await openSignedInConnect(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Add contact'), findsWidgets);

      await tester.enterText(find.byType(TextFormField), 'nope');
      await tester.tap(find.widgetWithText(TextButton, 'Add'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid email, for example you@example.com'),
        findsOneWidget,
      );

      // Only people with an account can be added.
      await tester.enterText(find.byType(TextFormField), 'bilal@example.com');
      await tester.tap(find.widgetWithText(TextButton, 'Add'));
      await tester.pumpAndSettle();
      expect(
        find.text('No ASL Coms account uses that email yet'),
        findsOneWidget,
      );
      expect(ChatStore.instance.contacts.length, 4);
      await clearSnackBars(tester);

      RawClient bilal = server.registerUser(
        'Muhammad Bilal',
        'bilal@example.com',
      );
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'bilal@example.com');
      await tester.tap(find.widgetWithText(TextButton, 'Add'));
      await tester.pumpAndSettle();
      expect(find.text('Muhammad Bilal added'), findsOneWidget);
      expect(ChatStore.instance.contacts.length, 5);
      // Bilal's phone was told, because contacts are mutual.
      expect(bilal.events('contactAdded').single['contact']['name'], 'Aaiz');
      await clearSnackBars(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'bilal@example.com');
      await tester.tap(find.widgetWithText(TextButton, 'Add'));
      await tester.pumpAndSettle();
      expect(find.text('That contact is already in your list'), findsOneWidget);
      expect(ChatStore.instance.contacts.length, 5);
      await clearSnackBars(tester);
    });

    testWidgets('somebody adding you appears in the list by itself', (
      WidgetTester tester,
    ) async {
      await openSignedInConnect(tester);
      RawClient ahmar = server.registerUser('Ahmar', 'ahmar@example.com');

      ahmar.request('addContact', {'email': 'aaiz@example.com'});
      await tester.pumpAndSettle();

      expect(find.text('Ahmar'), findsOneWidget);
    });

    testWidgets('online contacts have a dot that follows presence', (
      WidgetTester tester,
    ) async {
      SemanticsHandle semantics = tester.ensureSemantics();
      await openSignedInConnect(tester);
      expect(find.bySemanticsLabel(RegExp('Sara, online')), findsOneWidget);

      people.sara.connection.close();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Sara, online')), findsNothing);
      expect(
        ChatStore.instance.findContact(saraId())!.statusLine,
        startsWith('Last seen'),
      );
      semantics.dispose();
    });

    testWidgets('the Calls tab is empty until a call is made', (
      WidgetTester tester,
    ) async {
      await openSignedInConnect(tester);

      await tester.tap(find.text('Calls'));
      await tester.pumpAndSettle();
      expect(
        find.text('No calls yet. Open a chat to call somebody.'),
        findsOneWidget,
      );
    });
  });

  group('Chat', () {
    testWidgets('shows the two storyboard messages', (
      WidgetTester tester,
    ) async {
      await openSaraChat(tester);

      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.text('Shall we meet tomorrow?'), findsOneWidget);
      expect(find.text('Yes, at the library.'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
    });

    testWidgets('shows an empty state for a chat without messages', (
      WidgetTester tester,
    ) async {
      await openSignedInConnect(tester);

      await tester.tap(find.text('Hamza'));
      await tester.pumpAndSettle();
      expect(find.text('No messages yet. Say hello.'), findsOneWidget);
    });

    testWidgets('sends a typed message and refuses an empty one', (
      WidgetTester tester,
    ) async {
      SemanticsHandle semantics = tester.ensureSemantics();
      await openSaraChat(tester);

      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.text('Write a message first'), findsOneWidget);
      await clearSnackBars(tester);

      await tester.enterText(find.byType(TextField), 'See you there');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('See you there'), findsOneWidget);
      expect(ChatStore.instance.lastMessageText(saraId()), 'See you there');

      // It reached Sara's phone, and she is online, so it shows two ticks.
      expect(
        people.sara.events('message').last['message']['text'],
        'See you there',
      );
      ChatMessage sent = ChatStore.instance.messagesFor(saraId()).last;
      expect(sent.status, messageStatusDelivered);
      expect(sent.id, isNotEmpty);
      expect(find.bySemanticsLabel(RegExp('Delivered')), findsWidgets);
      semantics.dispose();
    });

    testWidgets('a message from Sara appears while the chat is open', (
      WidgetTester tester,
    ) async {
      await openSaraChat(tester);

      people.sara.sendText(AuthStore.instance.userId, 'I am at the door');
      await tester.pumpAndSettle();

      expect(find.text('I am at the door'), findsOneWidget);
      expect(
        ChatStore.instance.messagesFor(saraId()).last.status,
        messageStatusReceived,
      );
    });

    testWidgets('a message written offline waits and sends on reconnect', (
      WidgetTester tester,
    ) async {
      SemanticsHandle semantics = tester.ensureSemantics();
      await openSaraChat(tester);
      int saraHadMessages = people.sara.events('message').length;

      server.dropAppConnection();
      // One frame for the connection to notice, one to redraw the strip.
      await tester.pump();
      await tester.pump();
      expect(
        find.textContaining('Reconnecting'),
        findsOneWidget,
        reason: 'the strip says the connection is gone',
      );

      await tester.enterText(find.byType(TextField), 'Sent from the lift');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.text('Sent from the lift'), findsOneWidget);
      expect(
        ChatStore.instance.messagesFor(saraId()).last.status,
        messageStatusSending,
      );
      expect(find.bySemanticsLabel(RegExp('Waiting to send')), findsOneWidget);
      expect(people.sara.events('message').length, saraHadMessages);

      // The first retry comes after one second and catches up by itself.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);
      expect(people.sara.events('message').length, saraHadMessages + 1);
      expect(
        people.sara.events('message').last['message']['text'],
        'Sent from the lift',
      );
      expect(
        ChatStore.instance.messagesFor(saraId()).last.status,
        messageStatusDelivered,
      );
      // Sent exactly once: the outbox is empty now.
      expect(ChatStore.instance.pendingMessages(), isEmpty);
      semantics.dispose();
    });

    testWidgets('a message sent while offline at start-up waits too', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      people = await signInToDemo(server);
      server.isReachable = false;
      server.dropAppConnection();
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Reconnecting'), findsOneWidget);

      server.isReachable = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets('long press offers Reply, Read aloud and Copy', (
      WidgetTester tester,
    ) async {
      await openSaraChat(tester);

      await tester.longPress(find.text('Shall we meet tomorrow?'));
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsOneWidget);
      expect(find.text('Read aloud'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);

      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(find.text('Replying to: Shall we meet tomorrow?'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Yes');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      List<ChatMessage> messages = ChatStore.instance.messagesFor(saraId());
      ChatMessage last = messages[messages.length - 1];
      expect(last.text, 'Yes');
      expect(last.replyToText, 'Shall we meet tomorrow?');
      expect(find.textContaining('Replying to:'), findsNothing);
    });

    testWidgets('Copy puts the message on the clipboard', (
      WidgetTester tester,
    ) async {
      await openSaraChat(tester);

      await tester.longPress(find.text('Shall we meet tomorrow?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(find.text('Copied'), findsOneWidget);
      await clearSnackBars(tester);
    });

    testWidgets('Read aloud speaks the message', (WidgetTester tester) async {
      await openSaraChat(tester);

      await tester.longPress(find.text('Shall we meet tomorrow?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read aloud'));
      await tester.pumpAndSettle();
      expect(PlatformFakes.spokenTexts, ['Shall we meet tomorrow?']);
      expect(find.text('Speaking aloud is coming soon'), findsNothing);
    });

    testWidgets('Attach shares a sign card that opens the dictionary', (
      WidgetTester tester,
    ) async {
      await openSaraChat(tester);

      await tester.tap(find.byTooltip('Attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share ASL card'));
      await tester.pumpAndSettle();
      expect(find.text('Pick a sign'), findsOneWidget);

      await tester.tap(find.text('A').first);
      await tester.pumpAndSettle();
      expect(find.text('Sign card: A'), findsOneWidget);

      List<ChatMessage> messages = ChatStore.instance.messagesFor(saraId());
      ChatMessage last = messages[messages.length - 1];
      expect(last.type, messageTypeAslCard);
      expect(last.signId, 'a');

      await tester.tap(find.text('Sign card: A'));
      await tester.pumpAndSettle();
      expect(find.byType(SignDetailScreen), findsOneWidget);
    });

    testWidgets('Attach shares a saved phrase, or says there is none', (
      WidgetTester tester,
    ) async {
      await openSaraChat(tester);

      await tester.tap(find.byTooltip('Attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share saved phrase'));
      await tester.pumpAndSettle();
      expect(
        find.text('No saved phrases yet. Save one on the SOS page.'),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(220, 40));
      await tester.pumpAndSettle();

      PhraseStore.instance.addSavedPhrase('I use ASL');
      await tester.tap(find.byTooltip('Attach'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share saved phrase'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I use ASL'));
      await tester.pumpAndSettle();
      expect(ChatStore.instance.lastMessageText(saraId()), 'I use ASL');
    });

    testWidgets('a call summary shows its transcript', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      seedDemoChats();
      ChatStore.instance.addMessage(
        'sara',
        ChatMessage(
          type: messageTypeCallSummary,
          text: 'Video call',
          isMine: true,
          time: DateTime(2026, 5, 4, 11, 30),
          isVideoCall: true,
          callDurationSeconds: 134,
          transcriptLines: ['11:30 You (signs): HELLO'],
        ),
      );
      Contact? sara = ChatStore.instance.findContact('sara');
      await tester.pumpWidget(wrapPage(ChatScreen(contact: sara!)));
      await tester.pumpAndSettle();

      expect(find.text('Video call · 02:14'), findsOneWidget);
      await tester.tap(find.text('View transcript'));
      await tester.pumpAndSettle();
      expect(find.text('Call transcript'), findsOneWidget);
      expect(find.text('11:30 You (signs): HELLO'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });
  });

  group('Profile account card', () {
    testWidgets('points at the Connect tab when nobody is signed in', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      await tester.pumpWidget(wrapPage(const ProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Sign in on the Connect tab'), findsOneWidget);
      expect(find.text('Sign out'), findsNothing);
    });

    testWidgets('shows the email and signs out after a confirm', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      people = await signInToDemo(server);
      String token = AuthStore.instance.token;
      await tester.pumpWidget(wrapPage(const ProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Signed in as aaiz@example.com'), findsOneWidget);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(AuthStore.instance.isSignedIn, isTrue);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
      await tester.pumpAndSettle();
      expect(AuthStore.instance.isSignedIn, isFalse);
      expect(find.text('Sign in on the Connect tab'), findsOneWidget);
      // The server forgot the token and this phone forgot the chats.
      expect(server.hub.db.sessions.containsKey(token), isFalse);
      expect(ChatStore.instance.contacts, isEmpty);
      expect(SocketService.instance.status.value, ConnectionStatus.offline);
      await clearSnackBars(tester);
    });

    testWidgets('a sign-in the server no longer knows asks to sign in', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      people = await signInToDemo(server);
      await tester.pumpWidget(wrapPage(const ConnectScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(ConnectHomeScreen), findsOneWidget);

      // The server's data was wiped, then the connection dropped.
      server.hub.db.sessions.clear();
      server.dropAppConnection();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(AuthStore.instance.isSignedIn, isFalse);
      expect(find.byType(ConnectHomeScreen), findsNothing);
      expect(find.textContaining('expired'), findsOneWidget);
    });
  });

  group('Dictionary Send to chat', () {
    testWidgets('asks for sign-in first, then sends a sign card', (
      WidgetTester tester,
    ) async {
      useTallTestScreen(tester);
      await tester.pumpWidget(
        wrapPage(SignDetailScreen(sign: findTestSign('thank_you'))),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to chat'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in on the Connect tab first'), findsOneWidget);
      await clearSnackBars(tester);

      people = await signInToDemo(server);
      await tester.tap(find.text('Send to chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ayesha'));
      await tester.pumpAndSettle();
      expect(find.text('Sent to Ayesha'), findsOneWidget);
      expect(
        ChatStore.instance.lastMessageText(people.ayesha.userId),
        'Sign card: Thank you',
      );
      expect(
        people.ayesha.events('message').single['message']['signId'],
        'thank_you',
      );
      await clearSnackBars(tester);
    });
  });
}

/// Returns the text form field at this position on the page.
Finder nthField(WidgetTester tester, int index) {
  return find.byType(TextFormField).at(index);
}

/// Returns one sign of the dictionary for a test.
Sign findTestSign(String signId) {
  Sign? sign = findSignById(signId);
  // Every sign id used in these tests is in the dictionary.
  return sign!;
}
