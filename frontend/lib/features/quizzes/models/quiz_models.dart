import 'package:json_annotation/json_annotation.dart';

import '../../../core/constants/enums.dart';

part 'quiz_models.g.dart';

@JsonSerializable()
class QuestionModel {
  const QuestionModel({
    this.index,
    this.prompt = '',
    this.type = QuestionType.mcq,
    this.points = 1,
    this.choices = const [],
    this.correct = const [],
  });

  @JsonKey(includeIfNull: false)
  final int? index;
  final String prompt;
  final QuestionType type;
  final int points;
  final List<String> choices;
  final List<int> correct;

  factory QuestionModel.fromJson(Map<String, dynamic> json) =>
      _$QuestionModelFromJson(json);

  Map<String, dynamic> toJson() => _$QuestionModelToJson(this);
}

@JsonSerializable()
class QuizSummary {
  const QuizSummary({
    required this.id,
    required this.title,
    this.description = '',
    required this.subject,
    this.difficulty = QuizDifficulty.easy,
    required this.durationSeconds,
    required this.maxAttempts,
    required this.questionCount,
  });

  final String id;
  final String title;
  final String description;
  final String subject;
  final QuizDifficulty difficulty;
  final int durationSeconds;
  final int maxAttempts;
  final int questionCount;

  factory QuizSummary.fromJson(Map<String, dynamic> json) =>
      _$QuizSummaryFromJson(json);

  Map<String, dynamic> toJson() => _$QuizSummaryToJson(this);
}

@JsonSerializable(explicitToJson: true)
class QuizContent {
  const QuizContent({
    this.title = '',
    this.subject = '',
    this.description = '',
    this.difficulty = QuizDifficulty.easy,
    this.visibility = QuizVisibility.public,
    this.durationSeconds = 120,
    this.maxAttempts = 3,
    this.questions = const [],
  });

  final String title;
  final String subject;
  final String description;
  final QuizDifficulty difficulty;
  final QuizVisibility visibility;
  final int durationSeconds;
  final int maxAttempts;
  final List<QuestionModel> questions;

  factory QuizContent.fromJson(Map<String, dynamic> json) =>
      _$QuizContentFromJson(json);

  Map<String, dynamic> toJson() => _$QuizContentToJson(this);
}

@JsonSerializable(explicitToJson: true)
class QuizDraft {
  const QuizDraft({
    required this.id,
    this.published = false,
    this.shareCode,
    required this.content,
  });

  final String id;
  final bool published;
  final String? shareCode;
  final QuizContent content;

  factory QuizDraft.fromJson(Map<String, dynamic> json) =>
      _$QuizDraftFromJson(json);

  Map<String, dynamic> toJson() => _$QuizDraftToJson(this);
}
