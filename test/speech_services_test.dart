// Unit tests for the small helpers of the speech services, and for the
// text to speech service against the faked plugin.

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/data/profile_store.dart';
import 'package:final_project/models/user_profile.dart';
import 'package:final_project/services/speech_to_text_service.dart';
import 'package:final_project/services/text_to_speech_service.dart';

import 'platform_fakes.dart';
import 'test_helpers.dart';

void main() {
  setUp(clearAllStores);

  test('the language code is read from the dropdown text', () {
    expect(languageCodeFromOption('English (en-US)'), 'en-US');
    expect(languageCodeFromOption('Urdu (ur-PK)'), 'ur-PK');
    expect(languageCodeFromOption(' en-GB '), 'en-GB');
  });

  test('speech_to_text locales use an underscore', () {
    expect(localeIdFromLanguageCode('en-US'), 'en_US');
  });

  test('speak uses the language and the speed of the profile', () async {
    UserProfile defaults = buildDefaultProfile();
    ProfileStore.instance.currentProfile = UserProfile(
      name: defaults.name,
      hearingStatus: defaults.hearingStatus,
      badgeText: defaults.badgeText,
      emergencyContactName: defaults.emergencyContactName,
      emergencyContactPhone: defaults.emergencyContactPhone,
      speechLanguage: 'Urdu (ur-PK)',
      speechRate: 0.75,
      developerMode: defaults.developerMode,
    );
    bool isSpeaking = await TextToSpeechService.instance.speak('Salaam');
    expect(isSpeaking, isTrue);
    expect(PlatformFakes.lastTtsLanguage, 'ur-PK');
    expect(PlatformFakes.spokenTexts, ['Salaam']);
    bool sawRate = PlatformFakes.ttsCalls.any(
      (call) => call.method == 'setSpeechRate' && call.arguments == 0.75,
    );
    expect(sawRate, isTrue);
  });

  test('an empty message is not spoken', () async {
    bool isSpeaking = await TextToSpeechService.instance.speak('   ');
    expect(isSpeaking, isFalse);
    expect(PlatformFakes.spokenTexts, isEmpty);
  });

  test('listening fails politely without a recogniser', () async {
    bool isListening = await SpeechToTextService.instance.start(
      onWords: (String words) {},
      onDone: () {},
    );
    expect(isListening, isFalse);
  });
}
