import { apiClient } from '../../core/api/client';
import type {
  AssistanceCapability,
  GenerateQuizRequest,
  GenerateThemeRequest,
  QuestionModel,
  QuestionProposal,
  QuizContent,
  QuizDifficulty,
  QuizDraft,
} from '../../core/types/models';

export const assistanceApi = {
  fetchStatus(): Promise<AssistanceCapability> {
    return apiClient.get<AssistanceCapability>('/assistance');
  },

  downloadExcelTemplate(): Promise<Blob> {
    return apiClient.download('/assistance/excel/template');
  },

  previewExcel(file: File): Promise<QuestionProposal> {
    return apiClient.upload<QuestionProposal>(
      '/assistance/excel/preview',
      file,
    );
  },

  generateFromTheme(input: GenerateThemeRequest): Promise<QuestionProposal> {
    return apiClient.post<QuestionProposal>('/assistance/ai/theme', input);
  },

  generateQuiz(input: GenerateQuizRequest): Promise<QuizContent> {
    return apiClient.post<QuizContent>('/assistance/ai/quiz', input);
  },

  generateFromPdf(
    file: File,
    params: { count: number; difficulty: QuizDifficulty; language: string },
  ): Promise<QuestionProposal> {
    return apiClient.upload<QuestionProposal>('/assistance/ai/pdf', file, {
      count: String(params.count),
      difficulty: params.difficulty,
      language: params.language,
    });
  },

  approveProposal(
    proposalId: string,
    payload: { quizId: string; questions: QuestionModel[] },
  ): Promise<QuizDraft> {
    return apiClient.post<QuizDraft>(
      `/assistance/proposals/${proposalId}/approve`,
      payload,
    );
  },
};
