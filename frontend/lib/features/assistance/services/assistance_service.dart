import 'dart:typed_data';

import '../../../core/network/api_client.dart';

class AssistanceService {
  const AssistanceService(this._api);

  final ApiClient _api;

  Future<JsonMap> fetchCapability() => _api.get('/assistance');

  Future<Uint8List> downloadExcelTemplate() =>
      _api.download('/assistance/excel/template');

  Future<JsonMap> previewExcel({
    required Uint8List bytes,
    required String filename,
  }) => _api.upload(
    '/assistance/excel/preview',
    contents: bytes,
    filename: filename,
  );

  Future<JsonMap> generateFromTheme(JsonMap body) =>
      _api.post('/assistance/ai/theme', body);

  Future<JsonMap> generateQuiz(JsonMap body) =>
      _api.post('/assistance/ai/quiz', body);

  Future<JsonMap> generateFromPdf({
    required Uint8List bytes,
    required String filename,
    required Map<String, String> fields,
  }) => _api.upload(
    '/assistance/ai/pdf',
    contents: bytes,
    filename: filename,
    fields: fields,
  );

  Future<void> approveProposal(String proposalId, JsonMap body) =>
      _api.postVoid('/assistance/proposals/$proposalId/approve', body);
}
