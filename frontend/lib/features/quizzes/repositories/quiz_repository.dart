import '../../../core/constants/enums.dart';
import '../models/quiz_models.dart';
import '../services/quiz_service.dart';

class QuizRepository {
  const QuizRepository(this._service);

  final QuizService _service;

  Future<List<QuizSummary>> fetchLibrary({
    String query = '',
    String subject = '',
    QuizDifficulty? difficulty,
    bool popular = false,
    int page = 0,
  }) async {
    final rows = await _service.fetchLibrary(
      query: query,
      subject: subject,
      difficulty: difficulty?.apiValue,
      popular: popular,
      page: page,
    );
    return rows.map(QuizSummary.fromJson).toList();
  }

  Future<List<QuizSummary>> fetchPopularQuizzes() async {
    final rows = await _service.fetchPopularQuizzes();
    return rows.map(QuizSummary.fromJson).toList();
  }

  Future<QuizSummary> fetchSharedQuiz(String code) async =>
      QuizSummary.fromJson(await _service.fetchSharedQuiz(code));

  Future<List<QuizDraft>> fetchDrafts() async {
    final rows = await _service.fetchDrafts();
    return rows.map(QuizDraft.fromJson).toList();
  }

  Future<QuizDraft> createDraft(QuizContent content) async =>
      QuizDraft.fromJson(await _service.createDraft(content.toJson()));

  Future<QuizDraft> updateDraft(String id, QuizContent content) async =>
      QuizDraft.fromJson(await _service.updateDraft(id, content.toJson()));

  Future<void> publishQuiz(String id) => _service.publishQuiz(id);

  Future<void> unpublishQuiz(String id) => _service.unpublishQuiz(id);

  Future<void> deleteQuiz(String id) => _service.deleteQuiz(id);
}
