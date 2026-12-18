import 'package:flutter/foundation.dart';

import '../../../core/constants/enums.dart';
import '../models/quiz_models.dart';
import '../repositories/quiz_repository.dart';

class LibraryProvider extends ChangeNotifier {
  LibraryProvider(this._repository, {String? initialShareCode})
    : _sharedCode = initialShareCode;

  final QuizRepository _repository;

  List<QuizSummary> _quizzes = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  String? _error;
  bool _initialized = false;

  String _query = '';
  String _subject = '';
  QuizDifficulty? _difficulty;
  bool _popular = false;
  int _page = 0;
  String? _sharedCode;

  List<QuizSummary> get quizzes => _quizzes;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get error => _error;
  String get query => _query;
  String get subject => _subject;
  QuizDifficulty? get difficulty => _difficulty;
  bool get popular => _popular;
  int get page => _page;
  String? get sharedCode => _sharedCode;

  int get activeFilterCount =>
      (_subject.isNotEmpty ? 1 : 0) +
      (_difficulty != null ? 1 : 0) +
      (_popular ? 1 : 0);

  bool get hasActiveFilters => activeFilterCount > 0 || _query.isNotEmpty;

  Future<void> ensureLoaded() async {
    if (_initialized || _isLoading) return;
    await load();
  }

  Future<void> refresh() => load(silent: _initialized);

  void invalidate() {
    _initialized = false;
  }

  Future<void> load({bool silent = false}) async {
    if (silent && _initialized) {
      _isRefreshing = true;
      _error = null;
      notifyListeners();
    } else {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }
    try {
      if (_sharedCode case final String code) {
        _quizzes = [await _repository.fetchSharedQuiz(code)];
      } else {
        _quizzes = await _repository.fetchLibrary(
          query: _query,
          subject: _subject,
          difficulty: _difficulty,
          popular: _popular,
          page: _page,
        );
      }
      _initialized = true;
    } catch (failure) {
      _error = failure.toString();
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> searchQuery(String query) async {
    _query = query.trim();
    _page = 0;
    await load();
  }

  Future<void> search({required String query, required String subject}) async {
    _query = query.trim();
    _subject = subject.trim();
    _page = 0;
    await load();
  }

  Future<void> applyFilters({
    String? query,
    required String subject,
    required QuizDifficulty? difficulty,
    required bool popular,
  }) async {
    if (query != null) _query = query.trim();
    _subject = subject.trim();
    _difficulty = difficulty;
    _popular = popular;
    _page = 0;
    await load();
  }

  Future<void> resetFilters() async {
    _query = '';
    _subject = '';
    _difficulty = null;
    _popular = false;
    _page = 0;
    await load();
  }

  Future<void> setDifficulty(QuizDifficulty? value) async {
    _difficulty = value;
    _page = 0;
    await load();
  }

  Future<void> setPopular(bool value) async {
    _popular = value;
    _page = 0;
    await load();
  }

  Future<void> clearSubject() async {
    _subject = '';
    _page = 0;
    await load();
  }

  Future<void> goToPage(int nextPage) async {
    _page = nextPage;
    await load();
  }

  Future<void> openSharedCode(String code) async {
    _sharedCode = code;
    _page = 0;
    await load();
  }

  Future<void> clearSharedCode() async {
    _sharedCode = null;
    _page = 0;
    await load();
  }
}
