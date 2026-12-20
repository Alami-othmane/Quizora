import 'package:flutter/foundation.dart';

import '../../attempts/models/attempt_models.dart';
import '../../attempts/repositories/attempt_repository.dart';
import '../models/quiz_models.dart';
import '../repositories/quiz_repository.dart';

class StudioProvider extends ChangeNotifier {
  StudioProvider({
    required this._quizRepository,
    required this._attemptRepository,
  });

  final QuizRepository _quizRepository;
  final AttemptRepository _attemptRepository;

  List<QuizDraft> _drafts = const [];
  List<ReviewItem> _reviews = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _loaded = false;
  String? _error;

  List<QuizDraft> get drafts => _drafts;
  List<ReviewItem> get reviews => _reviews;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get error => _error;

  int get publishedCount => _drafts.where((draft) => draft.published).length;

  Future<void> load() async {
    if (!_loaded) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    } else {
      _isRefreshing = true;
      _error = null;
      notifyListeners();
    }
    try {
      final results = await Future.wait([
        _quizRepository.fetchDrafts(),
        _attemptRepository.fetchReviews(),
      ]);
      _drafts = results[0] as List<QuizDraft>;
      _reviews = results[1] as List<ReviewItem>;
      _loaded = true;
    } catch (failure) {
      _error = failure.toString();
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      notifyListeners();
    }
  }

  void invalidate() {
    _loaded = false;
  }

  void reset() {
    _drafts = const [];
    _reviews = const [];
    _isLoading = false;
    _isRefreshing = false;
    _loaded = false;
    _error = null;
    notifyListeners();
  }

  Future<void> togglePublication(QuizDraft draft) async {
    if (draft.published) {
      await _quizRepository.unpublishQuiz(draft.id);
    } else {
      await _quizRepository.publishQuiz(draft.id);
    }
    await load();
  }

  Future<void> deleteQuiz(String id) async {
    await _quizRepository.deleteQuiz(id);
    await load();
  }

  Future<QuizDraft> saveDraft({
    String? draftId,
    required QuizContent content,
    required bool publish,
  }) async {
    final saved = draftId == null
        ? await _quizRepository.createDraft(content)
        : await _quizRepository.updateDraft(draftId, content);
    if (publish) {
      await _quizRepository.publishQuiz(saved.id);
    }
    return saved;
  }

  Future<List<QuizDraft>> fetchPublishedDrafts() async {
    final all = await _quizRepository.fetchDrafts();
    return all.where((quiz) => quiz.published).toList();
  }
}
