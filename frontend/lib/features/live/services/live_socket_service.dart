import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/constants/enums.dart';
import '../../../core/network/api_client.dart';
import '../models/live_models.dart';

typedef LiveRoomCallback = void Function(LiveRoom room, bool firstSnapshot);
typedef ConnectionStatusCallback = void Function(RoomConnectionStatus status);

class LiveSocketService {
  LiveSocketService(this._api);

  final ApiClient _api;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retryTimer;
  Timer? _watchdogTimer;
  RoomConnectionStatus _status = RoomConnectionStatus.connecting;
  bool _disposed = false;
  bool _shouldReconnect = true;

  RoomConnectionStatus get status => _status;

  Future<void> connect({
    required String roomId,
    required LiveRoomCallback onRoomUpdate,
    required ConnectionStatusCallback onStatusChanged,
  }) async {
    if (_disposed || !_shouldReconnect) return;
    final socket = _api.connectLiveSocket();
    _channel = socket;
    var subscriptionSent = false;
    _resetWatchdog(socket, const Duration(seconds: 15), () {
      _handleReconnect(
        socket,
        roomId: roomId,
        onRoomUpdate: onRoomUpdate,
        onStatusChanged: onStatusChanged,
      );
    });

    _subscription = socket.stream.listen(
      (message) {
        if (_channel != socket || !subscriptionSent || message is! String) {
          return;
        }
        final Object? data;
        try {
          data = jsonDecode(message);
        } on FormatException {
          return;
        }
        if (data is! JsonMap) return;

        if (data['type'] == 'heartbeat' &&
            _status == RoomConnectionStatus.synchronized) {
          _resetWatchdog(socket, const Duration(seconds: 45), () {
            _handleReconnect(
              socket,
              roomId: roomId,
              onRoomUpdate: onRoomUpdate,
              onStatusChanged: onStatusChanged,
            );
          });
        }

        if (data['type'] != 'room' || data['room'] is! JsonMap) return;
        final rawRoom = data['room'] as JsonMap;
        if (rawRoom['id'] != roomId ||
            rawRoom['revision'] is! int ||
            rawRoom['state'] is! String ||
            rawRoom['leaderboard'] is! List) {
          return;
        }

        final LiveRoom parsed;
        try {
          parsed = LiveRoom.fromJson(rawRoom);
        } catch (_) {
          return;
        }

        _resetWatchdog(socket, const Duration(seconds: 45), () {
          _handleReconnect(
            socket,
            roomId: roomId,
            onRoomUpdate: onRoomUpdate,
            onStatusChanged: onStatusChanged,
          );
        });

        final firstSnapshot = _status != RoomConnectionStatus.synchronized;
        if (firstSnapshot) {
          _status = RoomConnectionStatus.synchronized;
          onStatusChanged(_status);
        }
        onRoomUpdate(parsed, firstSnapshot);
      },
      onDone: () => _handleReconnect(
        socket,
        roomId: roomId,
        onRoomUpdate: onRoomUpdate,
        onStatusChanged: onStatusChanged,
      ),
      onError: (Object _) => _handleReconnect(
        socket,
        roomId: roomId,
        onRoomUpdate: onRoomUpdate,
        onStatusChanged: onStatusChanged,
      ),
    );

    try {
      await socket.ready;
      if (!_disposed && _channel == socket) {
        subscriptionSent = true;
        socket.sink.add(jsonEncode({'roomId': roomId, 'token': _api.token}));
      }
    } catch (_) {
      _handleReconnect(
        socket,
        roomId: roomId,
        onRoomUpdate: onRoomUpdate,
        onStatusChanged: onStatusChanged,
      );
    }
  }

  void _resetWatchdog(
    WebSocketChannel socket,
    Duration timeout,
    void Function() onTimeout,
  ) {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(timeout, () {
      if (_channel == socket) onTimeout();
    });
  }

  void _handleReconnect(
    WebSocketChannel oldSocket, {
    required String roomId,
    required LiveRoomCallback onRoomUpdate,
    required ConnectionStatusCallback onStatusChanged,
  }) {
    if (_disposed || _channel != oldSocket) return;
    final denied = oldSocket.closeCode == 1008;
    _closeActiveSocket();
    _status = denied
        ? RoomConnectionStatus.denied
        : RoomConnectionStatus.reconnecting;
    onStatusChanged(_status);
    if (_shouldReconnect && !denied) {
      _retryTimer = Timer(const Duration(seconds: 2), () {
        connect(
          roomId: roomId,
          onRoomUpdate: onRoomUpdate,
          onStatusChanged: onStatusChanged,
        );
      });
    }
  }

  void reconnectNow({
    required String roomId,
    required LiveRoomCallback onRoomUpdate,
    required ConnectionStatusCallback onStatusChanged,
  }) {
    if (_disposed || !_shouldReconnect) return;
    _closeActiveSocket();
    _status = RoomConnectionStatus.connecting;
    onStatusChanged(_status);
    unawaited(
      connect(
        roomId: roomId,
        onRoomUpdate: onRoomUpdate,
        onStatusChanged: onStatusChanged,
      ),
    );
  }

  void stopAndDisconnect() {
    _shouldReconnect = false;
    _closeActiveSocket();
  }

  void _closeActiveSocket() {
    _retryTimer?.cancel();
    _watchdogTimer?.cancel();
    final socket = _channel;
    _channel = null;
    _subscription?.cancel();
    _subscription = null;
    socket?.sink.close();
  }

  void dispose() {
    _disposed = true;
    stopAndDisconnect();
  }
}
