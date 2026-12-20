import 'package:json_annotation/json_annotation.dart';

import '../../../core/constants/enums.dart';
import '../../quizzes/models/quiz_models.dart';

part 'assistance_models.g.dart';

@JsonSerializable()
class AssistanceCapability {
  const AssistanceCapability({this.aiEnabled = false});

  final bool aiEnabled;

  factory AssistanceCapability.fromJson(Map<String, dynamic> json) =>
      _$AssistanceCapabilityFromJson(json);

  Map<String, dynamic> toJson() => _$AssistanceCapabilityToJson(this);
}

@JsonSerializable()
class ProposalError {
  const ProposalError({required this.row, required this.message});

  final int row;
  final String message;

  factory ProposalError.fromJson(Map<String, dynamic> json) =>
      _$ProposalErrorFromJson(json);

  Map<String, dynamic> toJson() => _$ProposalErrorToJson(this);
}

@JsonSerializable(explicitToJson: true)
class QuestionProposal {
  const QuestionProposal({
    this.proposalId,
    this.reference = '',
    this.questions = const [],
    this.errors = const [],
  });

  final String? proposalId;
  final String reference;
  final List<QuestionModel> questions;
  final List<ProposalError> errors;

  bool get isAcceptable => proposalId != null;

  factory QuestionProposal.fromJson(Map<String, dynamic> json) =>
      _$QuestionProposalFromJson(json);

  Map<String, dynamic> toJson() => _$QuestionProposalToJson(this);
}

@JsonSerializable()
class GenerateThemeRequest {
  const GenerateThemeRequest({
    required this.theme,
    required this.count,
    required this.language,
    required this.difficulty,
  });

  final String theme;
  final int count;
  final String language;
  final QuizDifficulty difficulty;

  factory GenerateThemeRequest.fromJson(Map<String, dynamic> json) =>
      _$GenerateThemeRequestFromJson(json);

  Map<String, dynamic> toJson() => _$GenerateThemeRequestToJson(this);
}

@JsonSerializable()
class GenerateQuizRequest {
  const GenerateQuizRequest({
    required this.topic,
    required this.count,
    required this.questionType,
    required this.difficulty,
    required this.language,
  });

  final String topic;
  final int count;
  final AiQuestionTypeMode questionType;
  final QuizDifficulty difficulty;
  final String language;

  factory GenerateQuizRequest.fromJson(Map<String, dynamic> json) =>
      _$GenerateQuizRequestFromJson(json);

  Map<String, dynamic> toJson() => _$GenerateQuizRequestToJson(this);
}

@JsonSerializable(explicitToJson: true)
class ApproveProposalRequest {
  const ApproveProposalRequest({required this.quizId, required this.questions});

  final String quizId;
  final List<QuestionModel> questions;

  factory ApproveProposalRequest.fromJson(Map<String, dynamic> json) =>
      _$ApproveProposalRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ApproveProposalRequestToJson(this);
}
