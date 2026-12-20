import '../../../core/network/api_client.dart';

class AttemptService {
  const AttemptService(this._api);

  final ApiClient _api;

  Future<List<JsonMap>> fetchAssignments() => _api.getList('/assignments');

  Future<List<JsonMap>> fetchAttempts() => _api.getList('/attempts');

  Future<JsonMap> startAttempt(String quizId, JsonMap body) =>
      _api.post('/quizzes/$quizId/attempts', body);

  Future<JsonMap> fetchAttempt(String attemptId) =>
      _api.get('/attempts/$attemptId');

  Future<JsonMap> saveAnswer(String attemptId, int index, JsonMap body) =>
      _api.put('/attempts/$attemptId/answers/$index', body);

  Future<JsonMap> submitAttempt(String attemptId) =>
      _api.post('/attempts/$attemptId/submit');

  Future<List<JsonMap>> fetchReviews() => _api.getList('/reviews');

  Future<JsonMap> fetchReview(String attemptId) =>
      _api.get('/reviews/$attemptId');

  Future<JsonMap> gradeAnswer(String attemptId, int index, JsonMap body) =>
      _api.put('/reviews/$attemptId/$index', body);
}
