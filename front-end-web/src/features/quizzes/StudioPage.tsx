import { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ClipboardList,
  Clock,
  EyeOff,
  Globe,
  Pencil,
  PencilRuler,
  Plus,
  Radio,
  Share2,
  Sparkles,
  Trash2,
  Users,
  Zap,
} from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { useAuth } from '../../core/auth/AuthContext';
import type { QuizDraft } from '../../core/types/models';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { MetricCard, Panel, SectionHeader } from '../../core/ui/Card';
import { ConfirmDialog, Modal } from '../../core/ui/Modal';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  RefreshButton,
} from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import {
  DIFFICULTY_LABELS,
  formatDateTime,
  formatDuration,
  getCategoryImage,
  VISIBILITY_LABELS,
} from '../../core/utils/formatters';
import { attemptApi } from '../attempts/attemptApi';
import { liveApi } from '../live/liveApi';
import { CreateQuizModal } from './CreateQuizModal';
import { quizApi } from './quizApi';
import { ShareQuizModal } from './ShareQuizModal';

type DraftFilter = 'all' | 'published' | 'drafts';
type StudioTab = 'quizzes' | 'reviews';

export function StudioPage() {
  const { isTeacher } = useAuth();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const [tab, setTab] = useState<StudioTab>('quizzes');
  const [filter, setFilter] = useState<DraftFilter>('all');
  const [createOpen, setCreateOpen] = useState(false);
  const [shareDraft, setShareDraft] = useState<QuizDraft | null>(null);
  const [hostDraft, setHostDraft] = useState<QuizDraft | null>(null);
  const [deleteDraft, setDeleteDraft] = useState<QuizDraft | null>(null);
  const [hostSeconds, setHostSeconds] = useState('30');
  const [busyId, setBusyId] = useState<string | null>(null);
  const [hosting, setHosting] = useState(false);
  const [deleting, setDeleting] = useState(false);

  const studioQuery = useQuery({
    queryKey: ['studio'],
    queryFn: async () => {
      const [drafts, reviews] = await Promise.all([
        quizApi.fetchDrafts(),
        attemptApi.fetchPendingReviews(),
      ]);
      return { drafts, reviews };
    },
  });

  const invalidateAll = () => {
    void queryClient.invalidateQueries({ queryKey: ['studio'] });
    void queryClient.invalidateQueries({ queryKey: ['library'] });
    void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    void queryClient.invalidateQueries({ queryKey: ['liveRooms'] });
    void queryClient.invalidateQueries({ queryKey: ['activity'] });
    void queryClient.invalidateQueries({ queryKey: ['groups'] });
  };

  const handleTogglePublish = async (draft: QuizDraft) => {
    setBusyId(draft.id);
    try {
      if (draft.published) {
        await quizApi.unpublishQuiz(draft.id);
        notify('Quiz repassé en brouillon.', 'info');
      } else {
        await quizApi.publishQuiz(draft.id);
        notify('Quiz publié avec succès.', 'success');
      }
      invalidateAll();
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusyId(null);
    }
  };

  const handleDeleteConfirm = async () => {
    if (!deleteDraft) return;
    setDeleting(true);
    try {
      await quizApi.deleteQuiz(deleteDraft.id);
      setDeleteDraft(null);
      invalidateAll();
      notify('Quiz supprimé.', 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setDeleting(false);
    }
  };

  const handleHostSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    if (!hostDraft) return;
    const secs = Number.parseInt(hostSeconds, 10);
    if (Number.isNaN(secs) || secs < 5 || secs > 180) {
      notify('Saisissez une durée comprise entre 5 et 180 secondes.', 'error');
      return;
    }
    setHosting(true);
    try {
      const room = await liveApi.createRoom({
        quizId: hostDraft.id,
        questionSeconds: secs,
      });
      setHostDraft(null);
      void queryClient.invalidateQueries({ queryKey: ['liveRooms'] });
      navigate(`/live/${room.id}`, { state: { initial: room } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setHosting(false);
    }
  };

  const drafts = studioQuery.data?.drafts ?? [];
  const reviews = studioQuery.data?.reviews ?? [];
  const publishedCount = drafts.filter((d) => d.published).length;
  const visibleDrafts = drafts.filter((d) =>
    filter === 'published'
      ? d.published
      : filter === 'drafts'
        ? !d.published
        : true,
  );

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-navy sm:text-3xl">
            Studio
          </h1>
          <p className="mt-1 text-sm text-slate">
            Créez, publiez, partagez et animez vos quiz en direct.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2.5">
          <RefreshButton
            onClick={() => void studioQuery.refetch()}
            isRefreshing={studioQuery.isFetching}
          />
          {isTeacher && (
            <Button
              variant="secondary"
              icon={<Users className="h-4 w-4" />}
              onClick={() => navigate('/groups')}
            >
              Groupes
            </Button>
          )}
          <Button
            icon={<Plus className="h-4 w-4" />}
            onClick={() => setCreateOpen(true)}
          >
            Nouveau quiz
          </Button>
        </div>
      </div>

      {studioQuery.isLoading ? (
        <LoadingState label="Chargement du Studio…" />
      ) : studioQuery.isError ? (
        <ErrorState
          message={getErrorMessage(studioQuery.error)}
          onRetry={() => void studioQuery.refetch()}
        />
      ) : (
        <>
          {/* KPIs */}
          <div className="grid gap-3.5 sm:grid-cols-3">
            <MetricCard
              label="Total des quiz"
              value={drafts.length}
              icon={<PencilRuler className="h-5 w-5" />}
              tone="navy"
              onClick={() => {
                setTab('quizzes');
                setFilter('all');
              }}
            />
            <MetricCard
              label="Quiz publiés"
              value={publishedCount}
              icon={<Globe className="h-5 w-5" />}
              tone="teal"
              onClick={() => {
                setTab('quizzes');
                setFilter('published');
              }}
            />
            <MetricCard
              label="Copies à corriger"
              value={reviews.length}
              icon={<ClipboardList className="h-5 w-5" />}
              tone="warning"
              onClick={() => setTab('reviews')}
            />
          </div>

          {/* Tabs */}
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="inline-flex rounded-xl border border-border bg-surface p-1">
              <button
                type="button"
                onClick={() => setTab('quizzes')}
                className={`rounded-lg px-4 py-2 text-xs font-bold transition-colors ${
                  tab === 'quizzes'
                    ? 'bg-navy text-white'
                    : 'text-slate hover:text-navy'
                }`}
              >
                Mes quiz ({drafts.length})
              </button>
              <button
                type="button"
                onClick={() => setTab('reviews')}
                className={`rounded-lg px-4 py-2 text-xs font-bold transition-colors ${
                  tab === 'reviews'
                    ? 'bg-navy text-white'
                    : 'text-slate hover:text-navy'
                }`}
              >
                À corriger ({reviews.length})
              </button>
            </div>

            {tab === 'quizzes' && (
              <div className="flex flex-wrap items-center gap-2">
                {(
                  [
                    ['all', `Tous (${drafts.length})`],
                    ['published', `Publiés (${publishedCount})`],
                    ['drafts', `Brouillons (${drafts.length - publishedCount})`],
                  ] as const
                ).map(([key, label]) => (
                  <button
                    key={key}
                    type="button"
                    onClick={() => setFilter(key)}
                    className={`rounded-xl border px-3 py-1.5 text-xs font-semibold transition-colors ${
                      filter === key
                        ? 'border-teal bg-teal-soft text-teal-dark'
                        : 'border-border bg-surface text-slate hover:bg-surface-subtle'
                    }`}
                  >
                    {label}
                  </button>
                ))}
              </div>
            )}
          </div>

          {tab === 'quizzes' ? (
            visibleDrafts.length === 0 ? (
              <EmptyState
                title="Aucun quiz dans cette vue"
                description="Créez votre premier quiz manuellement ou à l’aide de la génération IA."
                action={
                  <Button
                    icon={<Plus className="h-4 w-4" />}
                    onClick={() => setCreateOpen(true)}
                  >
                    Créer un quiz
                  </Button>
                }
              />
            ) : (
              <div className="grid gap-5 sm:grid-cols-2">
                {visibleDrafts.map((draft) => (
                  <article
                    key={draft.id}
                    className="flex flex-col overflow-hidden rounded-2xl border border-border bg-surface"
                  >
                    <div className="relative h-28 w-full overflow-hidden bg-navy">
                      <img
                        src={getCategoryImage(draft.content.subject)}
                        alt={draft.content.subject}
                        className="h-full w-full object-cover opacity-80"
                      />
                      <div className="absolute inset-0 bg-gradient-to-t from-navy/85 via-navy/25 to-transparent" />
                      <div className="absolute top-3 left-3 flex flex-wrap gap-1.5">
                        <Badge
                          tone={draft.published ? 'success' : 'warning'}
                          className="bg-surface/95"
                        >
                          {draft.published ? 'Publié' : 'Brouillon'}
                        </Badge>
                        <Badge tone="navy" className="bg-navy/80">
                          {VISIBILITY_LABELS[draft.content.visibility]}
                        </Badge>
                      </div>
                      <div className="absolute right-3 bottom-3">
                        <Badge tone="teal" className="bg-surface/95">
                          {DIFFICULTY_LABELS[draft.content.difficulty]}
                        </Badge>
                      </div>
                    </div>

                    <div className="flex flex-1 flex-col p-4">
                      <div className="text-xs font-semibold text-teal-dark">
                        {draft.content.subject || 'Sans matière'}
                      </div>
                      <h2 className="mt-0.5 line-clamp-2 text-base font-bold text-navy">
                        {draft.content.title}
                      </h2>
                      <div className="mt-2 flex flex-wrap items-center gap-3 text-xs text-slate-muted">
                        <span>{draft.content.questions.length} question(s)</span>
                        <span className="inline-flex items-center gap-1">
                          <Clock className="h-3.5 w-3.5" />
                          {formatDuration(draft.content.durationSeconds)}
                        </span>
                      </div>

                      <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-border pt-3.5">
                        <Button
                          size="sm"
                          variant="secondary"
                          icon={<Pencil className="h-3.5 w-3.5" />}
                          onClick={() =>
                            navigate(`/editor/${draft.id}`, {
                              state: { draft },
                            })
                          }
                        >
                          Modifier
                        </Button>
                        <Button
                          size="sm"
                          variant={draft.published ? 'secondary' : 'primary'}
                          loading={busyId === draft.id}
                          icon={
                            draft.published ? (
                              <EyeOff className="h-3.5 w-3.5" />
                            ) : (
                              <Globe className="h-3.5 w-3.5" />
                            )
                          }
                          onClick={() => void handleTogglePublish(draft)}
                        >
                          {draft.published ? 'Dépublier' : 'Publier'}
                        </Button>
                        <Button
                          size="sm"
                          variant="secondary"
                          icon={<Sparkles className="h-3.5 w-3.5" />}
                          onClick={() =>
                            navigate(`/assistance/${draft.id}`, {
                              state: { draft },
                            })
                          }
                        >
                          IA / Excel
                        </Button>
                        {draft.published && (
                          <>
                            <Button
                              size="sm"
                              variant="secondary"
                              icon={<Share2 className="h-3.5 w-3.5" />}
                              onClick={() => setShareDraft(draft)}
                            >
                              Partager
                            </Button>
                            <Button
                              size="sm"
                              variant="navy"
                              icon={<Radio className="h-3.5 w-3.5" />}
                              onClick={() => {
                                setHostSeconds('30');
                                setHostDraft(draft);
                              }}
                            >
                              Direct
                            </Button>
                          </>
                        )}
                        <button
                          type="button"
                          aria-label={`Supprimer ${draft.content.title}`}
                          title="Supprimer le quiz"
                          onClick={() => setDeleteDraft(draft)}
                          className="ml-auto inline-flex h-9 w-9 items-center justify-center rounded-lg border border-danger/25 bg-danger-soft text-danger transition-colors hover:bg-danger hover:text-white"
                        >
                          <Trash2 className="h-4 w-4" />
                        </button>
                      </div>
                    </div>
                  </article>
                ))}
              </div>
            )
          ) : (
            <Panel>
              <SectionHeader
                title="Copies en attente de correction"
                icon={<ClipboardList className="h-4 w-4" />}
              />
              {reviews.length === 0 ? (
                <EmptyState
                  title="Aucune copie à corriger"
                  description="Les tentatives contenant des questions ouvertes apparaîtront ici."
                />
              ) : (
                <div className="space-y-2.5">
                  {reviews.map((row) => (
                    <div
                      key={row.result.id}
                      className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-border bg-canvas/60 p-3.5"
                    >
                      <div>
                        <div className="text-sm font-bold text-navy">
                          {row.participant} · {row.result.title}
                        </div>
                        <div className="mt-0.5 text-xs text-slate-muted">
                          Soumis le {formatDateTime(row.result.submittedAt)} ·{' '}
                          {row.result.score ?? 0} / {row.result.maxScore} pts
                        </div>
                      </div>
                      <Button
                        size="sm"
                        onClick={() => navigate(`/reviews/${row.result.id}`)}
                      >
                        Corriger
                      </Button>
                    </div>
                  ))}
                </div>
              )}
            </Panel>
          )}
        </>
      )}

      <CreateQuizModal open={createOpen} onClose={() => setCreateOpen(false)} />

      {shareDraft && (
        <ShareQuizModal
          open
          onClose={() => setShareDraft(null)}
          title={shareDraft.content.title}
          shareCode={shareDraft.shareCode ?? ''}
        />
      )}

      <Modal
        open={Boolean(hostDraft)}
        onClose={() => setHostDraft(null)}
        title="Ouvrir un salon en direct"
        subtitle={hostDraft?.content.title}
        maxWidth="max-w-md"
        footer={
          <>
            <Button variant="secondary" onClick={() => setHostDraft(null)}>
              Annuler
            </Button>
            <Button
              type="submit"
              form="host-live-form"
              loading={hosting}
              icon={<Zap className="h-4 w-4" />}
            >
              Ouvrir le salon
            </Button>
          </>
        }
      >
        <form id="host-live-form" onSubmit={handleHostSubmit} className="space-y-4">
          <div className="flex flex-wrap gap-2">
            {[15, 30, 45, 60].map((preset) => (
              <button
                key={preset}
                type="button"
                onClick={() => setHostSeconds(String(preset))}
                className={`rounded-xl border px-3.5 py-1.5 text-xs font-bold ${
                  hostSeconds === String(preset)
                    ? 'border-teal bg-teal-soft text-teal-dark'
                    : 'border-border bg-canvas text-slate hover:bg-surface-subtle'
                }`}
              >
                {preset} s
              </button>
            ))}
          </div>
          <div>
            <label
              htmlFor="host-seconds"
              className="mb-1.5 block text-xs font-semibold text-navy"
            >
              Secondes par question (5 à 180)
            </label>
            <input
              id="host-seconds"
              type="number"
              min={5}
              max={180}
              required
              value={hostSeconds}
              onChange={(e) => setHostSeconds(e.target.value)}
              className="h-11 w-full rounded-xl border border-border bg-surface px-3.5 text-sm text-navy"
            />
          </div>
        </form>
      </Modal>

      <ConfirmDialog
        open={Boolean(deleteDraft)}
        onClose={() => setDeleteDraft(null)}
        onConfirm={handleDeleteConfirm}
        title="Supprimer le quiz ?"
        message={`« ${deleteDraft?.content.title ?? ''} » ainsi que ses versions publiées, tentatives, devoirs et salons en direct associés seront définitivement supprimés.`}
        confirmLabel="Supprimer"
        destructive
        loading={deleting}
      />
    </div>
  );
}
