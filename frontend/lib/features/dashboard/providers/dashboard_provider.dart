import 'package:flutter/foundation.dart';

import '../../../core/constants/enums.dart';
import '../../attempts/models/attempt_models.dart';
import '../../attempts/repositories/attempt_repository.dart';
import '../../live/models/live_models.dart';
import '../../live/repositories/live_repository.dart';
import '../../quizzes/models/quiz_models.dart';
import '../../quizzes/repositories/quiz_repository.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider({
    required this._quizRepository,
    required this._attemptRepository,
    required this._liveRepository,
  });

  final QuizRepository _quizRepository;
  final AttemptRepository _attemptRepository;
  final LiveRepository _liveRepository;

  List<QuizSummary> _popularQuizzes = const [];
  bool _popularLoading = false;
  String? _popularError;
  bool _popularLoaded = false;

  List<AttemptResult> _attempts = const [];
  List<LiveRoom> _rooms = const [];
  bool _activityLoading = false;
  bool _activityLoaded = false;
  String? _activityError;

  List<LiveLeaderboardEntry> _recentLeaderboard = const [];
  bool _rankingLoading = false;
  String? _rankingError;
  bool _isRefreshing = false;

  String? _activeUserId;

  List<QuizSummary> get popularQuizzes => _popularQuizzes;
  bool get popularLoading => _popularLoading;
  String? get popularError => _popularError;

  List<AttemptResult> get attempts => _attempts;
  List<LiveRoom> get rooms => _rooms;
  bool get activityLoading => _activityLoading;
  String? get activityError => _activityError;

  List<LiveLeaderboardEntry> get recentLeaderboard => _recentLeaderboard;
  bool get rankingLoading => _rankingLoading;
  String? get rankingError => _rankingError;
  bool get isRefreshing => _isRefreshing;

  bool get hasUser => _activeUserId != null;

  int get completedAttemptsCount =>
      _attempts.where((row) => row.status == AttemptStatus.completed).length;

  int? get globalSuccessRatePercent {
    final completed = _attempts
        .where((row) => row.status == AttemptStatus.completed)
        .toList();
    final total = completed.fold<int>(0, (sum, row) => sum + row.maxScore);
    if (total == 0) return null;
    final score = completed.fold<int>(0, (sum, row) => sum + (row.score ?? 0));
    return (score * 100 / total).round();
  }

  Future<void> ensureLoaded(String? userId) async {
    if (!_popularLoaded && !_popularLoading) {
      await loadPopular();
    }
    await syncUser(userId);
  }

  Future<void> refresh(String? userId) async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    notifyListeners();
    try {
      final silentPopular = _popularLoaded;
      if (_activeUserId != userId) {
        _activeUserId = userId;
        _activityLoaded = false;
        if (userId == null) {
          _clearUserData();
        }
      }
      final silentActivity = _activityLoaded;
      await Future.wait([
        loadPopular(silent: silentPopular),
        if (userId != null) loadPersonalActivity(silent: silentActivity),
      ]);
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  void invalidate() {
    _popularLoaded = false;
    _activityLoaded = false;
  }

  void _clearUserData() {
    _attempts = const [];
    _rooms = const [];
    _recentLeaderboard = const [];
    _activityLoading = false;
    _activityLoaded = false;
    _activityError = null;
    _rankingLoading = false;
    _rankingError = null;
  }

  Future<void> syncUser(String? userId) async {
    if (_activeUserId == userId && _activityLoaded) return;
    _activeUserId = userId;
    if (userId == null) {
      _clearUserData();
      notifyListeners();
      return;
    }
    await loadPersonalActivity(silent: _activityLoaded);
  }

  Future<void> loadPopular({bool silent = false}) async {
    if (!silent) {
      _popularLoading = true;
      _popularError = null;
      notifyListeners();
    } else {
      _popularError = null;
    }
    try {
      _popularQuizzes = await _quizRepository.fetchPopularQuizzes();
      _popularLoaded = true;
    } catch (error) {
      _popularError = error.toString();
    } finally {
      _popularLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPersonalActivity({bool silent = false}) async {
    if (_activeUserId == null) return;
    final userId = _activeUserId;
    if (!silent) {
      _activityLoading = true;
      _activityError = null;
      _rankingLoading = true;
      _rankingError = null;
      notifyListeners();
    } else {
      _activityError = null;
      _rankingError = null;
    }

    List<LiveRoom>? fetchedRooms;
    try {
      final results = await Future.wait([
        _attemptRepository.fetchAttempts(),
        _liveRepository.fetchRooms(),
      ]);
      if (_activeUserId != userId) return;
      _attempts = results[0] as List<AttemptResult>;
      fetchedRooms = results[1] as List<LiveRoom>;
      _rooms = fetchedRooms;
      _activityLoaded = true;
    } catch (error) {
      if (_activeUserId != userId) return;
      _activityError = error.toString();
      _rankingError = error.toString();
      _activityLoading = false;
      _rankingLoading = false;
      notifyListeners();
      return;
    }

    _activityLoading = false;
    notifyListeners();

    try {
      final latest = fetchedRooms
          .where((room) => room.state == LiveRoomState.finished)
          .firstOrNull;
      if (latest == null) {
        _recentLeaderboard = const [];
      } else {
        final details = await _liveRepository.fetchRoom(latest.id);
        if (_activeUserId != userId) return;
        _recentLeaderboard = details.leaderboard;
      }
    } catch (error) {
      if (_activeUserId != userId) return;
      _rankingError = error.toString();
    } finally {
      if (_activeUserId == userId) {
        _rankingLoading = false;
        notifyListeners();
      }
    }
  }
}
