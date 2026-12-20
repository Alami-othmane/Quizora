import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  BookOpen,
  Clock,
  Flame,
  HelpCircle,
  KeyRound,
  LogIn,
  Search,
  SlidersHorizontal,
  X,
} from 'lucide-react';
import { useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import { useAuth } from '../../core/auth/AuthContext';
import type { QuizDifficulty, QuizSummary } from '../../core/types/models';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { Panel } from '../../core/ui/Card';
import {
  EmptyState,
  ErrorState,
  LoadingState,
  RefreshButton,
} from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import {
  DIFFICULTY_LABELS,
  formatDuration,
  getCategoryImage,
} from '../../core/utils/formatters';
import { attemptApi } from '../attempts/attemptApi';
import { quizApi } from './quizApi';

const DIFFICULTIES: Array<{ value: QuizDifficulty | ''; label: string }> = [
  { value: '', label: 'Toutes difficultés' },
  { value: 'EASY', label: 'Facile' },
  { value: 'MEDIUM', label: 'Moyen' },
  { value: 'HARD', label: 'Difficile' },
];

export function LibraryPage() {
  const { code: routeCode } = useParams();
  const [searchParams, setSearchParams] = useSearchParams();
  const activeShareCode = routeCode ?? searchParams.get('quiz') ?? '';

  const { isAuthenticated } = useAuth();
  const navigate = useNavigate();
  const { notify } = useToast();

  const [queryText, setQueryText] = useState('');
  const [subject, setSubject] = useState('');
  const [difficulty, setDifficulty] = useState<QuizDifficulty | ''>('');
  const [popularOnly, setPopularOnly] = useState(false);
  const [shareInput, setShareInput] = useState(activeShareCode);
  const [startingId, setStartingId] = useState<string | null>(null);

  const libraryQuery = useQuery({
    queryKey: [
      'library',
      { activeShareCode, queryText, subject, difficulty, popularOnly },
    ],
    queryFn: async () => {
      if (activeShareCode) {
        const shared = await quizApi.fetchShared(activeShareCode);
        return [shared];
      }
      return quizApi.fetchLibrary({
        q: queryText.trim(),
        subject: subject.trim(),
        difficulty,
        popular: popularOnly,
        page: 0,
      });
    },
  });

  const handleOpenShareCode = (event: React.FormEvent) => {
    event.preventDefault();
    const cleaned = shareInput.trim();
    if (!cleaned) {
      clearShareCode();
      return;
    }
    navigate(`/library?quiz=${encodeURIComponent(cleaned)}`);
  };

  const clearShareCode = () => {
    setShareInput('');
    if (routeCode) {
      navigate('/library', { replace: true });
      return;
    }
    const next = new URLSearchParams(searchParams);
    next.delete('quiz');
    setSearchParams(next, { replace: true });
  };

  const handleStartQuiz = async (quiz: QuizSummary) => {
    if (!isAuthenticated) {
      const nextUrl = activeShareCode
        ? `/library?quiz=${encodeURIComponent(activeShareCode)}`
        : '/library';
      notify('Connectez-vous pour démarrer ce quiz.', 'info');
      navigate(`/auth?next=${encodeURIComponent(nextUrl)}`);
      return;
    }
    setStartingId(quiz.id);
    try {
      const view = await attemptApi.startAttempt(quiz.id, {
        code: activeShareCode || undefined,
      });
      navigate(`/attempts/${view.result.id}`, { state: { initial: view } });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setStartingId(null);
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-navy sm:text-3xl">
            Bibliothèque de quiz
          </h1>
          <p className="mt-1 text-sm text-slate">
            {isAuthenticated
              ? 'Explorez les quiz publics ou ouvrez un quiz partagé avec son code.'
              : 'Mode invité : parcourez les quiz publics. Connectez-vous pour enregistrer vos scores ou rejoindre un salon en direct.'}
          </p>
        </div>
        <RefreshButton
          onClick={() => void libraryQuery.refetch()}
          isRefreshing={libraryQuery.isFetching}
        />
      </div>

      {/* Filters + Share Code */}
      <Panel className="space-y-4">
        <div className="grid gap-3 md:grid-cols-12">
          <div className="relative md:col-span-5">
            <Search className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-muted" />
            <input
              type="search"
              value={queryText}
              disabled={Boolean(activeShareCode)}
              onChange={(e) => setQueryText(e.target.value)}
              placeholder="Rechercher par titre ou mot-clé…"
              className="h-11 w-full rounded-xl border border-border bg-canvas/60 pr-3.5 pl-10 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20 disabled:opacity-50"
            />
          </div>
          <div className="relative md:col-span-3">
            <SlidersHorizontal className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-muted" />
            <input
              type="text"
              value={subject}
              disabled={Boolean(activeShareCode)}
              onChange={(e) => setSubject(e.target.value)}
              placeholder="Matière (ex. Sciences)"
              className="h-11 w-full rounded-xl border border-border bg-canvas/60 pr-3.5 pl-10 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20 disabled:opacity-50"
            />
          </div>
          <div className="md:col-span-2">
            <select
              aria-label="Difficulté"
              value={difficulty}
              disabled={Boolean(activeShareCode)}
              onChange={(e) =>
                setDifficulty(e.target.value as QuizDifficulty | '')
              }
              className="h-11 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy outline-none focus:border-teal focus:bg-surface disabled:opacity-50"
            >
              {DIFFICULTIES.map((item) => (
                <option key={item.value} value={item.value}>
                  {item.label}
                </option>
              ))}
            </select>
          </div>
          <div className="md:col-span-2">
            <button
              type="button"
              disabled={Boolean(activeShareCode)}
              onClick={() => setPopularOnly((prev) => !prev)}
              className={`flex h-11 w-full items-center justify-center gap-1.5 rounded-xl border text-xs font-semibold transition-colors disabled:opacity-50 ${
                popularOnly
                  ? 'border-teal bg-teal-soft text-teal-dark'
                  : 'border-border bg-canvas/60 text-slate hover:bg-surface-subtle'
              }`}
            >
              <Flame className="h-4 w-4" />
              Populaires
            </button>
          </div>
        </div>

        {/* Share code bar (private/shared quiz lookup) */}
        <form
          onSubmit={handleOpenShareCode}
          className="flex flex-wrap items-center gap-2.5 border-t border-border pt-3.5"
        >
          <div className="relative min-w-[220px] flex-1">
            <KeyRound className="pointer-events-none absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-slate-muted" />
            <input
              type="text"
              value={shareInput}
              onChange={(e) => setShareInput(e.target.value)}
              placeholder="Vous avez un code de partage de quiz privé ?"
              className="h-10 w-full rounded-xl border border-border bg-canvas/60 pr-3.5 pl-10 text-xs text-navy outline-none focus:border-teal focus:bg-surface"
            />
          </div>
          <Button type="submit" variant="secondary" size="sm">
            Ouvrir ce code
          </Button>
          {activeShareCode && (
            <Button
              variant="ghost"
              size="sm"
              icon={<X className="h-3.5 w-3.5" />}
              onClick={clearShareCode}
            >
              Retour au catalogue
            </Button>
          )}
        </form>
      </Panel>

      {activeShareCode && (
        <div className="flex items-center justify-between gap-3 rounded-2xl border border-teal-border bg-teal-soft px-4 py-3 text-sm text-navy">
          <span>
            Affichage du quiz partagé avec le code{' '}
            <strong className="font-mono">{activeShareCode}</strong>.
          </span>
          <button
            type="button"
            onClick={clearShareCode}
            className="text-xs font-bold text-teal-dark hover:underline"
          >
            Afficher tous les quiz
          </button>
        </div>
      )}

      {/* Results Grid */}
      {libraryQuery.isLoading ? (
        <LoadingState label="Chargement de la bibliothèque…" />
      ) : libraryQuery.isError ? (
        <ErrorState
          message={getErrorMessage(libraryQuery.error)}
          onRetry={() => void libraryQuery.refetch()}
        />
      ) : !libraryQuery.data || libraryQuery.data.length === 0 ? (
        <EmptyState
          title="Aucun quiz trouvé"
          description="Essayez de modifier vos filtres ou d’élargir votre recherche."
          icon={<BookOpen className="h-5 w-5" />}
          action={
            (queryText || subject || difficulty || popularOnly || activeShareCode) && (
              <Button
                variant="secondary"
                size="sm"
                onClick={() => {
                  setQueryText('');
                  setSubject('');
                  setDifficulty('');
                  setPopularOnly(false);
                  clearShareCode();
                }}
              >
                Réinitialiser les filtres
              </Button>
            )
          }
        />
      ) : (
        <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {libraryQuery.data.map((quiz) => (
            <article
              key={quiz.id}
              className="flex flex-col overflow-hidden rounded-2xl border border-border bg-surface transition-shadow hover:shadow-md"
            >
              <div className="relative h-36 w-full overflow-hidden bg-navy">
                <img
                  src={getCategoryImage(quiz.subject)}
                  alt={quiz.subject}
                  className="h-full w-full object-cover opacity-85"
                />
                <div className="absolute inset-0 bg-gradient-to-t from-navy/85 via-navy/25 to-transparent" />
                <div className="absolute top-3 left-3 flex flex-wrap gap-1.5">
                  <Badge tone="navy" className="bg-navy/80 backdrop-blur-xs">
                    {quiz.subject}
                  </Badge>
                </div>
                <div className="absolute right-3 bottom-3">
                  <Badge
                    tone={
                      quiz.difficulty === 'EASY'
                        ? 'success'
                        : quiz.difficulty === 'MEDIUM'
                          ? 'warning'
                          : 'danger'
                    }
                    className="bg-surface/95"
                  >
                    {DIFFICULTY_LABELS[quiz.difficulty]}
                  </Badge>
                </div>
              </div>

              <div className="flex flex-1 flex-col p-4">
                <h2 className="line-clamp-2 text-base font-bold text-navy">
                  {quiz.title}
                </h2>
                {quiz.description && (
                  <p className="mt-1.5 line-clamp-2 text-xs leading-relaxed text-slate">
                    {quiz.description}
                  </p>
                )}

                <div className="mt-auto flex items-center gap-4 pt-4 text-xs font-medium text-slate-muted">
                  <span className="inline-flex items-center gap-1">
                    <HelpCircle className="h-3.5 w-3.5" />
                    {quiz.questionCount} question(s)
                  </span>
                  <span className="inline-flex items-center gap-1">
                    <Clock className="h-3.5 w-3.5" />
                    {formatDuration(quiz.durationSeconds)}
                  </span>
                </div>

                <Button
                  className="mt-4 w-full"
                  loading={startingId === quiz.id}
                  icon={
                    !isAuthenticated ? (
                      <LogIn className="h-4 w-4" />
                    ) : undefined
                  }
                  onClick={() => void handleStartQuiz(quiz)}
                >
                  {isAuthenticated
                    ? 'Commencer le quiz'
                    : 'Se connecter pour jouer'}
                </Button>
              </div>
            </article>
          ))}
        </div>
      )}
    </div>
  );
}
