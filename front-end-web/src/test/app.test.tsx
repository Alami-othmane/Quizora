import { QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { createQueryClient } from '../core/api/queryClient';
import { apiClient } from '../core/api/client';
import { ApiError } from '../core/api/error';
import { AuthProvider } from '../core/auth/AuthContext';
import { AppRoutes } from '../core/router/routes';
import type { AttemptView, LiveRoom } from '../core/types/models';
import { ToastProvider } from '../core/ui/Toast';
import { AttemptPage } from '../features/attempts/AttemptPage';
import { LiveRoomPage } from '../features/live/LiveRoomPage';
import {
  type LiveSoundEffect,
  LiveSoundService,
} from '../features/live/liveSound';
import { StudioPage } from '../features/quizzes/StudioPage';

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(body === undefined ? null : JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

function renderWithRouter(initialEntries: string[]) {
  const queryClient = createQueryClient();
  return render(
    <QueryClientProvider client={queryClient}>
      <ToastProvider>
        <AuthProvider>
          <MemoryRouter initialEntries={initialEntries}>
            <AppRoutes />
          </MemoryRouter>
        </AuthProvider>
      </ToastProvider>
    </QueryClientProvider>,
  );
}

class FakeWebSocket {
  static instances: FakeWebSocket[] = [];
  url: string;
  sent: string[] = [];
  onopen: (() => void) | null = null;
  onmessage: ((event: MessageEvent<string>) => void) | null = null;
  onclose: ((event: CloseEvent) => void) | null = null;
  onerror: (() => void) | null = null;

  constructor(url: string) {
    this.url = url;
    FakeWebSocket.instances.push(this);
  }

  send(payload: string) {
    this.sent.push(payload);
  }

  close() {
    // No-op in test fake.
  }

  triggerOpen() {
    this.onopen?.();
  }

  emit(data: unknown) {
    this.onmessage?.(
      new MessageEvent('message', { data: JSON.stringify(data) }),
    );
  }
}

describe('Quizora Web App', () => {
  beforeEach(() => {
    window.localStorage.clear();
    apiClient.setToken(null);
    FakeWebSocket.instances = [];
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  it('apiClient parses Spring ProblemDetail errors and triggers unauthorized handler on 401', async () => {
    const onUnauthorized = vi.fn();
    apiClient.setToken('expired-token');
    apiClient.setUnauthorizedHandler(onUnauthorized);

    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValueOnce(
        jsonResponse({ detail: 'Session expirée.' }, 401),
      ),
    );

    await expect(apiClient.get('/profile')).rejects.toThrow(ApiError);
    expect(onUnauthorized).toHaveBeenCalledTimes(1);
    apiClient.setUnauthorizedHandler(null);
  });

  it('keeps unauthenticated users on WelcomePage and redirects protected routes to Auth', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue(jsonResponse([])),
    );

    renderWithRouter(['/dashboard']);
    expect(
      await screen.findByText(/Bon retour sur Quizora/i),
    ).toBeInTheDocument();
  });

  it('allows guests to browse public library and prompts login when starting a quiz', async () => {
    const fetchMock = vi.fn().mockImplementation((input: string) => {
      if (input.includes('/api/library')) {
        return Promise.resolve(
          jsonResponse([
            {
              id: 'quiz-pub-1',
              title: 'Introduction à React',
              description: 'Composants et hooks',
              subject: 'Informatique',
              difficulty: 'EASY',
              durationSeconds: 180,
              maxAttempts: 3,
              questionCount: 5,
            },
          ]),
        );
      }
      return Promise.resolve(jsonResponse([]));
    });
    vi.stubGlobal('fetch', fetchMock);

    renderWithRouter(['/library']);
    expect(await screen.findByText('Introduction à React')).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: /Se connecter pour jouer/i }),
    ).toBeInTheDocument();
  });

  it('allows Studio creator to delete own quiz with confirmation dialog', async () => {
    const user = userEvent.setup();
    window.localStorage.setItem('quizora_auth_token', 'creator-jwt');
    window.localStorage.setItem(
      'quizora_auth_profile',
      JSON.stringify({
        id: 'creator-1',
        name: 'Othmane',
        email: 'othmane@quizora.test',
        role: 'CREATOR',
      }),
    );

    let drafts = [
      {
        id: 'quiz-del-1',
        shareCode: 'CODE1234',
        published: true,
        content: {
          title: 'Quiz à supprimer',
          subject: 'Sciences',
          description: 'Test',
          difficulty: 'EASY',
          visibility: 'PUBLIC',
          durationSeconds: 120,
          maxAttempts: 3,
          questions: [
            {
              prompt: '2 + 2 ?',
              type: 'MCQ',
              points: 1,
              choices: ['3', '4'],
              correct: [1],
            },
          ],
        },
      },
    ];

    const deletedCalls: string[] = [];
    vi.stubGlobal(
      'fetch',
      vi.fn().mockImplementation((input: string, init?: RequestInit) => {
        if (input.endsWith('/api/profile')) {
          return Promise.resolve(
            jsonResponse({
              id: 'creator-1',
              name: 'Othmane',
              email: 'othmane@quizora.test',
              role: 'CREATOR',
            }),
          );
        }
        if (input.endsWith('/api/quizzes') && (!init?.method || init.method === 'GET')) {
          return Promise.resolve(jsonResponse(drafts));
        }
        if (input.endsWith('/api/reviews')) {
          return Promise.resolve(jsonResponse([]));
        }
        if (input.endsWith('/api/quizzes/quiz-del-1') && init?.method === 'DELETE') {
          deletedCalls.push('quiz-del-1');
          drafts = [];
          return Promise.resolve(new Response(null, { status: 204 }));
        }
        return Promise.resolve(jsonResponse([]));
      }),
    );

    const queryClient = createQueryClient();
    render(
      <QueryClientProvider client={queryClient}>
        <ToastProvider>
          <AuthProvider>
            <MemoryRouter initialEntries={['/studio']}>
              <Routes>
                <Route path="/studio" element={<StudioPage />} />
              </Routes>
            </MemoryRouter>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    expect(await screen.findByText('Quiz à supprimer')).toBeInTheDocument();
    await user.click(screen.getByLabelText('Supprimer Quiz à supprimer'));
    expect(await screen.findByText('Supprimer le quiz ?')).toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: 'Supprimer' }));

    await waitFor(() => expect(deletedCalls).toEqual(['quiz-del-1']));
    expect(screen.queryByText('Quiz à supprimer')).not.toBeInTheDocument();
  });

  it('LiveRoomPage advances question as host, plays sound effects, and supports mute toggle', async () => {
    const user = userEvent.setup();
    const played: LiveSoundEffect[] = [];
    const soundService = new LiveSoundService({
      silent: true,
      onPlay: (effect) => played.push(effect),
    });

    apiClient.setToken('host-jwt');
    window.localStorage.setItem('quizora_auth_token', 'host-jwt');
    window.localStorage.setItem(
      'quizora_auth_profile',
      JSON.stringify({
        id: 'host-1',
        name: 'Prof',
        email: 'prof@quizora.test',
        role: 'CREATOR',
      }),
    );

    const now = new Date();
    const initialRoom: LiveRoom = {
      id: 'room-42',
      hostId: 'host-1',
      code: 'ABCD1234',
      title: 'Défi en direct',
      state: 'ACTIVE',
      revision: 1,
      questionIndex: 0,
      totalQuestions: 2,
      questionSeconds: 30,
      serverTime: now.toISOString(),
      deadline: new Date(now.getTime() + 25_000).toISOString(),
      question: {
        prompt: 'Première question ?',
        choices: ['A', 'B'],
      },
      leaderboard: [
        { participantId: 'p1', name: 'Lina', rank: 1, score: 0 },
      ],
    };

    const nextRoom: LiveRoom = {
      ...initialRoom,
      revision: 2,
      questionIndex: 1,
      question: {
        prompt: 'Deuxième question ?',
        choices: ['Oui', 'Non'],
      },
    };

    vi.stubGlobal('WebSocket', FakeWebSocket);
    vi.stubGlobal(
      'fetch',
      vi.fn().mockImplementation((input: string, init?: RequestInit) => {
        if (input.endsWith('/api/profile')) {
          return Promise.resolve(
            jsonResponse({
              id: 'host-1',
              name: 'Prof',
              email: 'prof@quizora.test',
              role: 'CREATOR',
            }),
          );
        }
        if (input.endsWith('/api/live/room-42/next') && init?.method === 'POST') {
          return Promise.resolve(jsonResponse(nextRoom));
        }
        return Promise.resolve(jsonResponse(initialRoom));
      }),
    );

    const queryClient = createQueryClient();
    render(
      <QueryClientProvider client={queryClient}>
        <ToastProvider>
          <AuthProvider>
            <MemoryRouter
              initialEntries={[
                { pathname: '/live/room-42', state: { initial: initialRoom } },
              ]}
            >
              <Routes>
                <Route
                  path="/live/:id"
                  element={<LiveRoomPage soundServiceOverride={soundService} />}
                />
              </Routes>
            </MemoryRouter>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    expect(await screen.findByText('Première question ?')).toBeInTheDocument();
    expect(FakeWebSocket.instances.length).toBeGreaterThan(0);
    FakeWebSocket.instances[0].triggerOpen();
    expect(JSON.parse(FakeWebSocket.instances[0].sent[0])).toEqual({
      roomId: 'room-42',
      token: 'host-jwt',
    });

    await user.click(screen.getByRole('button', { name: 'Question suivante' }));
    expect(await screen.findByText('Deuxième question ?')).toBeInTheDocument();
    expect(played).toContain('questionStart');

    await user.click(screen.getByLabelText('Couper le son'));
    expect(screen.getByLabelText('Activer le son')).toBeInTheDocument();
    expect(soundService.isMuted()).toBe(true);
  });

  it('AttemptPage runs ACTIVE attempts and renders COMPLETED results when backend omits question.correct', async () => {
    const user = userEvent.setup();
    const now = new Date();
    const activeAttempt: AttemptView = {
      deadline: new Date(now.getTime() + 120_000).toISOString(),
      serverTime: now.toISOString(),
      result: {
        id: 'att-1',
        title: 'Quiz Réseau',
        status: 'ACTIVE',
        score: null,
        maxScore: 2,
        startedAt: now.toISOString(),
        submittedAt: null,
      },
      questions: [
        {
          index: 0,
          prompt: 'Quel port utilise HTTPS ?',
          type: 'MCQ',
          points: 2,
          choices: ['80', '443'],
        },
      ],
      answers: [],
    };

    const completedAttempt: AttemptView = {
      ...activeAttempt,
      result: {
        ...activeAttempt.result,
        status: 'COMPLETED',
        score: 2,
        submittedAt: now.toISOString(),
      },
      answers: [
        {
          index: 0,
          response: { choices: [1] },
          points: 2,
        },
      ],
    };

    vi.stubGlobal(
      'fetch',
      vi.fn().mockImplementation((input: string, init?: RequestInit) => {
        if (input.endsWith('/api/attempts/att-1/answers/0') && init?.method === 'PUT') {
          return Promise.resolve(jsonResponse(activeAttempt));
        }
        if (input.endsWith('/api/attempts/att-1/submit') && init?.method === 'POST') {
          return Promise.resolve(jsonResponse(completedAttempt));
        }
        return Promise.resolve(jsonResponse(activeAttempt));
      }),
    );

    const queryClient = createQueryClient();
    render(
      <QueryClientProvider client={queryClient}>
        <ToastProvider>
          <AuthProvider>
            <MemoryRouter
              initialEntries={[
                { pathname: '/attempts/att-1', state: { initial: activeAttempt } },
              ]}
            >
              <Routes>
                <Route path="/attempts/:id" element={<AttemptPage />} />
              </Routes>
            </MemoryRouter>
          </AuthProvider>
        </ToastProvider>
      </QueryClientProvider>,
    );

    // Must render interactive quiz runner for ACTIVE status.
    expect(await screen.findByText('Quel port utilise HTTPS ?')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: /443/i }));
    await user.click(screen.getByRole('button', { name: 'Soumettre' }));
    expect(
      await screen.findByText('Soumettre votre tentative ?'),
    ).toBeInTheDocument();
    const confirmButtons = screen.getAllByRole('button', { name: 'Soumettre' });
    await user.click(confirmButtons[confirmButtons.length - 1]);

    // After submit, COMPLETED view renders cleanly without crashing on omitted `correct`.
    expect(await screen.findByText('2 / 2 points')).toBeInTheDocument();
  });
});
