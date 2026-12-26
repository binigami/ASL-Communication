// The one shared list of favorite signs for the whole app.
// The detail page adds and removes ids here and the Dictionary page reads
// them for the Favorites chip. Only the ids are saved to the phone, because
// the signs themselves come from the built-in list in sign_data.dart.

import 'dart:async';

import 'package:final_project/data/storage_service.dart';

/// Keeps the ids of the signs the user marked as favorites.
class FavoritesStore {
  // The one shared copy of the favorites list for the whole app.
  static final FavoritesStore instance = FavoritesStore._internal();
  FavoritesStore._internal();

  /// The ids of the saved signs, for example 'a' or 'thank_you'.
  final List<String> favoriteSignIds = [];

  /// Reads the saved favorites back.
  Future<void> load() async {
    List<String> saved = StorageService.instance.readStringList(
      StorageKeys.favorites,
    );
    favoriteSignIds.clear();
    for (String signId in saved) {
      favoriteSignIds.add(signId);
    }
  }

  /// Writes the favorites to the phone.
  Future<void> save() async {
    await StorageService.instance.writeStringList(
      StorageKeys.favorites,
      favoriteSignIds,
    );
  }

  /// Tells whether this sign is already a favorite.
  bool isFavorite(String signId) {
    return favoriteSignIds.contains(signId);
  }

  /// Adds or removes a sign and returns true when it is now a favorite. The
  /// detail page needs that answer straight away for its message, so the
  /// write to the phone is started here and finishes on its own.
  bool toggleFavorite(String signId) {
    bool isNowFavorite = true;
    if (favoriteSignIds.contains(signId)) {
      favoriteSignIds.remove(signId);
      isNowFavorite = false;
    } else {
      favoriteSignIds.add(signId);
    }
    unawaited(save());
    return isNowFavorite;
  }

  /// Empties the list in memory only, without touching the phone. There is
  /// one shared copy of this store, so the tests call this in setUp to make
  /// sure one test cannot affect the next one.
  void clearAll() {
    favoriteSignIds.clear();
  }
}
