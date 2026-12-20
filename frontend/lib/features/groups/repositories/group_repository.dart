import 'dart:typed_data';

import '../../attempts/models/attempt_models.dart';
import '../models/group_models.dart';
import '../services/group_service.dart';

class GroupRepository {
  const GroupRepository(this._service);

  final GroupService _service;

  Future<List<StudyGroup>> fetchGroups() async {
    final rows = await _service.fetchGroups();
    return rows.map(StudyGroup.fromJson).toList();
  }

  Future<StudyGroup> createGroup(String name) async =>
      StudyGroup.fromJson(await _service.createGroup(name));

  Future<StudyGroup> addMember(String groupId, String email) async =>
      StudyGroup.fromJson(await _service.addMember(groupId, email));

  Future<StudyGroup> assignQuiz(String groupId, String quizId) async =>
      StudyGroup.fromJson(await _service.assignQuiz(groupId, quizId));

  Future<List<ReviewItem>> fetchResults(String groupId) async {
    final rows = await _service.fetchResults(groupId);
    return rows.map(ReviewItem.fromJson).toList();
  }

  Future<Uint8List> downloadResultsCsv(String groupId) =>
      _service.downloadResultsCsv(groupId);
}
