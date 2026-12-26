// Password hashing for the server. Passwords are never stored: only a
// random salt and the PBKDF2-HMAC-SHA256 hash of the password with that
// salt. Checking a password hashes it again and compares the two hashes in
// constant time, so the time taken does not leak how many bytes matched.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// How many rounds of HMAC each hash takes. High enough to slow down a
/// guessing attack, low enough that signing in still feels instant.
const int passwordHashRounds = 20000;

final Random _secureRandom = Random.secure();

/// Returns [length] random bytes, base64url encoded without padding.
String randomToken([int length = 32]) {
  Uint8List bytes = Uint8List(length);
  for (int index = 0; index < length; index++) {
    bytes[index] = _secureRandom.nextInt(256);
  }
  return base64Url.encode(bytes).replaceAll('=', '');
}

/// Returns PBKDF2-HMAC-SHA256 of [password] with [salt], base64 encoded.
/// One 32-byte block is all we need, which keeps the algorithm short:
/// U1 = HMAC(password, salt || 1), Ui = HMAC(password, Ui-1), result = U1
/// xor U2 xor ... xor Un.
String hashPassword(
  String password,
  String salt, {
  int rounds = passwordHashRounds,
}) {
  Hmac hmac = Hmac(sha256, utf8.encode(password));
  List<int> block = [...utf8.encode(salt), 0, 0, 0, 1];
  List<int> previous = hmac.convert(block).bytes;
  List<int> result = List<int>.of(previous);
  for (int round = 1; round < rounds; round++) {
    previous = hmac.convert(previous).bytes;
    for (int index = 0; index < result.length; index++) {
      result[index] ^= previous[index];
    }
  }
  return base64.encode(result);
}

/// Compares two strings in constant time.
bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) {
    return false;
  }
  int difference = 0;
  for (int index = 0; index < a.length; index++) {
    difference |= a.codeUnitAt(index) ^ b.codeUnitAt(index);
  }
  return difference == 0;
}
