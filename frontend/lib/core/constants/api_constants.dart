class ApiConstants {
  const ApiConstants._();

  static const defaultMobileOrigin =
      'https://quizora-backend-zlw7.onrender.com';
  static const standardTimeout = Duration(seconds: 15);
  static const aiTimeout = Duration(seconds: 65);
  static const maxUploadBytes = 5 * 1024 * 1024;
  static const libraryPageSize = 30;
  static const excelMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static const demoEmails = {
    'enseignant@demo.quizora.test',
    'participant@demo.quizora.test',
  };
}
