// Checks the dictionary content: every sign has real notes and steps (no
// "coming soon" left), every letter has its photo, the words have one
// frame per step, and the look-alike pairs have a note saying how to tell
// them apart.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/data/sign_content.dart';
import 'package:final_project/data/sign_data.dart';
import 'package:final_project/models/sign.dart';
import 'package:final_project/widgets/sign_image.dart';

void main() {
  test('all 46 signs have real notes and steps', () {
    expect(allSigns, hasLength(46));
    for (Sign sign in allSigns) {
      expect(sign.notes, isNot(contains('coming soon')), reason: sign.id);
      expect(sign.notes.length, greaterThan(30), reason: sign.id);
      expect(sign.steps, isNotEmpty, reason: sign.id);
      for (String step in sign.steps) {
        expect(step, isNot(contains('coming soon')), reason: sign.id);
      }
    }
  });

  test('each word plays one frame per step', () {
    for (Sign sign in allSigns.where((Sign s) => s.category != 'alphabet')) {
      expect(sign.frameCount, sign.steps.length, reason: sign.id);
      expect(sign.frameCount, 3, reason: sign.id);
    }
  });

  test('every letter has a photo in the app bundle', () {
    for (Sign sign in alphabetSigns()) {
      String? asset = letterPhotoAsset(sign.label);
      expect(asset, 'assets/signs/${sign.id}.jpg');
      expect(File(asset!).existsSync(), isTrue, reason: asset);
    }
    expect(letterPhotoAsset('Hello'), isNull);
    expect(letterPhotoAsset('?'), isNull);
  });

  test('every compare preset has a note, in either order', () {
    for (ComparePreset preset in comparePresets) {
      String note = compareNoteFor(preset.leftId, preset.rightId);
      expect(note, isNot(startsWith('Compare the two handshapes')));
      expect(compareNoteFor(preset.rightId, preset.leftId), note);
    }
    expect(compareNoteFor('a', 'hello'), startsWith('Compare the two'));
  });
}
