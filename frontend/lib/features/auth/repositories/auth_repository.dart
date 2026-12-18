import '../models/auth_models.dart';
import '../services/auth_service.dart';

class AuthRepository {
  const AuthRepository(this._service);

  final AuthService _service;

  Future<AuthSession> login(LoginRequest request) async =>
      AuthSession.fromJson(await _service.login(request.toJson()));

  Future<AuthSession> register(RegisterRequest request) async =>
      AuthSession.fromJson(await _service.register(request.toJson()));

  Future<UserProfile> fetchProfile() async =>
      UserProfile.fromJson(await _service.fetchProfile());

  Future<UserProfile> updateProfile(String name) async => UserProfile.fromJson(
    await _service.updateProfile(UpdateProfileRequest(name: name).toJson()),
  );
}
