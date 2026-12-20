import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/enums.dart';
import '../models/live_models.dart';
import '../repositories/live_repository.dart';
import '../services/live_socket_service.dart';
import '../services/live_sound_service.dart';

class LiveRoomsProvider extends ChangeNotifier {
  LiveRoomsProvider(this._repository);

  final LiveRepository _repository;

  List<LiveRoom> _rooms = const [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _loaded = false;
  String? _error;

  List<LiveRoom> get rooms => _rooms;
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
      _rooms = await _repository.fetchRooms();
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
    _rooms = const [];
    _isLoading = false;
    _isRefreshing = false;
    _loaded = false;
    _error = null;
    notifyListeners();
  }

  Future<LiveRoom> joinRoom(String code) => _repository.joinRoom(code);

  Future<LiveRoom> fetchRoom(String roomId) => _repository.fetchRoom(roomId);

  Future<LiveRoom> createRoom({
    required String quizId,
    required int questionSeconds,
  }) =>
      _repository.createRoom(quizId: quizId, questionSeconds: questionSeconds);
}

class LiveRoomSessionProvider extends ChangeNotifier {
  LiveRoomSessionProvider({
    required this._repository,
    required this._socketService,
    required LiveRoom initial,
    required this.currentUserId,
    this.demonstration = false,
    LiveSoundService? soundService,
  }) : _room = initial,
       _soundService =
           soundService ??
           (demonstration ? LiveSoundService.silent() : LiveSoundService()) {
    _synchronizeClock();
    if (!demonstration) {
      unawaited(_loadSoundPreference());
    }
    if (!isClosed && !demonstration) {
      _connectSocket();
    }
    _tickTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!_disposed && _room.state == LiveRoomState.active) {
        _maybePlayCountdownTick();
        notifyListeners();
      }
    });
  }

  final LiveRepository _repository;
  final LiveSocketService _socketService;
  final LiveSoundService _soundService;
  final String currentUserId;
  final bool demonstration;

  LiveRoom _room;
  final Set<int> _selectedChoices = <int>{};
  final Stopwatch _clock = Stopwatch();
  Timer? _tickTimer;
  RoomConnectionStatus _connectionStatus = RoomConnectionStatus.connecting;
  bool _answered = false;
  bool _isBusy = false;
  bool _isRefreshing = false;
  int _atReceiptMs = 0;
  int? _lastTickSecond;
  bool _disposed = false;

  LiveRoom get room => _room;
  RoomConnectionStatus get connectionStatus => _connectionStatus;
  Set<int> get selectedChoices => Set.unmodifiable(_selectedChoices);
  bool get answered => _answered;
  bool get isBusy => _isBusy;
  bool get isRefreshing => _isRefreshing;
  bool get isMuted => _soundService.isMuted;
  bool get isHost => _room.hostId == currentUserId;
  bool get isClosed => _room.state.isClosed;

  Future<void> _loadSoundPreference() async {
    final before = _soundService.isMuted;
    final after = await _soundService.loadMutePreference();
    if (!_disposed && before != after) {
      notifyListeners();
    }
  }

  Future<void> toggleMute() async {
    if (_disposed) return;
    await _soundService.setMuted(!_soundService.isMuted);
    if (!_disposed) notifyListeners();
  }

  void _playSound(LiveSoundEffect effect) {
    if (_disposed || demonstration || _soundService.isMuted) return;
    unawaited(_soundService.play(effect));
  }

  void _triggerHaptic(Future<void> Function() feedback) {
    if (_disposed || demonstration || _soundService.isMuted || kIsWeb) return;
    unawaited(feedback().catchError((Object _) {}));
  }

  void _maybePlayCountdownTick() {
    if (_disposed || demonstration || _room.state != LiveRoomState.active) {
      return;
    }
    if (!isHost && _answered) return;
    final remaining = remainingSeconds;
    if (remaining >= 1 && remaining <= 5 && remaining != _lastTickSecond) {
      _lastTickSecond = remaining;
      _playSound(LiveSoundEffect.countdownTick);
    }
  }

  void _connectSocket() {
    _socketService.connect(
      roomId: _room.id,
      onRoomUpdate: (update, firstSnapshot) =>
          applyUpdate(update, resyncClock: firstSnapshot),
      onStatusChanged: _handleStatusChanged,
    );
  }

  void _handleStatusChanged(RoomConnectionStatus status) {
    if (_disposed) return;
    _connectionStatus = status;
    notifyListeners();
  }

  int get remainingSeconds =>
      ((_atReceiptMs - _clock.elapsedMilliseconds + 999) ~/ 1000).clamp(0, 180);

  int get questionDurationSeconds =>
      _room.questionSeconds ?? (_atReceiptMs / 1000).ceil();

  void _synchronizeClock() {
    final deadline = _room.deadline;
    final serverTime = _room.serverTime;
    _atReceiptMs = (deadline == null || serverTime == null)
        ? 0
        : DateTime.parse(deadline)
              .difference(DateTime.parse(serverTime))
              .inMilliseconds;
    _clock
      ..reset()
      ..start();
  }

  void applyUpdate(LiveRoom update, {bool resyncClock = false}) {
    if (_disposed || update.revision < _room.revision) return;
    final previous = _room;
    final revisionAdvanced = update.revision != previous.revision;
    if (update.questionIndex != previous.questionIndex) {
      _selectedChoices.clear();
      _answered = false;
      _lastTickSecond = null;
    }
    if (update.state != LiveRoomState.active) {
      _lastTickSecond = null;
    }
    if (revisionAdvanced || resyncClock) {
      _room = update;
      _synchronizeClock();
    }
    if (revisionAdvanced) {
      _playTransitionSound(previous, update);
    }
    if (isClosed) {
      _socketService.stopAndDisconnect();
    }
    notifyListeners();
  }

  void _playTransitionSound(LiveRoom previous, LiveRoom next) {
    final stateChanged = next.state != previous.state;
    final questionChanged = next.questionIndex != previous.questionIndex;

    if (next.state == LiveRoomState.finished && stateChanged) {
      _playSound(LiveSoundEffect.podiumFanfare);
      return;
    }
    if (next.state == LiveRoomState.active &&
        (stateChanged || questionChanged)) {
      _playSound(LiveSoundEffect.questionStart);
      return;
    }
    if (next.state == LiveRoomState.reveal &&
        previous.state == LiveRoomState.active) {
      if (isHost) {
        _playSound(LiveSoundEffect.questionStart);
        return;
      }
      final me = next.leaderboard
          .where((row) => row.participantId == currentUserId)
          .firstOrNull;
      _playSound(
        (me?.lastPoints ?? 0) > 0
            ? LiveSoundEffect.revealCorrect
            : LiveSoundEffect.revealWrong,
      );
      return;
    }
    if (next.state == LiveRoomState.lobby &&
        previous.state == LiveRoomState.lobby &&
        next.leaderboard.length > previous.leaderboard.length) {
      _playSound(LiveSoundEffect.playerJoin);
    }
  }

  void toggleChoice(int index) {
    if (demonstration ||
        isHost ||
        _answered ||
        _isBusy ||
        remainingSeconds == 0) {
      return;
    }
    if (_selectedChoices.contains(index)) {
      _selectedChoices.remove(index);
    } else {
      _selectedChoices.add(index);
    }
    _playSound(LiveSoundEffect.choiceTap);
    _triggerHaptic(HapticFeedback.selectionClick);
    notifyListeners();
  }

  Future<void> refreshRoom() async {
    if (_disposed || demonstration || _isRefreshing) return;
    _isRefreshing = true;
    notifyListeners();
    try {
      final fresh = await _repository.fetchRoom(_room.id);
      if (_disposed) return;
      applyUpdate(fresh, resyncClock: true);
      if (!isClosed && _connectionStatus != RoomConnectionStatus.synchronized) {
        _socketService.reconnectNow(
          roomId: _room.id,
          onRoomUpdate: (update, firstSnapshot) =>
              applyUpdate(update, resyncClock: firstSnapshot),
          onStatusChanged: _handleStatusChanged,
        );
      }
    } finally {
      _isRefreshing = false;
      if (!_disposed) notifyListeners();
    }
  }

  void resyncOnResume() {
    if (_disposed || demonstration || isClosed) return;
    unawaited(refreshRoom().catchError((Object _) {}));
  }

  Future<void> advanceRoom() =>
      _runHostAction(() => _repository.advanceRoom(_room.id));

  Future<void> cancelRoom() =>
      _runHostAction(() => _repository.cancelRoom(_room.id));

  Future<void> _runHostAction(Future<LiveRoom> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    notifyListeners();
    try {
      applyUpdate(await action());
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> submitAnswer() async {
    if (_isBusy) return;
    final questionIndex = _room.questionIndex;
    if (questionIndex == null) return;
    _isBusy = true;
    notifyListeners();
    try {
      await _repository.submitAnswer(
        _room.id,
        questionIndex: questionIndex,
        choices: _selectedChoices.toList(),
      );
      if (!_disposed && _room.questionIndex == questionIndex) {
        _answered = true;
        _playSound(LiveSoundEffect.answerSubmit);
        _triggerHaptic(HapticFeedback.lightImpact);
      }
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _tickTimer?.cancel();
    _socketService.dispose();
    unawaited(_soundService.dispose());
    super.dispose();
  }
}
