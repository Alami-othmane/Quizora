import 'package:flutter/foundation.dart';

import '../../attempts/models/attempt_models.dart';
import '../models/group_models.dart';
import '../repositories/group_repository.dart';

class GroupsProvider extends ChangeNotifier {
  GroupsProvider(this._repository);

  final GroupRepository _repository;

  List<StudyGroup> _groups = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _loaded = false;
  String? _error;

  List<StudyGroup> get groups => _groups;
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
      _groups = await _repository.fetchGroups();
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
    _groups = const [];
    _isLoading = false;
    _isRefreshing = false;
    _loaded = false;
    _error = null;
    notifyListeners();
  }

  Future<void> createGroup(String name) async {
    await _repository.createGroup(name);
    await load();
  }
}

class GroupDetailProvider extends ChangeNotifier {
  GroupDetailProvider({required this._repository, required StudyGroup initial})
    : _group = initial;

  final GroupRepository _repository;

  StudyGroup _group;
  List<ReviewItem> _results = const [];
  bool _resultsLoading = false;
  bool _resultsRefreshing = false;
  bool _resultsLoaded = false;
  String? _resultsError;
  bool _isBusy = false;

  StudyGroup get group => _group;
  List<ReviewItem> get results => _results;
  bool get resultsLoading => _resultsLoading;
  bool get resultsRefreshing => _resultsRefreshing;
  String? get resultsError => _resultsError;
  bool get isBusy => _isBusy;

  Future<void> loadResults() async {
    if (!_resultsLoaded) {
      _resultsLoading = true;
      _resultsError = null;
      notifyListeners();
    } else {
      _resultsRefreshing = true;
      _resultsError = null;
      notifyListeners();
    }
    try {
      _results = await _repository.fetchResults(_group.id);
      _resultsLoaded = true;
    } catch (failure) {
      _resultsError = failure.toString();
    } finally {
      _resultsLoading = false;
      _resultsRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> addMember(String email) =>
      _mutate(() => _repository.addMember(_group.id, email));

  Future<void> assignQuiz(String quizId) =>
      _mutate(() => _repository.assignQuiz(_group.id, quizId));

  Future<Uint8List> downloadResultsCsv() =>
      _repository.downloadResultsCsv(_group.id);

  Future<void> _mutate(Future<StudyGroup> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    notifyListeners();
    try {
      _group = await action();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
