import 'package:json_annotation/json_annotation.dart';

enum UserRole {
  @JsonValue('PARTICIPANT')
  participant,
  @JsonValue('CREATOR')
  creator,
  @JsonValue('TEACHER')
  teacher;

  String get label => switch (this) {
    UserRole.participant => 'Participant',
    UserRole.creator => 'Créateur',
    UserRole.teacher => 'Enseignant',
  };

  bool get canAuthor => this == UserRole.creator || this == UserRole.teacher;
  bool get isTeacher => this == UserRole.teacher;
}

enum QuizDifficulty {
  @JsonValue('EASY')
  easy,
  @JsonValue('MEDIUM')
  medium,
  @JsonValue('HARD')
  hard;

  String get label => switch (this) {
    QuizDifficulty.easy => 'Facile',
    QuizDifficulty.medium => 'Intermédiaire',
    QuizDifficulty.hard => 'Difficile',
  };

  String get apiValue => switch (this) {
    QuizDifficulty.easy => 'EASY',
    QuizDifficulty.medium => 'MEDIUM',
    QuizDifficulty.hard => 'HARD',
  };
}

enum QuizVisibility {
  @JsonValue('PUBLIC')
  public,
  @JsonValue('PRIVATE')
  private;

  String get label => switch (this) {
    QuizVisibility.public => 'Public',
    QuizVisibility.private => 'Privé',
  };
}

enum QuestionType {
  @JsonValue('MCQ')
  mcq,
  @JsonValue('OPEN')
  open;

  String get label => switch (this) {
    QuestionType.mcq => 'QCM',
    QuestionType.open => 'Question ouverte',
  };

  String get badgeLabel => switch (this) {
    QuestionType.mcq => 'QCM',
    QuestionType.open => 'Réponse ouverte',
  };

  String get attemptLabel => switch (this) {
    QuestionType.mcq => 'Choix multiples',
    QuestionType.open => 'Réponse ouverte',
  };
}

enum AiQuestionTypeMode {
  @JsonValue('MCQ')
  mcq,
  @JsonValue('OPEN')
  open,
  @JsonValue('MIXED')
  mixed;

  String get label => switch (this) {
    AiQuestionTypeMode.mcq => 'QCM uniquement',
    AiQuestionTypeMode.open => 'Questions ouvertes',
    AiQuestionTypeMode.mixed => 'Mixte (QCM + ouvertes)',
  };

  String get description => switch (this) {
    AiQuestionTypeMode.mcq =>
      'Questions à choix multiples avec correction automatique',
    AiQuestionTypeMode.open => 'Réponses rédigées à corriger manuellement',
    AiQuestionTypeMode.mixed => 'Combine choix multiples et réponses libres',
  };
}

enum AttemptStatus {
  @JsonValue('ACTIVE')
  active,
  @JsonValue('PENDING_REVIEW')
  pendingReview,
  @JsonValue('COMPLETED')
  completed;

  String get label => switch (this) {
    AttemptStatus.active => 'En cours',
    AttemptStatus.pendingReview => 'Correction en attente',
    AttemptStatus.completed => 'Terminé',
  };
}

enum LiveRoomState {
  @JsonValue('LOBBY')
  lobby,
  @JsonValue('ACTIVE')
  active,
  @JsonValue('REVEAL')
  reveal,
  @JsonValue('FINISHED')
  finished,
  @JsonValue('CANCELLED')
  cancelled;

  String get label => switch (this) {
    LiveRoomState.lobby => 'Salle d’attente',
    LiveRoomState.active => 'En cours',
    LiveRoomState.reveal => 'Classement',
    LiveRoomState.finished => 'Résultats finaux',
    LiveRoomState.cancelled => 'Annulé',
  };

  bool get isClosed =>
      this == LiveRoomState.finished || this == LiveRoomState.cancelled;
}

enum RoomConnectionStatus {
  connecting,
  synchronized,
  reconnecting,
  denied;

  String get label => switch (this) {
    RoomConnectionStatus.connecting => 'Connexion au salon…',
    RoomConnectionStatus.synchronized => 'Synchronisé',
    RoomConnectionStatus.reconnecting => 'Connexion perdue. Reconnexion…',
    RoomConnectionStatus.denied => 'Accès au salon refusé',
  };
}
