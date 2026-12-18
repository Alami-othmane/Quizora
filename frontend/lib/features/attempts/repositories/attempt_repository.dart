import '../models/attempt_models.dart';
import '../services/attempt_service.dart';

class AttemptRepository {
  const AttemptRepository(this._service);

  final AttemptService _service;

  Future<List<AssignmentItem>> fetchAssignments() async {
    final rows = await _service.fetchAssignments();
    return rows.map(AssignmentItem.fromJson).toList();
  }

  Future<List<AttemptResult>> fetchAttempts() async {
    final rows = await _service.fetchAttempts();
    return rows.map(AttemptResult.fromJson).toList();
  }

  Future<AttemptView> startAttempt(
    String quizId, {
    String? shareCode,
    String? assignmentId,
  }) async {
    final request = StartAttemptRequest(
      code: shareCode,
      assignmentId: assignmentId,
    );
    return AttemptView.fromJson(
      await _service.startAttempt(quizId, request.toJson()),
    );
  }

  Future<AttemptView> fetchAttempt(String attemptId) async =>
      AttemptView.fromJson(await _service.fetchAttempt(attemptId));

  Future<AttemptView> saveAnswer(
    String attemptId,
    int index,
    AttemptResponse response,
  ) async => AttemptView.fromJson(
    await _service.saveAnswer(attemptId, index, response.toJson()),
  );

  Future<AttemptView> submitAttempt(String attemptId) async =>
      AttemptView.fromJson(await _service.submitAttempt(attemptId));

  Future<List<ReviewItem>> fetchReviews() async {
    final rows = await _service.fetchReviews();
    return rows.map(ReviewItem.fromJson).toList();
  }

  Future<AttemptView> fetchReview(String attemptId) async =>
      AttemptView.fromJson(await _service.fetchReview(attemptId));

  Future<AttemptView> gradeAnswer(
    String attemptId,
    int index, {
    required int points,
    required String feedback,
  }) async {
    final request = GradeAnswerRequest(points: points, feedback: feedback);
    return AttemptView.fromJson(
      await _service.gradeAnswer(attemptId, index, request.toJson()),
    );
  }
}
