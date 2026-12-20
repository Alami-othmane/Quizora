import 'package:json_annotation/json_annotation.dart';

part 'group_models.g.dart';

@JsonSerializable()
class GroupMember {
  const GroupMember({required this.name, required this.email});

  final String name;
  final String email;

  factory GroupMember.fromJson(Map<String, dynamic> json) =>
      _$GroupMemberFromJson(json);

  Map<String, dynamic> toJson() => _$GroupMemberToJson(this);
}

@JsonSerializable()
class GroupAssignment {
  const GroupAssignment({this.id, this.quizId, required this.title});

  final String? id;
  final String? quizId;
  final String title;

  factory GroupAssignment.fromJson(Map<String, dynamic> json) =>
      _$GroupAssignmentFromJson(json);

  Map<String, dynamic> toJson() => _$GroupAssignmentToJson(this);
}

@JsonSerializable(explicitToJson: true)
class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.name,
    this.members = const [],
    this.assignments = const [],
  });

  final String id;
  final String name;
  final List<GroupMember> members;
  final List<GroupAssignment> assignments;

  factory StudyGroup.fromJson(Map<String, dynamic> json) =>
      _$StudyGroupFromJson(json);

  Map<String, dynamic> toJson() => _$StudyGroupToJson(this);
}
