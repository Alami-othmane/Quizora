// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assistance_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AssistanceCapability _$AssistanceCapabilityFromJson(
  Map<String, dynamic> json,
) => AssistanceCapability(aiEnabled: json['aiEnabled'] as bool? ?? false);

Map<String, dynamic> _$AssistanceCapabilityToJson(
  AssistanceCapability instance,
) => <String, dynamic>{'aiEnabled': instance.aiEnabled};

ProposalError _$ProposalErrorFromJson(Map<String, dynamic> json) =>
    ProposalError(
      row: (json['row'] as num).toInt(),
      message: json['message'] as String,
    );

Map<String, dynamic> _$ProposalErrorToJson(ProposalError instance) =>
    <String, dynamic>{'row': instance.row, 'message': instance.message};

QuestionProposal _$QuestionProposalFromJson(Map<String, dynamic> json) =>
    QuestionProposal(
      proposalId: json['proposalId'] as String?,
      reference: json['reference'] as String? ?? '',
      questions:
          (json['questions'] as List<dynamic>?)
              ?.map((e) => QuestionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      errors:
          (json['errors'] as List<dynamic>?)
              ?.map((e) => ProposalError.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$QuestionProposalToJson(QuestionProposal instance) =>
    <String, dynamic>{
      'proposalId': instance.proposalId,
      'reference': instance.reference,
      'questions': instance.questions.map((e) => e.toJson()).toList(),
      'errors': instance.errors.map((e) => e.toJson()).toList(),
    };

GenerateThemeRequest _$GenerateThemeRequestFromJson(
  Map<String, dynamic> json,
) => GenerateThemeRequest(
  theme: json['theme'] as String,
  count: (json['count'] as num).toInt(),
  language: json['language'] as String,
  difficulty: $enumDecode(_$QuizDifficultyEnumMap, json['difficulty']),
);

Map<String, dynamic> _$GenerateThemeRequestToJson(
  GenerateThemeRequest instance,
) => <String, dynamic>{
  'theme': instance.theme,
  'count': instance.count,
  'language': instance.language,
  'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
};

const _$QuizDifficultyEnumMap = {
  QuizDifficulty.easy: 'EASY',
  QuizDifficulty.medium: 'MEDIUM',
  QuizDifficulty.hard: 'HARD',
};

GenerateQuizRequest _$GenerateQuizRequestFromJson(Map<String, dynamic> json) =>
    GenerateQuizRequest(
      topic: json['topic'] as String,
      count: (json['count'] as num).toInt(),
      questionType: $enumDecode(
        _$AiQuestionTypeModeEnumMap,
        json['questionType'],
      ),
      difficulty: $enumDecode(_$QuizDifficultyEnumMap, json['difficulty']),
      language: json['language'] as String,
    );

Map<String, dynamic> _$GenerateQuizRequestToJson(
  GenerateQuizRequest instance,
) => <String, dynamic>{
  'topic': instance.topic,
  'count': instance.count,
  'questionType': _$AiQuestionTypeModeEnumMap[instance.questionType]!,
  'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
  'language': instance.language,
};

const _$AiQuestionTypeModeEnumMap = {
  AiQuestionTypeMode.mcq: 'MCQ',
  AiQuestionTypeMode.open: 'OPEN',
  AiQuestionTypeMode.mixed: 'MIXED',
};

ApproveProposalRequest _$ApproveProposalRequestFromJson(
  Map<String, dynamic> json,
) => ApproveProposalRequest(
  quizId: json['quizId'] as String,
  questions: (json['questions'] as List<dynamic>)
      .map((e) => QuestionModel.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ApproveProposalRequestToJson(
  ApproveProposalRequest instance,
) => <String, dynamic>{
  'quizId': instance.quizId,
  'questions': instance.questions.map((e) => e.toJson()).toList(),
};
