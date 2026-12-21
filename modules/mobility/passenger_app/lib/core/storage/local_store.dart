import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small JSON persistence boundary for Passenger preferences.
class LocalStore {
  const LocalStore._();

  static Future<Map<String, dynamic>?> getJson(String key) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(key);
    if (encoded == null || encoded.isEmpty) return null;

    final decoded = jsonDecode(encoded);
    if (decoded is! Map) {
      throw FormatException('Stored value for "$key" must be a JSON object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Future<void> setJson(String key, Map<String, dynamic> value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, jsonEncode(value));
  }
}
