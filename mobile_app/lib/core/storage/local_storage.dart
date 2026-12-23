import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists the session token, the cached user and the chosen language.
class LocalStorage {
  LocalStorage(this._prefs);

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';
  static const _localeKey = 'app_locale';

  final SharedPreferences _prefs;

  static Future<LocalStorage> create() async {
    return LocalStorage(await SharedPreferences.getInstance());
  }

  String? get token => _prefs.getString(_tokenKey);

  Future<void> saveToken(String? token) async {
    if (token == null) {
      await _prefs.remove(_tokenKey);
    } else {
      await _prefs.setString(_tokenKey, token);
    }
  }

  Map<String, dynamic>? get user {
    final raw = _prefs.getString(_userKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUser(Map<String, dynamic>? user) async {
    if (user == null) {
      await _prefs.remove(_userKey);
    } else {
      await _prefs.setString(_userKey, jsonEncode(user));
    }
  }

  String? get localeCode => _prefs.getString(_localeKey);

  Future<void> saveLocale(String code) => _prefs.setString(_localeKey, code);
}
