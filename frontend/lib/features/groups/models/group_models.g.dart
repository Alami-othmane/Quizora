// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'group_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GroupMember _$GroupMemberFromJson(Map<String, dynamic> json) =>
    GroupMember(name: json['name'] as String, email: json['email'] as String);

Map<String, dynamic> _$GroupMemberToJson(GroupMember instance) =>
    <String, dynamic>{'name': instance.name, 'email': instance.email};

GroupAssignment _$GroupAssignmentFromJson(Map<String, dynamic> json) =>
    GroupAssignment(
      id: json['id'] as String?,
      quizId: json['quizId'] as String?,
      title: json['title'] as String,
    );

Map<String, dynamic> _$GroupAssignmentToJson(GroupAssignment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'quizId': instance.quizId,
      'title': instance.title,
    };

StudyGroup _$StudyGroupFromJson(Map<String, dynamic> json) => StudyGroup(
  id: json['id'] as String,
  name: json['name'] as String,
  members:
      (json['members'] as List<dynamic>?)
          ?.map((e) => GroupMember.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  assignments:
      (json['assignments'] as List<dynamic>?)
          ?.map((e) => GroupAssignment.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$StudyGroupToJson(StudyGroup instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'members': instance.members.map((e) => e.toJson()).toList(),
      'assignments': instance.assignments.map((e) => e.toJson()).toList(),
    };
