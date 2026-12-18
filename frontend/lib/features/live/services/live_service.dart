import '../../../core/network/api_client.dart';

class LiveService {
  const LiveService(this._api);

  final ApiClient _api;

  Future<List<JsonMap>> fetchRooms() => _api.getList('/live');

  Future<JsonMap> fetchRoom(String roomId) => _api.get('/live/$roomId');

  Future<JsonMap> createRoom(JsonMap body) => _api.post('/live', body);

  Future<JsonMap> joinRoom(String code) =>
      _api.post('/live/join', {'code': code});

  Future<JsonMap> advanceRoom(String roomId) => _api.post('/live/$roomId/next');

  Future<JsonMap> cancelRoom(String roomId) =>
      _api.post('/live/$roomId/cancel');

  Future<void> submitAnswer(String roomId, JsonMap body) =>
      _api.postVoid('/live/$roomId/answers', body);
}
