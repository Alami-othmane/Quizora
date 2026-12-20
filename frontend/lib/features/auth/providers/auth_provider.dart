import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/constants/enums.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../models/auth_models.dart';
import '../repositories/auth_repository.dart';
import '../services/auth_storage.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this._apiClient,
    required this._repository,
    AuthStorage? storage,
  }) : _storage = storage ?? AuthStorage();

  final ApiClient _apiClient;
  final AuthRepository _repository;
  final AuthStorage _storage;

  UserProfile? _profile;
  bool _isLoading = false;
  bool _isRestoring = false;
  bool _hasRestored = false;
  bool _disposed = false;
  String? _error;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;
  String? get error => _error;
  bool get isAuthenticated => _profile != null;
  bool get canAuthor => _profile?.role.canAuthor ?? false;
  bool get isTeacher => _profile?.role.isTeacher ?? false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    _safeNotify();
  }

  Future<void> restoreSession() async {
    if (_hasRestored || _isRestoring) return;
    _isRestoring = true;
    _safeNotify();
    try {
      final stored = await _storage.read();
      if (stored == null) return;
      _apiClient.token = stored.token;
      try {
        final fresh = await _repository.fetchProfile();
        if (_disposed) return;
        _profile = fresh;
        await _storage.writeProfile(fresh);
      } on ApiError catch (failure) {
        if (failure.statusCode == 401 || failure.statusCode == 403) {
          _apiClient.token = null;
          _profile = null;
          await _storage.clear();
        } else if (stored.profile != null) {
          _profile = stored.profile;
        } else {
          _apiClient.token = null;
          _profile = null;
        }
      } catch (_) {
        if (stored.profile != null) {
          _profile = stored.profile;
        } else {
          _apiClient.token = null;
          _profile = null;
        }
      }
    } finally {
      _hasRestored = true;
      _isRestoring = false;
      _safeNotify();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    if (_isLoading) return false;
    _isLoading = true;
    _error = null;
    _safeNotify();
    try {
      final session = await _repository.login(
        LoginRequest(email: email.trim(), password: password),
      );
      _apiClient.token = session.token;
      _profile = session.profile;
      await _storage.write(session);
      return true;
    } catch (failure) {
      _error = failure.toString();
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _error = null;
    _safeNotify();
    try {
      final session = await _repository.register(
        RegisterRequest(
          email: email.trim(),
          password: password,
          name: name.trim(),
          role: role,
        ),
      );
      _apiClient.token = session.token;
      _profile = session.profile;
      await _storage.write(session);
      return true;
    } catch (failure) {
      _error = failure.toString();
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> updateProfileName(String name) async {
    final updated = await _repository.updateProfile(name);
    _profile = updated;
    await _storage.writeProfile(updated);
    _safeNotify();
  }

  Future<UserProfile> refreshProfile() async {
    final updated = await _repository.fetchProfile();
    _profile = updated;
    await _storage.writeProfile(updated);
    _safeNotify();
    return updated;
  }

  void handleUnauthorized() {
    if (_isRestoring || _profile == null) return;
    _apiClient.token = null;
    _profile = null;
    _error = 'Votre session a expiré. Veuillez vous reconnecter.';
    unawaited(_storage.clear());
    _safeNotify();
  }

  void logout() {
    _apiClient.token = null;
    _profile = null;
    _error = null;
    unawaited(_storage.clear());
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
