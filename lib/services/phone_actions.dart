// Hands a phone number to the phone's own dialler or SMS app (url_launcher
// with tel: and sms: links). ASL Coms never places the call or sends the
// text by itself: the dialler opens with the number filled in and the user
// presses call, so no CALL_PHONE or SEND_SMS permission is needed, and an
// accidental tap cannot ring the police.

import 'package:url_launcher/url_launcher.dart';

/// Builds the tel: link for [number].
Uri dialUri(String number) {
  return Uri(scheme: 'tel', path: _digitsOnly(number));
}

/// Builds the sms: link for [number] with [body] filled in. The body is
/// encoded by hand, because Android's SMS apps do not read "+" as a space.
Uri smsUri(String number, String body) {
  return Uri.parse(
    'sms:${_digitsOnly(number)}?body=${Uri.encodeComponent(body)}',
  );
}

/// Keeps the digits and a leading +, dropping spaces and dashes.
String _digitsOnly(String number) {
  String trimmed = number.trim();
  String digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  return trimmed.startsWith('+') ? '+$digits' : digits;
}

/// The one shared way of opening the dialler and the SMS app.
class PhoneActions {
  // The one shared copy for the whole app.
  static final PhoneActions instance = PhoneActions._internal();
  PhoneActions._internal();

  /// Opens a link in another app. The tests swap in a recorder.
  Future<bool> Function(Uri uri) opener = _openExternally;

  static Future<bool> _openExternally(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      return false;
    }
  }

  /// Opens the dialler with [number]. Returns false when the phone has no
  /// dialler (a tablet, for example).
  Future<bool> dial(String number) => opener(dialUri(number));

  /// Opens the SMS app with [number] and [body]. Returns false when the
  /// phone cannot send texts.
  Future<bool> text(String number, String body) => opener(smsUri(number, body));
}
