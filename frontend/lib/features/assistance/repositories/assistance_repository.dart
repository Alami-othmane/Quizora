import 'dart:typed_data';

import '../../../core/constants/enums.dart';
import '../../quizzes/models/quiz_models.dart';
import '../models/assistance_models.dart';
import '../services/assistance_service.dart';

class AssistanceRepository {
  const AssistanceRepository(this._service);

  final AssistanceService _service;

  Future<AssistanceCapability> fetchCapability() async =>
      AssistanceCapability.fromJson(await _service.fetchCapability());

  Future<Uint8List> downloadExcelTemplate() => _service.downloadExcelTemplate();

  Future<QuestionProposal> previewExcel({
    required Uint8List bytes,
    required String filename,
  }) async => QuestionProposal.fromJson(
    await _service.previewExcel(bytes: bytes, filename: filename),
  );

  Future<QuestionProposal> generateFromTheme({
    required String theme,
    required int count,
    required String language,
    required QuizDifficulty difficulty,
  }) async {
    final request = GenerateThemeRequest(
      theme: theme,
      count: count,
      language: language,
      difficulty: difficulty,
    );
    return QuestionProposal.fromJson(
      await _service.generateFromTheme(request.toJson()),
    );
  }

  Future<QuizContent> generateQuiz({
    required String topic,
    required int count,
    required AiQuestionTypeMode questionType,
    required QuizDifficulty difficulty,
    required String language,
  }) async {
    final request = GenerateQuizRequest(
      topic: topic,
      count: count,
      questionType: questionType,
      difficulty: difficulty,
      language: language,
    );
    return QuizContent.fromJson(await _service.generateQuiz(request.toJson()));
  }

  Future<QuestionProposal> generateFromPdf({
    required Uint8List bytes,
    required String filename,
    required int count,
    required String language,
    required QuizDifficulty difficulty,
  }) async => QuestionProposal.fromJson(
    await _service.generateFromPdf(
      bytes: bytes,
      filename: filename,
      fields: {
        'count': count.toString(),
        'language': language,
        'difficulty': difficulty.apiValue,
      },
    ),
  );

  Future<void> approveProposal({
    required String proposalId,
    required String quizId,
    required List<QuestionModel> questions,
  }) {
    final request = ApproveProposalRequest(
      quizId: quizId,
      questions: questions,
    );
    return _service.approveProposal(proposalId, request.toJson());
  }
}
