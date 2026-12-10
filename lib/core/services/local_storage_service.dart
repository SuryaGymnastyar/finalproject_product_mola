import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_mola/data/models/user_model.dart';
import 'package:uts_mola/data/models/user_role.dart';

class LocalStorageService {
  LocalStorageService(this._prefs);

  static const String _tokenKey = 'access_token';
  static const String _roleKey = 'user_role';
  static const String _userJsonKey = 'user_profile_json';

  final SharedPreferences _prefs;

  Future<void> saveToken(String token) async {
    await _prefs.setString(_tokenKey, token);
  }

  String? getToken() {
    return _prefs.getString(_tokenKey);
  }

  Future<void> saveRole(UserRole role) async {
    await _prefs.setString(_roleKey, role.apiValue);
  }

  UserRole? getRole() {
    final raw = _prefs.getString(_roleKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    
    return UserRole.fromString(raw);
  }

  Future<void> saveUser(UserModel user) async {
    await _prefs.setString(_userJsonKey, jsonEncode(user.toJson()));
  }

  UserModel? getUser() {
    final raw = _prefs.getString(_userJsonKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserModel.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearSession() async {
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_roleKey);
    await _prefs.remove(_userJsonKey);
  }
}
