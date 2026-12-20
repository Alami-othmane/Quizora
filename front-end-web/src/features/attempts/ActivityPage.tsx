import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  ArrowRight,
  CheckCircle2,
  ClipboardList,
  Clock,
  History,
} from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { Panel, SectionHeader } from '../../core/ui/Card';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  RefreshButton,
} from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import {
  ATTEMPT_STATUS_LABELS,
  formatDateTime,
} from '../../core/utils/formatters';
import { attemptApi } from './attemptApi';

export function ActivityPage() {
  const navigate = useNavigate();
  const { notify } = useToast();
  const [startingAssignmentId, setStartingAssignmentId] = useState<
    string | null
  >(null);

  const activityQuery = useQuery({
    queryKey: ['activity'],
    queryFn: async () => {
      const [attempts, assignments] = await Promise.all([
        attemptApi.fetchHistory(),
        attemptApi.fetchAssignments(),
      ]);
      return { attempts, assignments };
    },
  });

  const handleStartAssignment = async (
    quizId: string,
    assignmentId: string,
  ) => {
    setStartingAssignmentId(assignmentId);
    try {
      const view = await attemptApi.startAttempt(quizId, { assignmentId });
      navigate(`/attempts/${view.result.id}`, { state: { initial: view } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setStartingAssignmentId(null);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-navy sm:text-3xl">
            Activité & résultats
          </h1>
          <p className="mt-1 text-sm text-slate">
            Retrouvez vos devoirs assignés, vos tentatives en cours et vos
            scores finaux.
          </p>
        </div>
        <RefreshButton
          onClick={() => void activityQuery.refetch()}
          isRefreshing={activityQuery.isFetching}
        />
      </div>

      {activityQuery.isLoading ? (
        <LoadingState label="Chargement de votre activité…" />
      ) : activityQuery.isError ? (
        <ErrorState
          message={getErrorMessage(activityQuery.error)}
          onRetry={() => void activityQuery.refetch()}
        />
      ) : activityQuery.data ? (
        <div className="grid gap-6 lg:grid-cols-12">
          <Panel className="lg:col-span-5">
            <SectionHeader
              title="Devoirs assignés"
              icon={<ClipboardList className="h-4 w-4" />}
            />
            {activityQuery.data.assignments.length === 0 ? (
              <EmptyState
                title="Aucun devoir assigné"
                description="Les évaluations assignées par vos enseignants apparaîtront ici."
              />
            ) : (
              <div className="space-y-3">
                {activityQuery.data.assignments.map((task) => (
                  <div
                    key={task.id}
                    className="flex items-center justify-between gap-3 rounded-xl border border-teal-border/60 bg-teal-soft/35 p-3.5"
                  >
                    <div className="min-w-0">
                      <div className="truncate text-sm font-bold text-navy">
                        {task.title}
                      </div>
                      <div className="mt-0.5 text-xs text-slate">
                        Devoir de groupe
                      </div>
                    </div>
                    <Button
                      size="sm"
                      loading={startingAssignmentId === task.id}
                      onClick={() =>
                        void handleStartAssignment(task.quizId, task.id)
                      }
                    >
                      Ouvrir
                    </Button>
                  </div>
                ))}
              </div>
            )}
          </Panel>

          <Panel className="lg:col-span-7">
            <SectionHeader
              title="Historique des tentatives"
              icon={<History className="h-4 w-4" />}
            />
            {activityQuery.data.attempts.length === 0 ? (
              <EmptyState
                title="Aucune tentative enregistrée"
                description="Commencez un quiz dans la bibliothèque pour voir vos résultats ici."
                action={
                  <Button
                    size="sm"
                    onClick={() => navigate('/library')}
                    icon={<ArrowRight className="h-4 w-4" />}
                  >
                    Explorer la bibliothèque
                  </Button>
                }
              />
            ) : (
              <div className="space-y-3">
                {activityQuery.data.attempts.map((attempt) => {
                  const tone =
                    attempt.status === 'COMPLETED'
                      ? 'success'
                      : attempt.status === 'PENDING_REVIEW'
                        ? 'warning'
                        : 'teal';
                  return (
                    <button
                      key={attempt.id}
                      type="button"
                      onClick={() => navigate(`/attempts/${attempt.id}`)}
                      className="flex w-full flex-col justify-between gap-3 rounded-xl border border-border bg-canvas/50 p-4 text-left transition-colors hover:border-teal-border hover:bg-teal-soft/25 sm:flex-row sm:items-center"
                    >
                      <div className="min-w-0">
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="truncate text-sm font-bold text-navy">
                            {attempt.title}
                          </span>
                          <Badge tone={tone}>
                            {ATTEMPT_STATUS_LABELS[attempt.status]}
                          </Badge>
                        </div>
                        <div className="mt-1.5 flex flex-wrap items-center gap-3 text-xs text-slate-muted">
                          <span className="inline-flex items-center gap-1">
                            <Clock className="h-3.5 w-3.5" />
                            {attempt.submittedAt
                              ? `Soumis le ${formatDateTime(attempt.submittedAt)}`
                              : `Démarré le ${formatDateTime(attempt.startedAt)}`}
                          </span>
                        </div>
                      </div>
                      <div className="flex items-center gap-2">
                        <span className="tabular-nums text-base font-extrabold text-teal-dark">
                          {attempt.score ?? 0} / {attempt.maxScore} pts
                        </span>
                        {attempt.status === 'COMPLETED' && (
                          <CheckCircle2 className="h-4 w-4 text-success" />
                        )}
                      </div>
                    </button>
                  );
                })}
              </div>
            )}
          </Panel>
        </div>
      ) : null}
    </div>
  );
}
