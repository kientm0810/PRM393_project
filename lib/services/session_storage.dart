import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_session.dart';

class SessionStorage {
  static const _sessionKey = 'auth_session';

  Future<AuthSession?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final text = preferences.getString(_sessionKey);

    if (text == null) {
      return null;
    }

    return AuthSession.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  Future<void> save(AuthSession session) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_sessionKey);
  }
}
