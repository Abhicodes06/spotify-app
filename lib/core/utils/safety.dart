bool parseBool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  return fallback;
}

int parseInt(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

/// Parses int-like values from Firestore (int, double, string).
int parseIntFlexible(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String parseString(dynamic v, [String fallback = '']) {
  if (v is String) return v;
  if (v != null) return v.toString();
  return fallback;
}

DateTime? parseDateTime(dynamic v) {
  if (v == null) return null;
  // Firestore Timestamp handled in models via converters.
  return null;
}
