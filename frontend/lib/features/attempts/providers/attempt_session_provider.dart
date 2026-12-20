import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/constants/enums.dart';
import '../../quizzes/models/quiz_models.dart';
import '../models/attempt_models.dart';
import '../repositories/attempt_repository.dart';

class AttemptSessionProvider extends ChangeNotifier {
  AttemptSessionProvider({
    required this._repository,
    required AttemptView initial,
    this.review = false,
  }) : _view = initial {
    _synchronize();
    _restoreCurrentQuestion();
    if (isActive) {
      _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (_disposed || !isActive) return;
        if (remainingMs == 0 && !_isBusy && !_expired) {
          _expired = true;
          _runUpdate(() => _repository.fetchAttempt(attemptId));
        } else {
          notifyListeners();
        }
      });
    }
  }

  final AttemptRepository _repository;
  final bool review;

  AttemptView _view;
  final Set<int> _selectedChoices = <int>{};
  String _currentOpenText = '';
  final Stopwatch _clock = Stopwatch();
  Timer? _timer;
  int _atReceiptMs = 0;
  int _currentIndex = 0;
  bool _isBusy = false;
  bool _isDirty = false;
  bool _expired = false;
  bool _disposed = false;
  String? _lastError;

  AttemptView get view => _view;
  AttemptResult get result => _view.result;
  List<QuestionModel> get questions => _view.questions;
  List<AttemptAnswer> get answers => _view.answers;
  String get attemptId => _view.result.id;
  bool get isActive => _view.result.status == AttemptStatus.active;
  int get currentIndex => _currentIndex;
  Set<int> get selectedChoices => Set.unmodifiable(_selectedChoices);
  String get currentOpenText => _currentOpenText;
  bool get isBusy => _isBusy;
  bool get isDirty => _isDirty;
  String? get lastError => _lastError;

  QuestionModel get currentQuestion => questions[_currentIndex];

  int get remainingMs =>
      (_atReceiptMs - _clock.elapsedMilliseconds).clamp(0, 7200000);

  int get remainingSeconds => (remainingMs + 999) ~/ 1000;

  int get totalDurationMs {
    final started = result.startedAt;
    if (started == null) return _atReceiptMs <= 0 ? 1 : _atReceiptMs;
    return DateTime.parse(_view.deadline)
        .difference(DateTime.parse(started))
        .inMilliseconds
        .clamp(1, 7200000);
  }

  void _synchronize() {
    _atReceiptMs = DateTime.parse(_view.deadline)
        .difference(DateTime.parse(_view.serverTime))
        .inMilliseconds;
    _clock
      ..reset()
      ..start();
  }

  void _restoreCurrentQuestion() {
    final mark = answers
        .where((answer) => answer.index == _currentIndex)
        .firstOrNull;
    _currentOpenText = mark?.response.text ?? '';
    _selectedChoices
      ..clear()
      ..addAll(mark?.response.choices ?? const []);
    _isDirty = false;
  }

  void toggleChoice(int choiceIndex) {
    if (_isBusy || remainingMs == 0) return;
    if (_selectedChoices.contains(choiceIndex)) {
      _selectedChoices.remove(choiceIndex);
    } else {
      _selectedChoices.add(choiceIndex);
    }
    _isDirty = true;
    notifyListeners();
  }

  void updateOpenText(String value) {
    _currentOpenText = value;
    _isDirty = true;
    notifyListeners();
  }

  Future<bool> goToPrevious() => jumpTo(_currentIndex - 1);

  Future<bool> jumpTo(int targetIndex) async {
    if (_isBusy ||
        targetIndex == _currentIndex ||
        targetIndex < 0 ||
        targetIndex >= questions.length) {
      return false;
    }
    if (_isDirty && remainingMs > 0) {
      return _runUpdate(_saveCurrent, targetIndex: targetIndex);
    }
    _currentIndex = targetIndex;
    _restoreCurrentQuestion();
    notifyListeners();
    return true;
  }

  bool isQuestionAnswered(int questionIndex) {
    final mark = answers
        .where((answer) => answer.index == questionIndex)
        .firstOrNull;
    if (mark == null) return false;
    return mark.response.choices.isNotEmpty ||
        (mark.response.text?.trim().isNotEmpty ?? false);
  }

  Future<bool> saveAndContinue() =>
      _runUpdate(_saveCurrent, advanceOnSuccess: true);

  Future<bool> submit() => _runUpdate(() async {
    if (_isDirty && remainingMs > 0) {
      await _saveCurrent();
    }
    return _repository.submitAttempt(attemptId);
  });

  Future<bool> gradeQuestion(
    int questionIndex, {
    required int points,
    required String feedback,
  }) => _runUpdate(
    () => _repository.gradeAnswer(
      attemptId,
      questionIndex,
      points: points,
      feedback: feedback,
    ),
  );

  Future<AttemptView> _saveCurrent() {
    final isOpen = currentQuestion.type == QuestionType.open;
    final response = AttemptResponse(
      choices: isOpen ? const [] : _selectedChoices.toList(),
      text: isOpen ? _currentOpenText : null,
    );
    return _repository.saveAnswer(attemptId, _currentIndex, response);
  }

  Future<bool> _runUpdate(
    Future<AttemptView> Function() action, {
    bool advanceOnSuccess = false,
    int? targetIndex,
  }) async {
    if (_isBusy) return false;
    _isBusy = true;
    _lastError = null;
    notifyListeners();
    try {
      final updated = await action();
      if (_disposed) return false;
      _view = updated;
      _synchronize();
      if (targetIndex != null &&
          targetIndex >= 0 &&
          targetIndex < questions.length) {
        _currentIndex = targetIndex;
      } else if (advanceOnSuccess && _currentIndex < questions.length - 1) {
        _currentIndex++;
      }
      _restoreCurrentQuestion();
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  AttemptAnswer answerForQuestion(int questionIndex) =>
      answers.firstWhere((answer) => answer.index == questionIndex);

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
