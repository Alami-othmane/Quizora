import { apiClient } from '../../core/api/client';
import type {
  QuizContent,
  QuizDifficulty,
  QuizDraft,
  QuizSummary,
} from '../../core/types/models';

export const quizApi = {
  fetchLibrary(params: {
    q?: string;
    subject?: string;
    difficulty?: QuizDifficulty | '';
    popular?: boolean;
    page?: number;
  }): Promise<QuizSummary[]> {
    const query = new URLSearchParams();
    if (params.q) query.set('q', params.q);
    if (params.subject) query.set('subject', params.subject);
    if (params.difficulty) query.set('difficulty', params.difficulty);
    query.set('popular', String(Boolean(params.popular)));
    query.set('page', String(params.page ?? 0));
    return apiClient.get<QuizSummary[]>(`/library?${query.toString()}`);
  },

  fetchPopular(): Promise<QuizSummary[]> {
    return apiClient.get<QuizSummary[]>('/library?popular=true');
  },

  fetchShared(code: string): Promise<QuizSummary> {
    return apiClient.get<QuizSummary>(
      `/library/share/${encodeURIComponent(code.trim())}`,
    );
  },

  fetchDrafts(): Promise<QuizDraft[]> {
    return apiClient.get<QuizDraft[]>('/quizzes');
  },

  createDraft(content: QuizContent): Promise<QuizDraft> {
    return apiClient.post<QuizDraft>('/quizzes', content);
  },

  updateDraft(id: string, content: QuizContent): Promise<QuizDraft> {
    return apiClient.put<QuizDraft>(`/quizzes/${id}`, content);
  },

  publishQuiz(id: string): Promise<QuizDraft> {
    return apiClient.post<QuizDraft>(`/quizzes/${id}/publication`);
  },

  unpublishQuiz(id: string): Promise<QuizDraft> {
    return apiClient.delete<QuizDraft>(`/quizzes/${id}/publication`);
  },

  deleteQuiz(id: string): Promise<void> {
    return apiClient.delete<void>(`/quizzes/${id}`);
  },
};
