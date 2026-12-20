import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  ArrowRight,
  BookOpen,
  CheckCircle2,
  ClipboardList,
  Clock,
  PencilRuler,
  Plus,
  Radio,
  Sparkles,
  Trophy,
  Users,
} from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { useAuth } from '../../core/auth/AuthContext';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { MetricCard, Panel, SectionHeader } from '../../core/ui/Card';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  RefreshButton,
} from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import {
  ATTEMPT_STATUS_LABELS,
  DIFFICULTY_LABELS,
  formatDuration,
  LIVE_STATE_LABELS,
  ROLE_LABELS,
} from '../../core/utils/formatters';
import { attemptApi } from '../attempts/attemptApi';
import { liveApi } from '../live/liveApi';
import { CreateQuizModal } from '../quizzes/CreateQuizModal';
import { quizApi } from '../quizzes/quizApi';

export function DashboardPage() {
  const { profile, canAuthor, isTeacher } = useAuth();
  const navigate = useNavigate();
  const { notify } = useToast();

  const [createModalOpen, setCreateModalOpen] = useState(false);
  const [startingQuizId, setStartingQuizId] = useState<string | null>(null);

  const dashboardQuery = useQuery({
    queryKey: ['dashboard', profile?.id, profile?.role],
    queryFn: async () => {
      const [attempts, assignments, rooms, popular, drafts, reviews] =
        await Promise.all([
          attemptApi.fetchHistory(),
          attemptApi.fetchAssignments(),
          liveApi.fetchRooms(),
          quizApi.fetchPopular(),
          canAuthor ? quizApi.fetchDrafts() : Promise.resolve([]),
          canAuthor ? attemptApi.fetchPendingReviews() : Promise.resolve([]),
        ]);
      return { attempts, assignments, rooms, popular, drafts, reviews };
    },
  });

  const handleStartQuiz = async (quizId: string, assignmentId?: string) => {
    setStartingQuizId(quizId);
    try {
      const view = await attemptApi.startAttempt(quizId, { assignmentId });
      navigate(`/attempts/${view.result.id}`, { state: { initial: view } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setStartingQuizId(null);
    }
  };

  const data = dashboardQuery.data;
  const completedAttempts =
    data?.attempts.filter((a) => a.status === 'COMPLETED') ?? [];
  const averagePercent =
    completedAttempts.length > 0
      ? Math.round(
          completedAttempts.reduce(
            (sum, item) =>
              sum +
              (item.maxScore > 0
                ? ((item.score ?? 0) / item.maxScore) * 100
                : 0),
            0,
          ) / completedAttempts.length,
        )
      : null;

  return (
    <div className="space-y-6">
      {/* Greeting Banner */}
      <div className="flex flex-col justify-between gap-4 rounded-3xl bg-navy p-6 text-white sm:flex-row sm:items-center">
        <div>
          <Badge tone="teal" className="bg-teal/20 text-teal-border border-teal-border/30">
            {profile ? ROLE_LABELS[profile.role] : ''}
          </Badge>
          <h1 className="mt-2.5 text-2xl font-extrabold tracking-tight sm:text-3xl">
            Bonjour, {profile?.name}
          </h1>
          <p className="mt-1 text-sm text-navy-muted">
            {canAuthor
              ? 'Créez des quiz, suivez les corrections et lancez des compétitions en direct.'
              : 'Rejoignez un salon en direct, explorez la bibliothèque ou reprenez vos quiz.'}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2.5">
          <RefreshButton
            onClick={() => void dashboardQuery.refetch()}
            isRefreshing={dashboardQuery.isFetching}
          />
          {canAuthor ? (
            <Button
              icon={<Plus className="h-4 w-4" />}
              onClick={() => setCreateModalOpen(true)}
            >
              Nouveau quiz
            </Button>
          ) : (
            <Button
              icon={<Radio className="h-4 w-4" />}
              onClick={() => navigate('/live')}
            >
              Rejoindre un salon
            </Button>
          )}
        </div>
      </div>

      {/* Quick Actions */}
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <button
          type="button"
          onClick={() => navigate('/live')}
          className="flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
        >
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-soft text-teal-dark">
            <Radio className="h-5 w-5" />
          </span>
          <span className="min-w-0">
            <span className="block text-sm font-bold text-navy">
              Compétition en direct
            </span>
            <span className="block truncate text-xs text-slate">
              Entrer un code ou voir vos salons
            </span>
          </span>
        </button>

        <button
          type="button"
          onClick={() => navigate('/library')}
          className="flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
        >
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-surface-subtle text-navy">
            <BookOpen className="h-5 w-5" />
          </span>
          <span className="min-w-0">
            <span className="block text-sm font-bold text-navy">
              Explorer les quiz
            </span>
            <span className="block truncate text-xs text-slate">
              Catalogue public & liens partagés
            </span>
          </span>
        </button>

        {canAuthor ? (
          <button
            type="button"
            onClick={() => setCreateModalOpen(true)}
            className="flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
          >
            <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-soft text-teal-dark">
              <Sparkles className="h-5 w-5" />
            </span>
            <span className="min-w-0">
              <span className="block text-sm font-bold text-navy">
                Créer ou générer par IA
              </span>
              <span className="block truncate text-xs text-slate">
                Éditeur manuel ou générateur IA
              </span>
            </span>
          </button>
        ) : (
          <button
            type="button"
            onClick={() => navigate('/activity')}
            className="flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
          >
            <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-success-soft text-success">
              <Trophy className="h-5 w-5" />
            </span>
            <span className="min-w-0">
              <span className="block text-sm font-bold text-navy">
                Mes résultats
              </span>
              <span className="block truncate text-xs text-slate">
                Historique et devoirs assignés
              </span>
            </span>
          </button>
        )}

        {isTeacher ? (
          <button
            type="button"
            onClick={() => navigate('/groups')}
            className="flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
          >
            <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-warning-soft text-warning">
              <Users className="h-5 w-5" />
            </span>
            <span className="min-w-0">
              <span className="block text-sm font-bold text-navy">
                Groupes de classe
              </span>
              <span className="block truncate text-xs text-slate">
                Devoirs, suivi et export CSV
              </span>
            </span>
          </button>
        ) : canAuthor ? (
          <button
            type="button"
            onClick={() => navigate('/studio')}
            className="flex items-center gap-3.5 rounded-2xl border border-border bg-surface p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
          >
            <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-warning-soft text-warning">
              <PencilRuler className="h-5 w-5" />
            </span>
            <span className="min-w-0">
              <span className="block text-sm font-bold text-navy">
                Ouvrir le Studio
              </span>
              <span className="block truncate text-xs text-slate">
                Gérer vos brouillons et corrections
              </span>
            </span>
          </button>
        ) : null}
      </div>

      {dashboardQuery.isLoading ? (
        <LoadingState label="Chargement du tableau de bord…" />
      ) : dashboardQuery.isError ? (
        <ErrorState
          message={getErrorMessage(dashboardQuery.error)}
          onRetry={() => void dashboardQuery.refetch()}
        />
      ) : data ? (
        <>
          {/* KPI Strip */}
          <div className="grid gap-3.5 sm:grid-cols-2 lg:grid-cols-4">
            <MetricCard
              label="Tentatives"
              value={data.attempts.length}
              icon={<CheckCircle2 className="h-5 w-5" />}
              tone="teal"
              onClick={() => navigate('/activity')}
            />
            <MetricCard
              label="Score moyen"
              value={averagePercent !== null ? `${averagePercent} %` : '—'}
              icon={<Trophy className="h-5 w-5" />}
              tone="success"
              onClick={() => navigate('/activity')}
            />
            {canAuthor ? (
              <>
                <MetricCard
                  label="Mes quiz créés"
                  value={data.drafts.length}
                  icon={<PencilRuler className="h-5 w-5" />}
                  tone="navy"
                  onClick={() => navigate('/studio')}
                />
                <MetricCard
                  label="Copies à corriger"
                  value={data.reviews.length}
                  icon={<ClipboardList className="h-5 w-5" />}
                  tone="warning"
                  onClick={() => navigate('/studio')}
                />
              </>
            ) : (
              <>
                <MetricCard
                  label="Devoirs assignés"
                  value={data.assignments.length}
                  icon={<ClipboardList className="h-5 w-5" />}
                  tone="navy"
                  onClick={() => navigate('/activity')}
                />
                <MetricCard
                  label="Salons en direct"
                  value={data.rooms.length}
                  icon={<Radio className="h-5 w-5" />}
                  tone="warning"
                  onClick={() => navigate('/live')}
                />
              </>
            )}
          </div>

          {/* Two-column content */}
          <div className="grid gap-6 lg:grid-cols-12">
            {/* Popular Quizzes */}
            <Panel className="lg:col-span-7">
              <SectionHeader
                title="Quiz populaires"
                icon={<BookOpen className="h-4 w-4" />}
                action={
                  <Button
                    variant="ghost"
                    size="sm"
                    icon={<ArrowRight className="h-3.5 w-3.5" />}
                    onClick={() => navigate('/library')}
                  >
                    Tout voir
                  </Button>
                }
              />
              {data.popular.length === 0 ? (
                <EmptyState
                  title="Aucun quiz public disponible"
                  description="Les quiz publiés apparaîtront ici dès qu’ils seront disponibles."
                />
              ) : (
                <div className="space-y-3">
                  {data.popular.slice(0, 4).map((quiz) => (
                    <div
                      key={quiz.id}
                      className="flex flex-col justify-between gap-3 rounded-xl border border-border bg-canvas/50 p-3.5 sm:flex-row sm:items-center"
                    >
                      <div className="min-w-0">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="truncate text-sm font-bold text-navy">
                            {quiz.title}
                          </span>
                          <Badge tone="neutral">{quiz.subject}</Badge>
                          <Badge tone="teal">
                            {DIFFICULTY_LABELS[quiz.difficulty]}
                          </Badge>
                        </div>
                        <div className="mt-1 flex items-center gap-3 text-xs text-slate-muted">
                          <span className="inline-flex items-center gap-1">
                            <Clock className="h-3.5 w-3.5" />
                            {formatDuration(quiz.durationSeconds)}
                          </span>
                          <span>{quiz.questionCount} question(s)</span>
                        </div>
                      </div>
                      <Button
                        size="sm"
                        loading={startingQuizId === quiz.id}
                        onClick={() => void handleStartQuiz(quiz.id)}
                      >
                        Commencer
                      </Button>
                    </div>
                  ))}
                </div>
              )}
            </Panel>

            {/* Right Sidebar: Assignments + Recent Attempts / Live */}
            <div className="space-y-6 lg:col-span-5">
              {data.assignments.length > 0 && (
                <Panel>
                  <SectionHeader
                    title="Devoirs assignés"
                    icon={<ClipboardList className="h-4 w-4" />}
                  />
                  <div className="space-y-2.5">
                    {data.assignments.slice(0, 4).map((task) => (
                      <div
                        key={task.id}
                        className="flex items-center justify-between gap-3 rounded-xl border border-teal-border/60 bg-teal-soft/40 p-3"
                      >
                        <span className="truncate text-sm font-semibold text-navy">
                          {task.title}
                        </span>
                        <Button
                          size="sm"
                          loading={startingQuizId === task.quizId}
                          onClick={() =>
                            void handleStartQuiz(task.quizId, task.id)
                          }
                        >
                          Démarrer
                        </Button>
                      </div>
                    ))}
                  </div>
                </Panel>
              )}

              <Panel>
                <SectionHeader
                  title="Activité récente"
                  icon={<Trophy className="h-4 w-4" />}
                  action={
                    <Button
                      variant="ghost"
                      size="sm"
                      onClick={() => navigate('/activity')}
                    >
                      Historique
                    </Button>
                  }
                />
                {data.attempts.length === 0 ? (
                  <EmptyState
                    title="Aucune tentative pour le moment"
                    description="Lancez un quiz depuis la bibliothèque pour suivre votre progression."
                  />
                ) : (
                  <div className="space-y-2.5">
                    {data.attempts.slice(0, 4).map((item) => (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => navigate(`/attempts/${item.id}`)}
                        className="flex w-full items-center justify-between gap-3 rounded-xl border border-border bg-canvas/50 p-3 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/30"
                      >
                        <div className="min-w-0">
                          <div className="truncate text-sm font-semibold text-navy">
                            {item.title}
                          </div>
                          <div className="mt-0.5 text-xs text-slate-muted">
                            {ATTEMPT_STATUS_LABELS[item.status]}
                          </div>
                        </div>
                        <span className="tabular-nums shrink-0 text-sm font-bold text-teal-dark">
                          {item.score ?? 0} / {item.maxScore}
                        </span>
                      </button>
                    ))}
                  </div>
                )}
              </Panel>

              {data.rooms.length > 0 && (
                <Panel>
                  <SectionHeader
                    title="Salons récents"
                    icon={<Radio className="h-4 w-4" />}
                    action={
                      <Button
                        variant="ghost"
                        size="sm"
                        onClick={() => navigate('/live')}
                      >
                        Tous les salons
                      </Button>
                    }
                  />
                  <div className="space-y-2">
                    {data.rooms.slice(0, 3).map((room) => (
                      <button
                        key={room.id}
                        type="button"
                        onClick={() => navigate(`/live/${room.id}`)}
                        className="flex w-full items-center justify-between gap-2 rounded-xl border border-border px-3 py-2.5 text-left hover:bg-surface-subtle"
                      >
                        <span className="truncate text-sm font-semibold text-navy">
                          {room.title}
                        </span>
                        <Badge
                          tone={room.state === 'ACTIVE' ? 'teal' : 'neutral'}
                        >
                          {LIVE_STATE_LABELS[room.state]}
                        </Badge>
                      </button>
                    ))}
                  </div>
                </Panel>
              )}
            </div>
          </div>
        </>
      ) : null}

      <CreateQuizModal
        open={createModalOpen}
        onClose={() => setCreateModalOpen(false)}
      />
    </div>
  );
}
