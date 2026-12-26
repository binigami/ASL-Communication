// Opens shared_preferences and fills every store from it.
// main() awaits loadAllStores() once, before runApp. Keeping the list in one
// place means a new store only has to be added here to be loaded at start,
// and the round-trip tests can call the same function the app calls.

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/chat_store.dart';
import 'package:final_project/data/favorites_store.dart';
import 'package:final_project/data/phrase_store.dart';
import 'package:final_project/data/profile_store.dart';
import 'package:final_project/data/progress_store.dart';
import 'package:final_project/data/storage_service.dart';

/// Opens the storage and reads every store back from it.
Future<void> loadAllStores() async {
  await StorageService.instance.init();

  // The stores do not depend on each other, so they are read together
  // instead of one after the other.
  await Future.wait([
    ProfileStore.instance.load(),
    AuthStore.instance.load(),
    FavoritesStore.instance.load(),
    PhraseStore.instance.load(),
    ProgressStore.instance.load(),
    AlertStore.instance.load(),
    ChatStore.instance.load(),
  ]);
}

/// Writes every store to the phone. Nothing in the app needs this, because
/// each store saves itself as soon as something changes, but the round-trip
/// tests use it to save and read back in one step.
Future<void> saveAllStores() async {
  await Future.wait([
    ProfileStore.instance.save(),
    AuthStore.instance.save(),
    FavoritesStore.instance.save(),
    PhraseStore.instance.save(),
    ProgressStore.instance.save(),
    AlertStore.instance.save(),
    ChatStore.instance.save(),
  ]);
}
