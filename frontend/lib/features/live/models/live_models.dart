import 'package:json_annotation/json_annotation.dart';

import '../../../core/constants/enums.dart';

part 'live_models.g.dart';

@JsonSerializable()
class LiveLeaderboardEntry {
  const LiveLeaderboardEntry({
    required this.participantId,
    required this.name,
    required this.rank,
    required this.score,
    this.lastPoints,
  });

  final String participantId;
  final String name;
  final int rank;
  final int score;
  final int? lastPoints;

  factory LiveLeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      _$LiveLeaderboardEntryFromJson(json);

  Map<String, dynamic> toJson() => _$LiveLeaderboardEntryToJson(this);
}

@JsonSerializable()
class LiveQuestion {
  const LiveQuestion({required this.prompt, this.choices = const []});

  final String prompt;
  final List<String> choices;

  factory LiveQuestion.fromJson(Map<String, dynamic> json) =>
      _$LiveQuestionFromJson(json);

  Map<String, dynamic> toJson() => _$LiveQuestionToJson(this);
}

@JsonSerializable(explicitToJson: true)
class LiveRoom {
  const LiveRoom({
    required this.id,
    this.hostId = '',
    required this.title,
    this.code = '',
    required this.state,
    this.revision = 0,
    this.questionIndex,
    this.totalQuestions,
    this.questionSeconds,
    this.deadline,
    this.serverTime,
    this.question,
    this.leaderboard = const [],
  });

  final String id;
  final String hostId;
  final String title;
  final String code;
  final LiveRoomState state;
  final int revision;
  final int? questionIndex;
  final int? totalQuestions;
  final int? questionSeconds;
  final String? deadline;
  final String? serverTime;
  final LiveQuestion? question;
  final List<LiveLeaderboardEntry> leaderboard;

  factory LiveRoom.fromJson(Map<String, dynamic> json) =>
      _$LiveRoomFromJson(json);

  Map<String, dynamic> toJson() => _$LiveRoomToJson(this);
}

@JsonSerializable()
class CreateLiveRoomRequest {
  const CreateLiveRoomRequest({
    required this.quizId,
    required this.questionSeconds,
  });

  final String quizId;
  final int questionSeconds;

  factory CreateLiveRoomRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateLiveRoomRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CreateLiveRoomRequestToJson(this);
}

@JsonSerializable()
class SubmitLiveAnswerRequest {
  const SubmitLiveAnswerRequest({
    required this.questionIndex,
    required this.choices,
  });

  final int questionIndex;
  final List<int> choices;

  factory SubmitLiveAnswerRequest.fromJson(Map<String, dynamic> json) =>
      _$SubmitLiveAnswerRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SubmitLiveAnswerRequestToJson(this);
}
