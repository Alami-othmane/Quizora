import '../models/live_models.dart';
import '../services/live_service.dart';

class LiveRepository {
  const LiveRepository(this._service);

  final LiveService _service;

  Future<List<LiveRoom>> fetchRooms() async {
    final rows = await _service.fetchRooms();
    return rows.map(LiveRoom.fromJson).toList();
  }

  Future<LiveRoom> fetchRoom(String roomId) async =>
      LiveRoom.fromJson(await _service.fetchRoom(roomId));

  Future<LiveRoom> createRoom({
    required String quizId,
    required int questionSeconds,
  }) async {
    final request = CreateLiveRoomRequest(
      quizId: quizId,
      questionSeconds: questionSeconds,
    );
    return LiveRoom.fromJson(await _service.createRoom(request.toJson()));
  }

  Future<LiveRoom> joinRoom(String code) async =>
      LiveRoom.fromJson(await _service.joinRoom(code));

  Future<LiveRoom> advanceRoom(String roomId) async =>
      LiveRoom.fromJson(await _service.advanceRoom(roomId));

  Future<LiveRoom> cancelRoom(String roomId) async =>
      LiveRoom.fromJson(await _service.cancelRoom(roomId));

  Future<void> submitAnswer(
    String roomId, {
    required int questionIndex,
    required List<int> choices,
  }) {
    final request = SubmitLiveAnswerRequest(
      questionIndex: questionIndex,
      choices: choices,
    );
    return _service.submitAnswer(roomId, request.toJson());
  }
}
