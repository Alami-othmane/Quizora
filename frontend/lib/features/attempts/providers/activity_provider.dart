import 'package:flutter/foundation.dart';

import '../models/attempt_models.dart';
import '../repositories/attempt_repository.dart';

class ActivityProvider extends ChangeNotifier {
  ActivityProvider(this._repository);

  final AttemptRepository _repository;

  List<AssignmentItem> _assignments = const [];
  List<AttemptResult> _attempts = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _loaded = false;
  String? _error;

  List<AssignmentItem> get assignments => _assignments;
  List<AttemptResult> get attempts => _attempts;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get error => _error;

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
        _repository.fetchAssignments(),
        _repository.fetchAttempts(),
      ]);
      _assignments = results[0] as List<AssignmentItem>;
      _attempts = results[1] as List<AttemptResult>;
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
    _assignments = const [];
    _attempts = const [];
    _isLoading = false;
    _isRefreshing = false;
    _loaded = false;
    _error = null;
    notifyListeners();
  }

  Future<AttemptView> startAttempt(
    String quizId, {
    String? shareCode,
    String? assignmentId,
  }) => _repository.startAttempt(
    quizId,
    shareCode: shareCode,
    assignmentId: assignmentId,
  );

  Future<AttemptView> fetchAttempt(String attemptId) =>
      _repository.fetchAttempt(attemptId);

  Future<AttemptView> fetchReview(String attemptId) =>
      _repository.fetchReview(attemptId);
}
