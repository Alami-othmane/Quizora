import { apiClient } from '../../core/api/client';
import type {
  AssignmentItem,
  AttemptResponse,
  AttemptResult,
  AttemptView,
  ReviewItem,
} from '../../core/types/models';

export const attemptApi = {
  startAttempt(
    quizId: string,
    payload: { code?: string; assignmentId?: string } = {},
  ): Promise<AttemptView> {
    const body: Record<string, string> = {};
    if (payload.code) body.code = payload.code;
    if (payload.assignmentId) body.assignmentId = payload.assignmentId;
    return apiClient.post<AttemptView>(`/quizzes/${quizId}/attempts`, body);
  },

  fetchHistory(): Promise<AttemptResult[]> {
    return apiClient.get<AttemptResult[]>('/attempts');
  },

  fetchAttempt(id: string): Promise<AttemptView> {
    return apiClient.get<AttemptView>(`/attempts/${id}`);
  },

  saveAnswer(
    attemptId: string,
    questionIndex: number,
    response: AttemptResponse,
  ): Promise<AttemptView> {
    const body: Record<string, unknown> = { choices: response.choices };
    if (response.text !== undefined && response.text !== null) {
      body.text = response.text;
    }
    return apiClient.put<AttemptView>(
      `/attempts/${attemptId}/answers/${questionIndex}`,
      body,
    );
  },

  submitAttempt(attemptId: string): Promise<AttemptView> {
    return apiClient.post<AttemptView>(`/attempts/${attemptId}/submit`);
  },

  fetchAssignments(): Promise<AssignmentItem[]> {
    return apiClient.get<AssignmentItem[]>('/assignments');
  },

  fetchPendingReviews(): Promise<ReviewItem[]> {
    return apiClient.get<ReviewItem[]>('/reviews');
  },

  fetchReview(attemptId: string): Promise<AttemptView> {
    return apiClient.get<AttemptView>(`/reviews/${attemptId}`);
  },

  gradeAnswer(
    attemptId: string,
    questionIndex: number,
    payload: { points: number; feedback: string },
  ): Promise<AttemptView> {
    return apiClient.put<AttemptView>(
      `/reviews/${attemptId}/${questionIndex}`,
      payload,
    );
  },
};
