import { apiClient } from '../../core/api/client';
import type { ReviewItem, StudyGroup } from '../../core/types/models';

export const groupApi = {
  fetchGroups(): Promise<StudyGroup[]> {
    return apiClient.get<StudyGroup[]>('/groups');
  },

  createGroup(name: string): Promise<StudyGroup> {
    return apiClient.post<StudyGroup>('/groups', { name });
  },

  addMember(groupId: string, email: string): Promise<StudyGroup> {
    return apiClient.post<StudyGroup>(`/groups/${groupId}/members`, { email });
  },

  assignQuiz(groupId: string, quizId: string): Promise<StudyGroup> {
    return apiClient.post<StudyGroup>(`/groups/${groupId}/assignments`, {
      quizId,
    });
  },

  fetchResults(groupId: string): Promise<ReviewItem[]> {
    return apiClient.get<ReviewItem[]>(`/groups/${groupId}/results`);
  },

  downloadResultsCsv(groupId: string): Promise<Blob> {
    return apiClient.download(`/groups/${groupId}/results.csv`);
  },
};
