// The plain data class for the user's profile, plus the default values
// and the option lists used by the dropdowns on the Profile page.
// toJson and fromJson let ProfileStore keep the profile in
// shared_preferences, so the values survive a restart.

import 'package:final_project/data/json_read.dart';

/// The badge sentence shown to hearing people on the SOS page.
const String defaultBadgeText =
    'I AM DEAF — Please write or type to communicate with me';

/// The three answers of the hearing status dropdown.
const List<String> hearingStatusOptions = [
  'Deaf',
  'Hard of hearing',
  'Hearing',
];

/// The two languages of the speech dropdown.
const List<String> speechLanguageOptions = ['English (en-US)', 'Urdu (ur-PK)'];

/// The slowest and the fastest speech rate the slider allows.
const double minimumSpeechRate = 0.25;
const double maximumSpeechRate = 1.0;

/// Everything the user can set about themselves.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.hearingStatus,
    required this.badgeText,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    required this.speechLanguage,
    required this.speechRate,
    required this.developerMode,
  });

  /// The user's name, or '' before they fill the form.
  final String name;

  /// 'Deaf', 'Hard of hearing' or 'Hearing'.
  final String hearingStatus;

  /// The sentence shown on the I AM DEAF badge.
  final String badgeText;

  /// The name of the person to contact in an emergency.
  final String emergencyContactName;

  /// The phone number of that person.
  final String emergencyContactPhone;

  /// 'English (en-US)' or 'Urdu (ur-PK)'.
  final String speechLanguage;

  /// How fast the voice will read text out, from 0.25 to 1.0.
  final double speechRate;

  /// Shows the raw model numbers: confidence and latency on the camera
  /// screens, and the loudest sound YAMNet hears on the Alerts page.
  final bool developerMode;

  /// Turns the profile into the map that gets saved.
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'hearingStatus': hearingStatus,
      'badgeText': badgeText,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
      'speechLanguage': speechLanguage,
      'speechRate': speechRate,
      'developerMode': developerMode,
    };
  }

  /// Rebuilds a profile from a saved map. Anything missing falls back to the
  /// value a new user starts with, so an older save still opens.
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    UserProfile defaults = buildDefaultProfile();
    return UserProfile(
      name: jsonString(json, 'name', defaults.name),
      hearingStatus: jsonString(
        json,
        'hearingStatus',
        defaults.hearingStatus,
      ),
      badgeText: jsonString(json, 'badgeText', defaults.badgeText),
      emergencyContactName: jsonString(
        json,
        'emergencyContactName',
        defaults.emergencyContactName,
      ),
      emergencyContactPhone: jsonString(
        json,
        'emergencyContactPhone',
        defaults.emergencyContactPhone,
      ),
      speechLanguage: jsonString(
        json,
        'speechLanguage',
        defaults.speechLanguage,
      ),
      speechRate: jsonDouble(json, 'speechRate', defaults.speechRate),
      developerMode: jsonBool(json, 'developerMode', defaults.developerMode),
    );
  }
}

/// Returns a fresh profile with the values a new user starts with.
UserProfile buildDefaultProfile() {
  return const UserProfile(
    name: '',
    hearingStatus: 'Deaf',
    badgeText: defaultBadgeText,
    emergencyContactName: '',
    emergencyContactPhone: '',
    speechLanguage: 'English (en-US)',
    speechRate: 0.5,
    developerMode: false,
  );
}
