export type UserRole = 'PARTICIPANT' | 'CREATOR' | 'TEACHER';

export type QuizDifficulty = 'EASY' | 'MEDIUM' | 'HARD';

export type QuizVisibility = 'PUBLIC' | 'PRIVATE';

export type QuestionType = 'MCQ' | 'OPEN';

export type AiQuestionTypeMode = 'MCQ' | 'OPEN' | 'MIXED';

export type AttemptStatus = 'ACTIVE' | 'PENDING_REVIEW' | 'COMPLETED';

export type LiveRoomState =
  | 'LOBBY'
  | 'ACTIVE'
  | 'REVEAL'
  | 'FINISHED'
  | 'CANCELLED';

export type RoomConnectionStatus =
  | 'connecting'
  | 'synchronized'
  | 'reconnecting'
  | 'denied';

export interface UserProfile {
  id: string;
  name: string;
  email?: string | null;
  role: UserRole;
}

export interface AuthSession {
  token: string;
  profile: UserProfile;
}

export interface LoginRequest {
  email: string;
  password: string;
}

export interface RegisterRequest {
  email: string;
  password: string;
  name: string;
  role: 'PARTICIPANT' | 'CREATOR';
}

export interface QuestionModel {
  index?: number;
  prompt: string;
  type: QuestionType;
  points: number;
  choices: string[];
  correct?: number[];
}

export interface QuizSummary {
  id: string;
  title: string;
  description: string;
  subject: string;
  difficulty: QuizDifficulty;
  durationSeconds: number;
  maxAttempts: number;
  questionCount: number;
}

export interface QuizContent {
  title: string;
  subject: string;
  description: string;
  difficulty: QuizDifficulty;
  visibility: QuizVisibility;
  durationSeconds: number;
  maxAttempts: number;
  questions: QuestionModel[];
}

export interface QuizDraft {
  id: string;
  published: boolean;
  shareCode?: string | null;
  content: QuizContent;
}

export interface AssignmentItem {
  id: string;
  quizId: string;
  title: string;
}

export interface AttemptResult {
  id: string;
  title: string;
  status: AttemptStatus;
  score?: number | null;
  maxScore: number;
  startedAt?: string | null;
  submittedAt?: string | null;
}

export interface AttemptResponse {
  choices: number[];
  text?: string | null;
}

export interface AttemptAnswer {
  index: number;
  response: AttemptResponse;
  points?: number | null;
  feedback?: string | null;
}

export interface AttemptView {
  deadline: string;
  serverTime: string;
  result: AttemptResult;
  questions: QuestionModel[];
  answers: AttemptAnswer[];
}

export interface ReviewItem {
  participant: string;
  result: AttemptResult;
}

export interface GroupMember {
  name: string;
  email: string;
}

export interface GroupAssignment {
  id?: string | null;
  quizId?: string | null;
  title: string;
}

export interface StudyGroup {
  id: string;
  name: string;
  members: GroupMember[];
  assignments: GroupAssignment[];
}

export interface LiveLeaderboardEntry {
  participantId: string;
  name: string;
  rank: number;
  score: number;
  lastPoints?: number | null;
}

export interface LiveQuestion {
  prompt: string;
  choices: string[];
}

export interface LiveRoomSummary {
  id: string;
  code: string;
  title: string;
  state: LiveRoomState;
}

export interface LiveRoom {
  id: string;
  hostId: string;
  code: string;
  title: string;
  state: LiveRoomState;
  revision: number;
  questionIndex?: number | null;
  totalQuestions?: number | null;
  questionSeconds?: number | null;
  deadline?: string | null;
  serverTime?: string | null;
  question?: LiveQuestion | null;
  leaderboard: LiveLeaderboardEntry[];
}

export interface AssistanceCapability {
  aiEnabled: boolean;
}

export interface ProposalError {
  row: number;
  message: string;
}

export interface QuestionProposal {
  proposalId?: string | null;
  reference: string;
  questions: QuestionModel[];
  errors: ProposalError[];
}

export interface GenerateQuizRequest {
  topic: string;
  count: number;
  questionType: AiQuestionTypeMode;
  difficulty: QuizDifficulty;
  language: string;
}

export interface GenerateThemeRequest {
  theme: string;
  count: number;
  language: string;
  difficulty: QuizDifficulty;
}
