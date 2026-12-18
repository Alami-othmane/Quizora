import 'dart:typed_data';

import '../../../core/network/api_client.dart';

class GroupService {
  const GroupService(this._api);

  final ApiClient _api;

  Future<List<JsonMap>> fetchGroups() => _api.getList('/groups');

  Future<JsonMap> createGroup(String name) =>
      _api.post('/groups', {'name': name});

  Future<JsonMap> addMember(String groupId, String email) =>
      _api.post('/groups/$groupId/members', {'email': email});

  Future<JsonMap> assignQuiz(String groupId, String quizId) =>
      _api.post('/groups/$groupId/assignments', {'quizId': quizId});

  Future<List<JsonMap>> fetchResults(String groupId) =>
      _api.getList('/groups/$groupId/results');

  Future<Uint8List> downloadResultsCsv(String groupId) =>
      _api.download('/groups/$groupId/results.csv');
}
