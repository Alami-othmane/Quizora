import '../constants/enums.dart';

String formatActivityDate(String? submittedAt, String? startedAt) {
  final timestamp = submittedAt ?? startedAt;
  if (timestamp == null) return '';
  final date = DateTime.tryParse(timestamp)?.toLocal();
  if (date == null) return '';
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year} à ${twoDigits(date.hour)}:${twoDigits(date.minute)}';
}

String formatScoreLabel({
  required int? score,
  required int maxScore,
  required AttemptStatus status,
}) => score == null ? status.label : '$score / $maxScore · ${status.label}';

String formatMinuteSecond(int totalSeconds) =>
    '${totalSeconds ~/ 60}:${(totalSeconds % 60).toString().padLeft(2, '0')}';
