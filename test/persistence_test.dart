// Checks that everything the user changes is still there after a restart.
// Each test saves something, pretends the app was closed and opened again
// with restartAppStores(), and then reads the value back out of the store.

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/app_storage.dart';
import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/favorites_store.dart';
import 'package:final_project/data/phrase_store.dart';
import 'package:final_project/data/profile_store.dart';
import 'package:final_project/data/progress_store.dart';
import 'package:final_project/data/storage_service.dart';
import 'package:final_project/models/call_record.dart';
import 'package:final_project/models/chat_message.dart';
import 'package:final_project/models/contact.dart';
import 'package:final_project/models/sound_event.dart';
import 'package:final_project/models/user_profile.dart';

import 'test_helpers.dart';

void main() {
  setUp(useMockStorage);
  tearDown(clearAllStores);

  group('ProfileStore', () {
    test('a saved profile comes back after a restart', () async {
      ProfileStore.instance.saveProfile(
        const UserProfile(
          name: 'Aaiz Ahmad',
          hearingStatus: 'Hard of hearing',
          badgeText: 'I AM DEAF — please write to me',
          emergencyContactName: 'Bilal',
          emergencyContactPhone: '+923001234567',
          speechLanguage: 'Urdu (ur-PK)',
          speechRate: 0.75,
          developerMode: true,
        ),
      );
      await ProfileStore.instance.save();

      await restartAppStores();

      UserProfile profile = ProfileStore.instance.currentProfile;
      expect(profile.name, 'Aaiz Ahmad');
      expect(profile.hearingStatus, 'Hard of hearing');
      expect(profile.badgeText, 'I AM DEAF — please write to me');
      expect(profile.emergencyContactName, 'Bilal');
      expect(profile.emergencyContactPhone, '+923001234567');
      expect(profile.speechLanguage, 'Urdu (ur-PK)');
      expect(profile.speechRate, 0.75);
      expect(profile.developerMode, isTrue);
    });

    test('a reset profile stays reset after a restart', () async {
      ProfileStore.instance.saveProfile(
        const UserProfile(
          name: 'Aaiz Ahmad',
          hearingStatus: 'Deaf',
          badgeText: defaultBadgeText,
          emergencyContactName: '',
          emergencyContactPhone: '',
          speechLanguage: 'English (en-US)',
          speechRate: 0.5,
          developerMode: false,
        ),
      );
      await ProfileStore.instance.save();

      ProfileStore.instance.resetToDefaults();
      await restartAppStores();

      expect(ProfileStore.instance.currentProfile.name, '');
    });

    test('a brand new install starts with the default profile', () async {
      await restartAppStores();

      UserProfile profile = ProfileStore.instance.currentProfile;
      expect(profile.name, '');
      expect(profile.hearingStatus, 'Deaf');
      expect(profile.badgeText, defaultBadgeText);
      expect(profile.speechRate, 0.5);
    });
  });

  group('AuthStore', () {
    test('the sign-in comes back after a restart', () async {
      seedDemoChats();
      await AuthStore.instance.save();

      await restartAppStores();

      expect(AuthStore.instance.isSignedIn, isTrue);
      expect(AuthStore.instance.email, 'aaiz@example.com');
      expect(AuthStore.instance.name, 'Aaiz');
      expect(AuthStore.instance.token, 'test-token');
    });

    test('the server address is kept, even after signing out', () async {
      AuthStore.instance.setServerUrl('ws://192.168.1.20:8080/ws');
      seedDemoChats();
      AuthStore.instance.signOut();
      await AuthStore.instance.save();

      await restartAppStores();

      expect(AuthStore.instance.serverUrl, 'ws://192.168.1.20:8080/ws');
      expect(AuthStore.instance.token, '');
    });

    test('a pre-server sign-in with no token does not count', () async {
      await StorageService.instance.writeJsonObject(StorageKeys.auth, {
        'isSignedIn': true,
        'email': 'old@example.com',
        'name': 'Old',
      });

      await restartAppStores();

      expect(AuthStore.instance.isSignedIn, isFalse);
    });

    test('signing out is remembered too', () async {
      seedDemoChats();
      await AuthStore.instance.save();
      AuthStore.instance.signOut();

      await restartAppStores();

      expect(AuthStore.instance.isSignedIn, isFalse);
      expect(AuthStore.instance.email, '');
    });
  });

  group('FavoritesStore', () {
    test('favorites come back after a restart', () async {
      FavoritesStore.instance.toggleFavorite('thank_you');
      FavoritesStore.instance.toggleFavorite('m');
      await FavoritesStore.instance.save();

      await restartAppStores();

      expect(FavoritesStore.instance.isFavorite('thank_you'), isTrue);
      expect(FavoritesStore.instance.isFavorite('m'), isTrue);
      expect(FavoritesStore.instance.favoriteSignIds.length, 2);
    });

    test('a removed favorite stays removed', () async {
      FavoritesStore.instance.toggleFavorite('water');
      await FavoritesStore.instance.save();
      FavoritesStore.instance.toggleFavorite('water');
      await FavoritesStore.instance.save();

      await restartAppStores();

      expect(FavoritesStore.instance.isFavorite('water'), isFalse);
    });
  });

  group('PhraseStore', () {
    test('saved phrases come back after a restart', () async {
      PhraseStore.instance.addSavedPhrase('Please write it down for me');
      PhraseStore.instance.addSavedPhrase('I need a doctor');
      await PhraseStore.instance.save();

      await restartAppStores();

      expect(PhraseStore.instance.savedPhrases, [
        'Please write it down for me',
        'I need a doctor',
      ]);
    });

    test('a removed phrase stays removed', () async {
      PhraseStore.instance.addSavedPhrase('I use ASL');
      await PhraseStore.instance.save();
      PhraseStore.instance.removeSavedPhrase('I use ASL');
      await PhraseStore.instance.save();

      await restartAppStores();

      expect(PhraseStore.instance.savedPhrases, isEmpty);
    });
  });

  group('ProgressStore', () {
    test('quiz attempts and mistakes come back after a restart', () async {
      ProgressStore.instance.addAttempt(
        const QuizAttempt(
          category: 'alphabet',
          difficulty: 'beginner',
          score: 4,
          total: 5,
        ),
      );
      ProgressStore.instance.addAttempt(
        const QuizAttempt(
          category: 'greetings',
          difficulty: 'intermediate',
          score: 3,
          total: 5,
        ),
      );
      ProgressStore.instance.addMistake('m');
      ProgressStore.instance.addMistake('m');
      ProgressStore.instance.addMistake('n');
      await ProgressStore.instance.save();

      await restartAppStores();

      ProgressStore store = ProgressStore.instance;
      expect(store.attempts.length, 2);
      expect(store.attempts[0].category, 'alphabet');
      expect(store.attempts[0].score, 4);
      expect(store.attempts[1].difficulty, 'intermediate');
      expect(store.bestScore(), 4);
      expect(store.averageAccuracyPercent(), 70);
      expect(store.mistakeCountFor('m'), 2);
      expect(store.mistakeCountFor('n'), 1);
      expect(store.weakestSignIds(1), ['m']);
    });

    test('Reset progress also clears the phone', () async {
      ProgressStore.instance.addAttempt(
        const QuizAttempt(
          category: 'alphabet',
          difficulty: 'beginner',
          score: 5,
          total: 5,
        ),
      );
      ProgressStore.instance.addMistake('q');
      await ProgressStore.instance.save();

      ProgressStore.instance.resetProgress();
      await restartAppStores();

      expect(ProgressStore.instance.attempts, isEmpty);
      expect(ProgressStore.instance.mistakesBySignId, isEmpty);
    });
  });

  group('AlertStore', () {
    test('the settings and the log come back after a restart', () async {
      AlertStore store = AlertStore.instance;
      store.setVibrationStrength(0.9);
      store.setFlashSpeed(0.2);
      store.setScreenFlashOn(false);
      store.setFlashlightOn(true);
      store.setCategoryEnabled('doorbell', false);
      store.addEvent(
        SoundEvent(
          categoryId: 'smoke',
          isTest: true,
          time: DateTime(2026, 5, 4, 10, 15),
        ),
      );
      await store.save();

      await restartAppStores();

      AlertStore loaded = AlertStore.instance;
      expect(loaded.vibrationStrength, 0.9);
      expect(loaded.flashSpeed, 0.2);
      expect(loaded.screenFlashOn, isFalse);
      expect(loaded.flashlightOn, isTrue);
      expect(loaded.isCategoryEnabled('doorbell'), isFalse);
      expect(loaded.isCategoryEnabled('siren'), isTrue);
      expect(loaded.recentEvents.length, 1);
      expect(loaded.recentEvents[0].categoryId, 'smoke');
      expect(loaded.recentEvents[0].isTest, isTrue);
      expect(loaded.recentEvents[0].time, DateTime(2026, 5, 4, 10, 15));
    });

    test('listening is never remembered as on', () async {
      AlertStore.instance.isListening = true;
      await AlertStore.instance.save();

      await restartAppStores();

      expect(AlertStore.instance.isListening, isFalse);
    });

    test('the log never grows past fifty entries', () async {
      for (int index = 0; index < 60; index++) {
        AlertStore.instance.addEvent(
          SoundEvent(
            categoryId: 'siren',
            isTest: false,
            time: DateTime(2026, 5, 4, 10, 15),
          ),
        );
      }
      await AlertStore.instance.save();

      await restartAppStores();

      expect(AlertStore.instance.recentEvents.length, maximumLoggedEvents);
    });

    test('Clear log also clears the phone', () async {
      AlertStore.instance.addEvent(
        SoundEvent(
          categoryId: 'baby',
          isTest: false,
          time: DateTime(2026, 5, 4, 10, 15),
        ),
      );
      await AlertStore.instance.save();

      AlertStore.instance.clearLog();
      await restartAppStores();

      expect(AlertStore.instance.recentEvents, isEmpty);
    });
  });

  group('ChatStore', () {
    setUp(seedDemoChats);

    test('a new contact comes back after a restart', () async {
      ChatStore.instance.addContact(
        const Contact(
          id: 'ali',
          name: 'Ali',
          email: 'ali@example.com',
          hearingStatus: 'Deaf',
          statusLine: 'Online',
        ),
      );
      await ChatStore.instance.save();

      await restartAppStores();

      Contact? contact = ChatStore.instance.findContact('ali');
      expect(contact, isNotNull);
      expect(contact!.name, 'Ali');
      expect(contact.email, 'ali@example.com');
      // The four storyboard contacts are still there as well.
      expect(ChatStore.instance.contacts.length, 5);
    });

    test('a sent message comes back after a restart', () async {
      ChatStore.instance.addMessage(
        'sara',
        ChatMessage(
          type: messageTypeText,
          text: 'See you at the library',
          isMine: true,
          time: DateTime(2026, 5, 4, 11, 30),
        ),
      );
      await ChatStore.instance.save();

      await restartAppStores();

      List<ChatMessage> thread = ChatStore.instance.messagesFor('sara');
      // The two sample messages plus the one that was just sent.
      expect(thread.length, 3);
      expect(thread[2].text, 'See you at the library');
      expect(thread[2].isMine, isTrue);
      expect(thread[2].time, DateTime(2026, 5, 4, 11, 30));
      expect(
        ChatStore.instance.lastMessageText('sara'),
        'See you at the library',
      );
    });

    test('a shared sign card keeps its sign id', () async {
      ChatStore.instance.addMessage(
        'hamza',
        ChatMessage(
          type: messageTypeAslCard,
          text: 'Thank you',
          isMine: true,
          time: DateTime(2026, 5, 4, 12, 0),
          signId: 'thank_you',
        ),
      );
      await ChatStore.instance.save();

      await restartAppStores();

      List<ChatMessage> thread = ChatStore.instance.messagesFor('hamza');
      expect(thread.length, 1);
      expect(thread[0].type, messageTypeAslCard);
      expect(thread[0].signId, 'thank_you');
      expect(
        ChatStore.instance.lastMessageText('hamza'),
        'Sign card: Thank you',
      );
    });

    test('a call summary keeps its transcript', () async {
      ChatStore.instance.addMessage(
        'sara',
        ChatMessage(
          type: messageTypeCallSummary,
          text: 'Video call',
          isMine: true,
          time: DateTime(2026, 5, 4, 13, 0),
          callDurationSeconds: 134,
          isVideoCall: true,
          transcriptLines: const [
            '00:00 Sara (speech): Hi Alex, how are you?',
            '00:12 You (signs): I AM GOOD',
          ],
        ),
      );
      await ChatStore.instance.save();

      await restartAppStores();

      List<ChatMessage> thread = ChatStore.instance.messagesFor('sara');
      ChatMessage summary = thread[thread.length - 1];
      expect(summary.isVideoCall, isTrue);
      expect(summary.callDurationSeconds, 134);
      expect(summary.transcriptLines.length, 2);
      expect(summary.callSummaryTitle(), 'Video call · 02:14');
    });

    test('a finished call comes back in the history', () async {
      ChatStore.instance.addCallRecord(
        CallRecord(
          contactId: 'sara',
          isVideo: true,
          isOutgoing: false,
          durationSeconds: 95,
          time: DateTime(2026, 5, 4, 14, 0),
        ),
      );
      await ChatStore.instance.save();

      await restartAppStores();

      List<CallRecord> records = ChatStore.instance.callRecords;
      expect(records.length, 1);
      expect(records[0].contactId, 'sara');
      expect(records[0].kindText(), 'Video call');
      expect(records[0].directionText(), 'Incoming');
      expect(records[0].lengthText(), '01:35');
    });

    test('a brand new install starts with no contacts', () async {
      // Nothing was saved, so the restart finds an empty phone.
      await restartAppStores();

      expect(ChatStore.instance.contacts, isEmpty);
      expect(ChatStore.instance.messagesFor('sara'), isEmpty);
      expect(ChatStore.instance.callRecords, isEmpty);
    });

    test('the delivery status of a message survives a restart', () async {
      await ChatStore.instance.save();
      await restartAppStores();

      List<ChatMessage> thread = ChatStore.instance.messagesFor('sara');
      expect(thread[1].status, messageStatusDelivered);
      expect(thread[1].id, 'm2');
    });

    test('pre-server sample chats without an owner are dropped', () async {
      await ChatStore.instance.save();
      await StorageService.instance.remove(StorageKeys.chatOwner);

      await restartAppStores();

      expect(ChatStore.instance.contacts, isEmpty);
    });

    test('another account signing in starts with empty chats', () async {
      ChatStore.instance.useAccount('somebody-else');

      expect(ChatStore.instance.contacts, isEmpty);
      expect(ChatStore.instance.messagesFor('sara'), isEmpty);
    });
  });

  group('StorageService', () {
    test('damaged saved text falls back to the defaults', () async {
      // A value from an older version of the app, or a half written file,
      // must not stop the app from opening.
      await StorageService.instance.writeString(
        StorageKeys.profile,
        'this is not json',
      );
      await StorageService.instance.writeString(
        StorageKeys.soundLog,
        '{"not":"an array"}',
      );

      await restartAppStores();

      expect(ProfileStore.instance.currentProfile.name, '');
      expect(AlertStore.instance.recentEvents, isEmpty);
    });

    test('a store written before init does not throw', () async {
      StorageService.instance.reset();

      // Nothing is open, so this writes nowhere instead of crashing. The
      // layout tests depend on exactly this behaviour.
      PhraseStore.instance.addSavedPhrase('No storage open');
      await PhraseStore.instance.save();

      expect(StorageService.instance.isReady, isFalse);
      expect(PhraseStore.instance.savedPhrases, ['No storage open']);
    });

    test('everything saves and loads together', () async {
      ProfileStore.instance.saveProfile(
        const UserProfile(
          name: 'Ahmar Hammad',
          hearingStatus: 'Deaf',
          badgeText: defaultBadgeText,
          emergencyContactName: 'Aaiz',
          emergencyContactPhone: '+923009876543',
          speechLanguage: 'English (en-US)',
          speechRate: 0.4,
          developerMode: false,
        ),
      );
      AuthStore.instance.signIn(
        userId: 'u9',
        email: 'ahmar@example.com',
        name: 'Ahmar',
        token: 'token-9',
      );
      FavoritesStore.instance.toggleFavorite('help');
      PhraseStore.instance.addSavedPhrase('I need help');
      ProgressStore.instance.addMistake('k');

      await saveAllStores();
      await restartAppStores();

      expect(ProfileStore.instance.currentProfile.name, 'Ahmar Hammad');
      expect(AuthStore.instance.email, 'ahmar@example.com');
      expect(FavoritesStore.instance.isFavorite('help'), isTrue);
      expect(PhraseStore.instance.savedPhrases, ['I need help']);
      expect(ProgressStore.instance.mistakeCountFor('k'), 1);
    });
  });
}
