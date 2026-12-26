// The one shared list of phrases the user saved themselves.
// The SOS page writes to it with Save phrase and reads it under the Saved
// chip, and the Translate page saves confirmed messages into the same list.
// The list is kept on the phone, so a phrase saved today is still there in
// tomorrow's emergency.

import 'dart:async';

import 'package:final_project/data/storage_service.dart';

/// Keeps the phrases the user saved for later.
class PhraseStore {
  // The one shared copy of the saved phrases for the whole app.
  static final PhraseStore instance = PhraseStore._internal();
  PhraseStore._internal();

  /// The saved phrases, newest last.
  final List<String> savedPhrases = [];

  /// Reads the saved phrases back.
  Future<void> load() async {
    List<String> saved = StorageService.instance.readStringList(
      StorageKeys.savedPhrases,
    );
    savedPhrases.clear();
    for (String phrase in saved) {
      savedPhrases.add(phrase);
    }
  }

  /// Writes the phrases to the phone.
  Future<void> save() async {
    await StorageService.instance.writeStringList(
      StorageKeys.savedPhrases,
      savedPhrases,
    );
  }

  /// Tells whether this exact phrase is already saved.
  bool isSaved(String text) {
    return savedPhrases.contains(text.trim());
  }

  /// Saves a phrase and returns true when it was added. Empty text and
  /// text that is already in the list are ignored. The caller needs the
  /// answer straight away for its message, so the write to the phone is
  /// started here and finishes on its own.
  bool addSavedPhrase(String text) {
    String cleanText = text.trim();
    if (cleanText.isEmpty) {
      return false;
    }
    if (savedPhrases.contains(cleanText)) {
      return false;
    }
    savedPhrases.add(cleanText);
    unawaited(save());
    return true;
  }

  /// Removes one saved phrase.
  void removeSavedPhrase(String text) {
    savedPhrases.remove(text);
    unawaited(save());
  }

  /// Empties the list in memory only, without touching the phone. There is
  /// one shared copy of this store, so the tests call this in setUp to make
  /// sure one test cannot affect the next one.
  void clearAll() {
    savedPhrases.clear();
  }
}
