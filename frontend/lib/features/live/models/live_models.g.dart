// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'live_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LiveLeaderboardEntry _$LiveLeaderboardEntryFromJson(
  Map<String, dynamic> json,
) => LiveLeaderboardEntry(
  participantId: json['participantId'] as String,
  name: json['name'] as String,
  rank: (json['rank'] as num).toInt(),
  score: (json['score'] as num).toInt(),
  lastPoints: (json['lastPoints'] as num?)?.toInt(),
);

Map<String, dynamic> _$LiveLeaderboardEntryToJson(
  LiveLeaderboardEntry instance,
) => <String, dynamic>{
  'participantId': instance.participantId,
  'name': instance.name,
  'rank': instance.rank,
  'score': instance.score,
  'lastPoints': instance.lastPoints,
};

LiveQuestion _$LiveQuestionFromJson(Map<String, dynamic> json) => LiveQuestion(
  prompt: json['prompt'] as String,
  choices:
      (json['choices'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
);

Map<String, dynamic> _$LiveQuestionToJson(LiveQuestion instance) =>
    <String, dynamic>{'prompt': instance.prompt, 'choices': instance.choices};

LiveRoom _$LiveRoomFromJson(Map<String, dynamic> json) => LiveRoom(
  id: json['id'] as String,
  hostId: json['hostId'] as String? ?? '',
  title: json['title'] as String,
  code: json['code'] as String? ?? '',
  state: $enumDecode(_$LiveRoomStateEnumMap, json['state']),
  revision: (json['revision'] as num?)?.toInt() ?? 0,
  questionIndex: (json['questionIndex'] as num?)?.toInt(),
  totalQuestions: (json['totalQuestions'] as num?)?.toInt(),
  questionSeconds: (json['questionSeconds'] as num?)?.toInt(),
  deadline: json['deadline'] as String?,
  serverTime: json['serverTime'] as String?,
  question: json['question'] == null
      ? null
      : LiveQuestion.fromJson(json['question'] as Map<String, dynamic>),
  leaderboard:
      (json['leaderboard'] as List<dynamic>?)
          ?.map((e) => LiveLeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$LiveRoomToJson(LiveRoom instance) => <String, dynamic>{
  'id': instance.id,
  'hostId': instance.hostId,
  'title': instance.title,
  'code': instance.code,
  'state': _$LiveRoomStateEnumMap[instance.state]!,
  'revision': instance.revision,
  'questionIndex': instance.questionIndex,
  'totalQuestions': instance.totalQuestions,
  'questionSeconds': instance.questionSeconds,
  'deadline': instance.deadline,
  'serverTime': instance.serverTime,
  'question': instance.question?.toJson(),
  'leaderboard': instance.leaderboard.map((e) => e.toJson()).toList(),
};

const _$LiveRoomStateEnumMap = {
  LiveRoomState.lobby: 'LOBBY',
  LiveRoomState.active: 'ACTIVE',
  LiveRoomState.reveal: 'REVEAL',
  LiveRoomState.finished: 'FINISHED',
  LiveRoomState.cancelled: 'CANCELLED',
};

CreateLiveRoomRequest _$CreateLiveRoomRequestFromJson(
  Map<String, dynamic> json,
) => CreateLiveRoomRequest(
  quizId: json['quizId'] as String,
  questionSeconds: (json['questionSeconds'] as num).toInt(),
);

Map<String, dynamic> _$CreateLiveRoomRequestToJson(
  CreateLiveRoomRequest instance,
) => <String, dynamic>{
  'quizId': instance.quizId,
  'questionSeconds': instance.questionSeconds,
};

SubmitLiveAnswerRequest _$SubmitLiveAnswerRequestFromJson(
  Map<String, dynamic> json,
) => SubmitLiveAnswerRequest(
  questionIndex: (json['questionIndex'] as num).toInt(),
  choices: (json['choices'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
);

Map<String, dynamic> _$SubmitLiveAnswerRequestToJson(
  SubmitLiveAnswerRequest instance,
) => <String, dynamic>{
  'questionIndex': instance.questionIndex,
  'choices': instance.choices,
};
