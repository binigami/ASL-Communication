// Unit tests for the SOS links handed to the dialler and the SMS app.

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/services/phone_actions.dart';

void main() {
  test('a dial link keeps the digits and a leading plus', () {
    expect(dialUri('1122').toString(), 'tel:1122');
    expect(dialUri(' +92 300-123 4567 ').toString(), 'tel:+923001234567');
  });

  test('an SMS link carries the message, encoded for every SMS app', () {
    Uri sms = smsUri('+92 300 1234567', 'I am deaf & need help.');
    expect(sms.scheme, 'sms');
    expect(sms.path, '+923001234567');
    expect(
      sms.toString(),
      endsWith('?body=I%20am%20deaf%20%26%20need%20help.'),
    );
  });
}
