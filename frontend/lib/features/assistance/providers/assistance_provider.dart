import 'package:flutter/foundation.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/network/api_error.dart';
import '../../quizzes/models/quiz_models.dart';
import '../models/assistance_models.dart';
import '../repositories/assistance_repository.dart';

class AssistanceProvider extends ChangeNotifier {
  AssistanceProvider(this._repository);

  final AssistanceRepository _repository;

  AssistanceCapability? _capability;
  bool _capabilityLoading = false;
  String? _capabilityError;

  QuestionProposal? _proposal;
  List<QuestionModel> _questions = [];
  bool _isBusy = false;

  int _count = 3;
  String _language = 'fr';
  QuizDifficulty _difficulty = QuizDifficulty.medium;

  AssistanceCapability? get capability => _capability;
  bool get capabilityLoading => _capabilityLoading;
  String? get capabilityError => _capabilityError;
  QuestionProposal? get proposal => _proposal;
  List<QuestionModel> get questions => List.unmodifiable(_questions);
  bool get isBusy => _isBusy;
  int get count => _count;
  String get language => _language;
  QuizDifficulty get difficulty => _difficulty;

  Future<void> loadCapability() async {
    _capabilityLoading = true;
    _capabilityError = null;
    notifyListeners();
    try {
      _capability = await _repository.fetchCapability();
    } catch (failure) {
      _capabilityError = failure.toString();
    } finally {
      _capabilityLoading = false;
      notifyListeners();
    }
  }

  void setCount(int value) {
    _count = value;
    notifyListeners();
  }

  void setLanguage(String value) {
    _language = value;
    notifyListeners();
  }

  void setDifficulty(QuizDifficulty value) {
    _difficulty = value;
    notifyListeners();
  }

  Future<Uint8List> downloadTemplate() => _repository.downloadExcelTemplate();

  Future<void> previewExcel({
    required Uint8List bytes,
    required String filename,
    required int byteLength,
  }) async {
    if (byteLength > ApiConstants.maxUploadBytes) {
      throw const ApiError('Le fichier doit peser au plus 5 Mio.');
    }
    await _runProposal(
      () => _repository.previewExcel(bytes: bytes, filename: filename),
    );
  }

  Future<void> generateFromPdf({
    required Uint8List bytes,
    required String filename,
    required int byteLength,
  }) async {
    if (byteLength > ApiConstants.maxUploadBytes) {
      throw const ApiError('Le fichier doit peser au plus 5 Mio.');
    }
    await _runProposal(
      () => _repository.generateFromPdf(
        bytes: bytes,
        filename: filename,
        count: _count,
        language: _language,
        difficulty: _difficulty,
      ),
    );
  }

  Future<void> generateFromTheme(String theme) => _runProposal(
    () => _repository.generateFromTheme(
      theme: theme,
      count: _count,
      language: _language,
      difficulty: _difficulty,
    ),
  );

  void updateQuestion(int index, QuestionModel question) {
    _questions[index] = question;
    notifyListeners();
  }

  void removeQuestion(int index) {
    _questions.removeAt(index);
    notifyListeners();
  }

  Future<void> approveProposal(String quizId) async {
    final id = _proposal?.proposalId;
    if (_isBusy || id == null || _questions.isEmpty) return;
    _isBusy = true;
    notifyListeners();
    try {
      await _repository.approveProposal(
        proposalId: id,
        quizId: quizId,
        questions: _questions,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _runProposal(Future<QuestionProposal> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    notifyListeners();
    try {
      final result = await action();
      _proposal = result;
      _questions = result.questions.toList();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
