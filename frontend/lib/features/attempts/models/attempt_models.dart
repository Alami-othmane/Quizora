import 'package:json_annotation/json_annotation.dart';

import '../../../core/constants/enums.dart';
import '../../quizzes/models/quiz_models.dart';

part 'attempt_models.g.dart';

@JsonSerializable()
class AssignmentItem {
  const AssignmentItem({
    required this.id,
    required this.quizId,
    required this.title,
  });

  final String id;
  final String quizId;
  final String title;

  factory AssignmentItem.fromJson(Map<String, dynamic> json) =>
      _$AssignmentItemFromJson(json);

  Map<String, dynamic> toJson() => _$AssignmentItemToJson(this);
}

@JsonSerializable()
class AttemptResult {
  const AttemptResult({
    required this.id,
    required this.title,
    required this.status,
    this.score,
    required this.maxScore,
    this.startedAt,
    this.submittedAt,
  });

  final String id;
  final String title;
  final AttemptStatus status;
  final int? score;
  final int maxScore;
  final String? startedAt;
  final String? submittedAt;

  factory AttemptResult.fromJson(Map<String, dynamic> json) =>
      _$AttemptResultFromJson(json);

  Map<String, dynamic> toJson() => _$AttemptResultToJson(this);
}

@JsonSerializable()
class AttemptResponse {
  const AttemptResponse({this.choices = const [], this.text});

  final List<int> choices;

  @JsonKey(includeIfNull: false)
  final String? text;

  factory AttemptResponse.fromJson(Map<String, dynamic> json) =>
      _$AttemptResponseFromJson(json);

  Map<String, dynamic> toJson() => _$AttemptResponseToJson(this);
}

@JsonSerializable(explicitToJson: true)
class AttemptAnswer {
  const AttemptAnswer({
    required this.index,
    required this.response,
    this.points,
    this.feedback,
  });

  final int index;
  final AttemptResponse response;
  final int? points;
  final String? feedback;

  factory AttemptAnswer.fromJson(Map<String, dynamic> json) =>
      _$AttemptAnswerFromJson(json);

  Map<String, dynamic> toJson() => _$AttemptAnswerToJson(this);
}

@JsonSerializable(explicitToJson: true)
class AttemptView {
  const AttemptView({
    required this.deadline,
    required this.serverTime,
    required this.result,
    this.questions = const [],
    this.answers = const [],
  });

  final String deadline;
  final String serverTime;
  final AttemptResult result;
  final List<QuestionModel> questions;
  final List<AttemptAnswer> answers;

  factory AttemptView.fromJson(Map<String, dynamic> json) =>
      _$AttemptViewFromJson(json);

  Map<String, dynamic> toJson() => _$AttemptViewToJson(this);
}

@JsonSerializable(explicitToJson: true)
class ReviewItem {
  const ReviewItem({required this.participant, required this.result});

  final String participant;
  final AttemptResult result;

  factory ReviewItem.fromJson(Map<String, dynamic> json) =>
      _$ReviewItemFromJson(json);

  Map<String, dynamic> toJson() => _$ReviewItemToJson(this);
}

@JsonSerializable()
class StartAttemptRequest {
  const StartAttemptRequest({this.code, this.assignmentId});

  @JsonKey(includeIfNull: false)
  final String? code;

  @JsonKey(includeIfNull: false)
  final String? assignmentId;

  factory StartAttemptRequest.fromJson(Map<String, dynamic> json) =>
      _$StartAttemptRequestFromJson(json);

  Map<String, dynamic> toJson() => _$StartAttemptRequestToJson(this);
}

@JsonSerializable()
class GradeAnswerRequest {
  const GradeAnswerRequest({required this.points, required this.feedback});

  final int points;
  final String feedback;

  factory GradeAnswerRequest.fromJson(Map<String, dynamic> json) =>
      _$GradeAnswerRequestFromJson(json);

  Map<String, dynamic> toJson() => _$GradeAnswerRequestToJson(this);
}
