// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quiz_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuestionModel _$QuestionModelFromJson(Map<String, dynamic> json) =>
    QuestionModel(
      index: (json['index'] as num?)?.toInt(),
      prompt: json['prompt'] as String? ?? '',
      type:
          $enumDecodeNullable(_$QuestionTypeEnumMap, json['type']) ??
          QuestionType.mcq,
      points: (json['points'] as num?)?.toInt() ?? 1,
      choices:
          (json['choices'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      correct:
          (json['correct'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
    );

Map<String, dynamic> _$QuestionModelToJson(QuestionModel instance) =>
    <String, dynamic>{
      'index': ?instance.index,
      'prompt': instance.prompt,
      'type': _$QuestionTypeEnumMap[instance.type]!,
      'points': instance.points,
      'choices': instance.choices,
      'correct': instance.correct,
    };

const _$QuestionTypeEnumMap = {
  QuestionType.mcq: 'MCQ',
  QuestionType.open: 'OPEN',
};

QuizSummary _$QuizSummaryFromJson(Map<String, dynamic> json) => QuizSummary(
  id: json['id'] as String,
  title: json['title'] as String,
  description: json['description'] as String? ?? '',
  subject: json['subject'] as String,
  difficulty:
      $enumDecodeNullable(_$QuizDifficultyEnumMap, json['difficulty']) ??
      QuizDifficulty.easy,
  durationSeconds: (json['durationSeconds'] as num).toInt(),
  maxAttempts: (json['maxAttempts'] as num).toInt(),
  questionCount: (json['questionCount'] as num).toInt(),
);

Map<String, dynamic> _$QuizSummaryToJson(QuizSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'subject': instance.subject,
      'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
      'durationSeconds': instance.durationSeconds,
      'maxAttempts': instance.maxAttempts,
      'questionCount': instance.questionCount,
    };

const _$QuizDifficultyEnumMap = {
  QuizDifficulty.easy: 'EASY',
  QuizDifficulty.medium: 'MEDIUM',
  QuizDifficulty.hard: 'HARD',
};

QuizContent _$QuizContentFromJson(Map<String, dynamic> json) => QuizContent(
  title: json['title'] as String? ?? '',
  subject: json['subject'] as String? ?? '',
  description: json['description'] as String? ?? '',
  difficulty:
      $enumDecodeNullable(_$QuizDifficultyEnumMap, json['difficulty']) ??
      QuizDifficulty.easy,
  visibility:
      $enumDecodeNullable(_$QuizVisibilityEnumMap, json['visibility']) ??
      QuizVisibility.public,
  durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 120,
  maxAttempts: (json['maxAttempts'] as num?)?.toInt() ?? 3,
  questions:
      (json['questions'] as List<dynamic>?)
          ?.map((e) => QuestionModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$QuizContentToJson(QuizContent instance) =>
    <String, dynamic>{
      'title': instance.title,
      'subject': instance.subject,
      'description': instance.description,
      'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
      'visibility': _$QuizVisibilityEnumMap[instance.visibility]!,
      'durationSeconds': instance.durationSeconds,
      'maxAttempts': instance.maxAttempts,
      'questions': instance.questions.map((e) => e.toJson()).toList(),
    };

const _$QuizVisibilityEnumMap = {
  QuizVisibility.public: 'PUBLIC',
  QuizVisibility.private: 'PRIVATE',
};

QuizDraft _$QuizDraftFromJson(Map<String, dynamic> json) => QuizDraft(
  id: json['id'] as String,
  published: json['published'] as bool? ?? false,
  shareCode: json['shareCode'] as String?,
  content: QuizContent.fromJson(json['content'] as Map<String, dynamic>),
);

Map<String, dynamic> _$QuizDraftToJson(QuizDraft instance) => <String, dynamic>{
  'id': instance.id,
  'published': instance.published,
  'shareCode': instance.shareCode,
  'content': instance.content.toJson(),
};
