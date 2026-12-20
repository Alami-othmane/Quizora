import '../../../core/network/api_client.dart';

class QuizService {
  const QuizService(this._api);

  final ApiClient _api;

  Future<List<JsonMap>> fetchLibrary({
    String query = '',
    String subject = '',
    String? difficulty,
    bool popular = false,
    int page = 0,
  }) {
    final params = Uri(
      queryParameters: {
        'q': query,
        'subject': subject,
        'difficulty': ?difficulty,
        'popular': popular.toString(),
        'page': page.toString(),
      },
    ).query;
    return _api.getList('/library?$params');
  }

  Future<List<JsonMap>> fetchPopularQuizzes() =>
      _api.getList('/library?popular=true');

  Future<JsonMap> fetchSharedQuiz(String code) =>
      _api.get('/library/share/${Uri.encodeComponent(code)}');

  Future<List<JsonMap>> fetchDrafts() => _api.getList('/quizzes');

  Future<JsonMap> createDraft(JsonMap body) => _api.post('/quizzes', body);

  Future<JsonMap> updateDraft(String id, JsonMap body) =>
      _api.put('/quizzes/$id', body);

  Future<void> publishQuiz(String id) =>
      _api.postVoid('/quizzes/$id/publication');

  Future<void> unpublishQuiz(String id) =>
      _api.delete('/quizzes/$id/publication');

  Future<void> deleteQuiz(String id) => _api.delete('/quizzes/$id');
}
