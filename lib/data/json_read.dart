// Small readers that pull one value out of a decoded JSON map.
// Saved data can be missing a key, or hold the wrong type after we change a
// model, so every reader checks the type and falls back instead of throwing.
// Without these the six fromJson factories would repeat the same null and
// type checks over and over.

/// Reads a text value, or returns the fallback when the key is missing or
/// does not hold text.
String jsonString(Map<String, dynamic> json, String key, String fallback) {
  Object? value = json[key];
  if (value is String) {
    return value;
  }
  return fallback;
}

/// Reads a true or false value, or returns the fallback.
bool jsonBool(Map<String, dynamic> json, String key, bool fallback) {
  Object? value = json[key];
  if (value is bool) {
    return value;
  }
  return fallback;
}

/// Reads a whole number, or returns the fallback.
int jsonInt(Map<String, dynamic> json, String key, int fallback) {
  Object? value = json[key];
  if (value is int) {
    return value;
  }
  return fallback;
}

/// Reads a decimal number, or returns the fallback. A value that was saved
/// as a whole number, such as 1 instead of 1.0, is accepted too.
double jsonDouble(Map<String, dynamic> json, String key, double fallback) {
  Object? value = json[key];
  if (value is double) {
    return value;
  }
  if (value is int) {
    return value.toDouble();
  }
  return fallback;
}

/// Reads a time that was saved as milliseconds since the epoch. A missing or
/// broken value gives back the fallback time.
DateTime jsonTime(Map<String, dynamic> json, String key, DateTime fallback) {
  Object? value = json[key];
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  return fallback;
}

/// Reads a list of text values. Anything in the list that is not text is
/// skipped, so one bad entry cannot break the whole list.
List<String> jsonStringList(Map<String, dynamic> json, String key) {
  List<String> values = [];
  Object? value = json[key];
  if (value is List) {
    for (Object? entry in value) {
      if (entry is String) {
        values.add(entry);
      }
    }
  }
  return values;
}

/// Turns a decoded JSON list into a list of maps, skipping any entry that is
/// not a map. The stores use it to walk a saved array of models.
List<Map<String, dynamic>> jsonObjectList(List<dynamic> entries) {
  List<Map<String, dynamic>> maps = [];
  for (Object? entry in entries) {
    if (entry is Map<String, dynamic>) {
      maps.add(entry);
    }
  }
  return maps;
}

/// Reads a nested JSON object, or an empty map when the field is missing
/// or is not an object.
Map<String, dynamic> jsonObject(Map<String, dynamic> json, String key) {
  Object? value = json[key];
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return {};
}
