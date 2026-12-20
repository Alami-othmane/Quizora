import { apiClient } from '../../core/api/client';
import type { LiveRoom, LiveRoomSummary } from '../../core/types/models';

export const liveApi = {
  fetchRooms(): Promise<LiveRoomSummary[]> {
    return apiClient.get<LiveRoomSummary[]>('/live');
  },

  fetchRoom(id: string): Promise<LiveRoom> {
    return apiClient.get<LiveRoom>(`/live/${id}`);
  },

  createRoom(payload: {
    quizId: string;
    questionSeconds: number;
  }): Promise<LiveRoom> {
    return apiClient.post<LiveRoom>('/live', payload);
  },

  joinRoom(code: string): Promise<LiveRoom> {
    return apiClient.post<LiveRoom>('/live/join', { code: code.trim() });
  },

  advanceRoom(id: string): Promise<LiveRoom> {
    return apiClient.post<LiveRoom>(`/live/${id}/next`);
  },

  cancelRoom(id: string): Promise<LiveRoom> {
    return apiClient.post<LiveRoom>(`/live/${id}/cancel`);
  },

  submitAnswer(
    roomId: string,
    payload: { questionIndex: number; choices: number[] },
  ): Promise<void> {
    return apiClient.post<void>(`/live/${roomId}/answers`, payload);
  },
};
