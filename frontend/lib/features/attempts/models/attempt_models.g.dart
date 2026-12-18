// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attempt_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AssignmentItem _$AssignmentItemFromJson(Map<String, dynamic> json) =>
    AssignmentItem(
      id: json['id'] as String,
      quizId: json['quizId'] as String,
      title: json['title'] as String,
    );

Map<String, dynamic> _$AssignmentItemToJson(AssignmentItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'quizId': instance.quizId,
      'title': instance.title,
    };

AttemptResult _$AttemptResultFromJson(Map<String, dynamic> json) =>
    AttemptResult(
      id: json['id'] as String,
      title: json['title'] as String,
      status: $enumDecode(_$AttemptStatusEnumMap, json['status']),
      score: (json['score'] as num?)?.toInt(),
      maxScore: (json['maxScore'] as num).toInt(),
      startedAt: json['startedAt'] as String?,
      submittedAt: json['submittedAt'] as String?,
    );

Map<String, dynamic> _$AttemptResultToJson(AttemptResult instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'status': _$AttemptStatusEnumMap[instance.status]!,
      'score': instance.score,
      'maxScore': instance.maxScore,
      'startedAt': instance.startedAt,
      'submittedAt': instance.submittedAt,
    };

const _$AttemptStatusEnumMap = {
  AttemptStatus.active: 'ACTIVE',
  AttemptStatus.pendingReview: 'PENDING_REVIEW',
  AttemptStatus.completed: 'COMPLETED',
};

AttemptResponse _$AttemptResponseFromJson(Map<String, dynamic> json) =>
    AttemptResponse(
      choices:
          (json['choices'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      text: json['text'] as String?,
    );

Map<String, dynamic> _$AttemptResponseToJson(AttemptResponse instance) =>
    <String, dynamic>{'choices': instance.choices, 'text': ?instance.text};

AttemptAnswer _$AttemptAnswerFromJson(Map<String, dynamic> json) =>
    AttemptAnswer(
      index: (json['index'] as num).toInt(),
      response: AttemptResponse.fromJson(
        json['response'] as Map<String, dynamic>,
      ),
      points: (json['points'] as num?)?.toInt(),
      feedback: json['feedback'] as String?,
    );

Map<String, dynamic> _$AttemptAnswerToJson(AttemptAnswer instance) =>
    <String, dynamic>{
      'index': instance.index,
      'response': instance.response.toJson(),
      'points': instance.points,
      'feedback': instance.feedback,
    };

AttemptView _$AttemptViewFromJson(Map<String, dynamic> json) => AttemptView(
  deadline: json['deadline'] as String,
  serverTime: json['serverTime'] as String,
  result: AttemptResult.fromJson(json['result'] as Map<String, dynamic>),
  questions:
      (json['questions'] as List<dynamic>?)
          ?.map((e) => QuestionModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  answers:
      (json['answers'] as List<dynamic>?)
          ?.map((e) => AttemptAnswer.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$AttemptViewToJson(AttemptView instance) =>
    <String, dynamic>{
      'deadline': instance.deadline,
      'serverTime': instance.serverTime,
      'result': instance.result.toJson(),
      'questions': instance.questions.map((e) => e.toJson()).toList(),
      'answers': instance.answers.map((e) => e.toJson()).toList(),
    };

ReviewItem _$ReviewItemFromJson(Map<String, dynamic> json) => ReviewItem(
  participant: json['participant'] as String,
  result: AttemptResult.fromJson(json['result'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ReviewItemToJson(ReviewItem instance) =>
    <String, dynamic>{
      'participant': instance.participant,
      'result': instance.result.toJson(),
    };

StartAttemptRequest _$StartAttemptRequestFromJson(Map<String, dynamic> json) =>
    StartAttemptRequest(
      code: json['code'] as String?,
      assignmentId: json['assignmentId'] as String?,
    );

Map<String, dynamic> _$StartAttemptRequestToJson(
  StartAttemptRequest instance,
) => <String, dynamic>{
  'code': ?instance.code,
  'assignmentId': ?instance.assignmentId,
};

GradeAnswerRequest _$GradeAnswerRequestFromJson(Map<String, dynamic> json) =>
    GradeAnswerRequest(
      points: (json['points'] as num).toInt(),
      feedback: json['feedback'] as String,
    );

Map<String, dynamic> _$GradeAnswerRequestToJson(GradeAnswerRequest instance) =>
    <String, dynamic>{'points': instance.points, 'feedback': instance.feedback};
