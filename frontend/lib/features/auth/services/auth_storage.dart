import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../models/auth_models.dart';

class StoredSession {
  const StoredSession({required this.token, this.profile});

  final String token;
  final UserProfile? profile;
}

class AuthStorage {
  AuthStorage() : _memoryOnly = false;

  AuthStorage.inMemory({StoredSession? initial})
    : _memoryOnly = true,
      _memoryToken = initial?.token,
      _memoryProfile = initial?.profile;

  static const _tokenKey = 'quizora_auth_token';
  static const _profileKey = 'quizora_auth_profile';

  final bool _memoryOnly;
  String? _memoryToken;
  UserProfile? _memoryProfile;

  Future<SharedPreferences?> _prefs() async {
    if (_memoryOnly) return null;
    try {
      return await SharedPreferences.getInstance();
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<StoredSession?> read() async {
    if (_memoryOnly) {
      final token = _memoryToken;
      if (token == null || token.isEmpty) return null;
      return StoredSession(token: token, profile: _memoryProfile);
    }

    final prefs = await _prefs();
    if (prefs == null) return null;
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;

    UserProfile? profile;
    final rawProfile = prefs.getString(_profileKey);
    if (rawProfile != null && rawProfile.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProfile);
        if (decoded is JsonMap) {
          profile = UserProfile.fromJson(decoded);
        }
      } on FormatException {
        // Ignore corrupt cached profile and refresh from backend.
      }
    }
    return StoredSession(token: token, profile: profile);
  }

  Future<void> write(AuthSession session) async {
    if (_memoryOnly) {
      _memoryToken = session.token;
      _memoryProfile = session.profile;
      return;
    }
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setString(_tokenKey, session.token);
    await prefs.setString(_profileKey, jsonEncode(session.profile.toJson()));
  }

  Future<void> writeProfile(UserProfile profile) async {
    if (_memoryOnly) {
      _memoryProfile = profile;
      return;
    }
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> clear() async {
    if (_memoryOnly) {
      _memoryToken = null;
      _memoryProfile = null;
      return;
    }
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.remove(_tokenKey);
    await prefs.remove(_profileKey);
  }
}
