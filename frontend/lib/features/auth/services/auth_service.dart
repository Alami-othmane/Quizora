import '../../../core/network/api_client.dart';

class AuthService {
  const AuthService(this._api);

  final ApiClient _api;

  Future<JsonMap> login(JsonMap body) => _api.post('/auth/login', body);

  Future<JsonMap> register(JsonMap body) => _api.post('/auth/register', body);

  Future<JsonMap> fetchProfile() => _api.get('/profile');

  Future<JsonMap> updateProfile(JsonMap body) => _api.put('/profile', body);
}
