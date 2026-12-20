import { useEffect, useMemo, useRef, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import {
  ArrowLeft,
  ArrowRight,
  Check,
  CheckCircle2,
  Clock,
  FileCheck2,
  Send,
} from 'lucide-react';
import { useLocation, useNavigate, useParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import type { AttemptResponse, AttemptView } from '../../core/types/models';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { Panel } from '../../core/ui/Card';
import { ConfirmDialog } from '../../core/ui/Modal';
import { ErrorState, LoadingState } from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import {
  ATTEMPT_STATUS_LABELS,
  formatClock,
} from '../../core/utils/formatters';
import { attemptApi } from './attemptApi';

const OPTION_LETTERS = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];

interface AttemptLocationState {
  initial?: AttemptView;
}

function buildInitialMaps(loaded?: AttemptView) {
  const map: Record<number, AttemptResponse> = {};
  const pts: Record<number, string> = {};
  const fb: Record<number, string> = {};
  for (const ans of loaded?.answers ?? []) {
    map[ans.index] = {
      choices: ans.response.choices ?? [],
      text: ans.response.text ?? '',
    };
    if (ans.points !== undefined && ans.points !== null) {
      pts[ans.index] = String(ans.points);
    }
    if (ans.feedback) {
      fb[ans.index] = ans.feedback;
    }
  }
  const diff = loaded
    ? Math.max(
        0,
        new Date(loaded.deadline).getTime() -
          new Date(loaded.serverTime).getTime(),
      )
    : 0;
  return { map, pts, fb, diff };
}

export function AttemptPage({ reviewMode = false }: { reviewMode?: boolean }) {
  const { id } = useParams<{ id: string }>();
  const location = useLocation();
  const initialState = (location.state as AttemptLocationState | null)
    ?.initial;
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const initialSeed = useMemo(
    () => buildInitialMaps(initialState),
    [initialState],
  );

  const [view, setView] = useState<AttemptView | null>(initialState ?? null);
  const [loading, setLoading] = useState(!initialState);
  const [error, setError] = useState<string | null>(null);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [drafts, setDrafts] = useState<Record<number, AttemptResponse>>(
    () => initialSeed.map,
  );
  const [saving, setSaving] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [confirmSubmit, setConfirmSubmit] = useState(false);
  const [remainingSeconds, setRemainingSeconds] = useState(() =>
    Math.ceil(initialSeed.diff / 1000),
  );
  const [gradePoints, setGradePoints] = useState<Record<number, string>>(
    () => initialSeed.pts,
  );
  const [gradeFeedback, setGradeFeedback] = useState<Record<number, string>>(
    () => initialSeed.fb,
  );
  const [gradingIndex, setGradingIndex] = useState<number | null>(null);

  const syncedAtRef = useRef<number>(0);
  const initialMsRef = useRef<number>(0);

  const hydrateFromView = (loaded: AttemptView) => {
    setView(loaded);
    const { map, pts, fb, diff } = buildInitialMaps(loaded);
    setDrafts(map);
    setGradePoints(pts);
    setGradeFeedback(fb);
    initialMsRef.current = diff;
    syncedAtRef.current = Date.now();
    setRemainingSeconds(Math.ceil(diff / 1000));
  };

  useEffect(() => {
    if (initialState) {
      initialMsRef.current = initialSeed.diff;
      syncedAtRef.current = Date.now();
      return;
    }
    if (!id) return;
    let cancelled = false;
    const loader = reviewMode
      ? attemptApi.fetchReview(id)
      : attemptApi.fetchAttempt(id);
    loader
      .then((loaded) => {
        if (!cancelled) hydrateFromView(loaded);
      })
      .catch((err) => {
        if (!cancelled) setError(getErrorMessage(err));
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [id, initialSeed.diff, initialState, reviewMode]);

  const isInProgress = !reviewMode && view?.result.status === 'ACTIVE';

  useEffect(() => {
    if (!isInProgress) return;
    const timer = window.setInterval(() => {
      const elapsed = Date.now() - syncedAtRef.current;
      const secs = Math.max(
        0,
        Math.ceil((initialMsRef.current - elapsed) / 1000),
      );
      setRemainingSeconds(secs);
    }, 500);
    return () => window.clearInterval(timer);
  }, [isInProgress]);

  const question = view?.questions[currentIndex];
  const currentDraft = drafts[currentIndex] ?? { choices: [], text: '' };
  const answerMap = useMemo(() => {
    const record = new Map<number, AttemptView['answers'][number]>();
    for (const ans of view?.answers ?? []) {
      record.set(ans.index, ans);
    }
    return record;
  }, [view]);

  const saveQuestion = async (index: number) => {
    if (!view || !isInProgress) return;
    const q = view.questions[index];
    if (!q) return;
    const draft = drafts[index] ?? { choices: [], text: '' };
    const payload: AttemptResponse =
      q.type === 'MCQ'
        ? { choices: draft.choices }
        : { choices: [], text: draft.text ?? '' };
    setSaving(true);
    try {
      const updated = await attemptApi.saveAnswer(
        view.result.id,
        index,
        payload,
      );
      setView(updated);
    } catch (err) {
      notify(getErrorMessage(err), 'error');
    } finally {
      setSaving(false);
    }
  };

  const goToQuestion = async (target: number) => {
    if (!view || target < 0 || target >= view.questions.length) return;
    if (isInProgress && target !== currentIndex) {
      await saveQuestion(currentIndex);
    }
    setCurrentIndex(target);
  };

  const toggleChoice = (choiceIdx: number) => {
    if (!isInProgress) return;
    setDrafts((prev) => {
      const existing = prev[currentIndex]?.choices ?? [];
      const next = existing.includes(choiceIdx)
        ? existing.filter((c) => c !== choiceIdx)
        : [...existing, choiceIdx].sort((a, b) => a - b);
      return {
        ...prev,
        [currentIndex]: { ...(prev[currentIndex] ?? {}), choices: next },
      };
    });
  };

  const updateOpenText = (text: string) => {
    if (!isInProgress) return;
    setDrafts((prev) => ({
      ...prev,
      [currentIndex]: { choices: [], text },
    }));
  };

  const handleSubmit = async () => {
    if (!view) return;
    setSubmitting(true);
    try {
      await saveQuestion(currentIndex);
      const submitted = await attemptApi.submitAttempt(view.result.id);
      hydrateFromView(submitted);
      setConfirmSubmit(false);
      void queryClient.invalidateQueries({ queryKey: ['activity'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
      notify('Tentative soumise avec succès.', 'success');
    } catch (err) {
      notify(getErrorMessage(err), 'error');
    } finally {
      setSubmitting(false);
    }
  };

  const handleGrade = async (questionIdx: number) => {
    if (!view) return;
    const q = view.questions[questionIdx];
    const pts = Number.parseInt(gradePoints[questionIdx] ?? '0', 10);
    if (Number.isNaN(pts) || pts < 0 || pts > q.points) {
      notify(`La note doit être comprise entre 0 et ${q.points}.`, 'error');
      return;
    }
    setGradingIndex(questionIdx);
    try {
      const updated = await attemptApi.gradeAnswer(
        view.result.id,
        questionIdx,
        {
          points: pts,
          feedback: (gradeFeedback[questionIdx] ?? '').trim(),
        },
      );
      hydrateFromView(updated);
      void queryClient.invalidateQueries({ queryKey: ['studio'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
      notify('Correction enregistrée.', 'success');
    } catch (err) {
      notify(getErrorMessage(err), 'error');
    } finally {
      setGradingIndex(null);
    }
  };

  if (loading) return <LoadingState label="Chargement du quiz…" />;
  if (error || !view) {
    return (
      <ErrorState
        message={error ?? 'Tentative introuvable.'}
        onRetry={() => navigate(-1)}
      />
    );
  }

  return (
    <div className="mx-auto max-w-4xl space-y-5">
      {/* Top Bar */}
      <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-border bg-surface px-4 py-3.5">
        <div className="flex min-w-0 items-center gap-3">
          <Button
            variant="secondary"
            size="sm"
            icon={<ArrowLeft className="h-4 w-4" />}
            onClick={() => navigate(reviewMode ? '/studio' : '/activity')}
          >
            Retour
          </Button>
          <div className="min-w-0">
            <h1 className="truncate text-base font-bold text-navy">
              {view.result.title}
            </h1>
            <div className="mt-0.5 flex flex-wrap items-center gap-2">
              <Badge
                tone={
                  view.result.status === 'COMPLETED'
                    ? 'success'
                    : view.result.status === 'PENDING_REVIEW'
                      ? 'warning'
                      : 'teal'
                }
              >
                {ATTEMPT_STATUS_LABELS[view.result.status]}
              </Badge>
              {!isInProgress && (
                <span className="tabular-nums text-xs font-bold text-teal-dark">
                  Score : {view.result.score ?? 0} / {view.result.maxScore} pts
                </span>
              )}
            </div>
          </div>
        </div>

        {isInProgress && (
          <div
            className={`inline-flex items-center gap-2 rounded-xl border px-3.5 py-2 text-sm font-bold tabular-nums ${
              remainingSeconds <= 30
                ? 'border-danger/30 bg-danger-soft text-danger'
                : 'border-teal-border bg-teal-soft text-teal-dark'
            }`}
          >
            <Clock className="h-4 w-4" />
            <span>{formatClock(remainingSeconds)}</span>
          </div>
        )}
      </div>

      {/* Review Mode or Submitted Summary */}
      {!isInProgress ? (
        <div className="space-y-4">
          <Panel className="flex flex-wrap items-center justify-between gap-4 bg-navy text-white">
            <div>
              <div className="text-xs font-semibold text-teal-border uppercase">
                {reviewMode ? 'Correction enseignant' : 'Résultat de la tentative'}
              </div>
              <div className="mt-1 text-2xl font-extrabold tabular-nums">
                {view.result.score ?? 0} / {view.result.maxScore} points
              </div>
            </div>
            <CheckCircle2 className="h-9 w-9 text-teal-border" />
          </Panel>

          {view.questions.map((q, idx) => {
            const ans = answerMap.get(idx);
            return (
              <Panel key={idx} className="space-y-3">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div>
                    <span className="text-xs font-bold text-teal-dark uppercase">
                      Question {idx + 1} · {q.type === 'MCQ' ? 'QCM' : 'Question ouverte'}
                    </span>
                    <h2 className="mt-1 text-base font-bold text-navy">
                      {q.prompt}
                    </h2>
                  </div>
                  <Badge tone="neutral">
                    {ans?.points !== undefined && ans?.points !== null
                      ? `${ans.points} / ${q.points} pts`
                      : `${q.points} pt(s)`}
                  </Badge>
                </div>

                {q.type === 'MCQ' ? (
                  <div className="grid gap-2 sm:grid-cols-2">
                    {(q.choices ?? []).map((choice, cIdx) => {
                      const picked = Boolean(
                        ans?.response.choices?.includes(cIdx),
                      );
                      const correctList = q.correct ?? [];
                      const hasCorrectKey = correctList.length > 0;
                      const isCorrect = correctList.includes(cIdx);
                      const rowStyle = hasCorrectKey
                        ? isCorrect
                          ? 'border-success/40 bg-success-soft text-success font-semibold'
                          : picked
                            ? 'border-danger/30 bg-danger-soft text-danger font-semibold'
                            : 'border-border bg-canvas/60 text-slate'
                        : picked
                          ? 'border-teal bg-teal-soft text-navy font-semibold'
                          : 'border-border bg-canvas/60 text-slate';
                      return (
                        <div
                          key={cIdx}
                          className={`flex items-center gap-2.5 rounded-xl border px-3.5 py-2.5 text-sm ${rowStyle}`}
                        >
                          <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-md bg-surface text-xs font-bold text-navy">
                            {OPTION_LETTERS[cIdx] ?? cIdx + 1}
                          </span>
                          <span className="flex-1">{choice}</span>
                          {picked && <Check className="h-4 w-4 shrink-0" />}
                        </div>
                      );
                    })}
                  </div>
                ) : (
                  <div className="rounded-xl border border-border bg-canvas p-3.5 text-sm text-navy">
                    <div className="text-xs font-semibold text-slate-muted">
                      Réponse du participant
                    </div>
                    <p className="mt-1 whitespace-pre-wrap">
                      {ans?.response.text?.trim() || 'Aucune réponse saisie.'}
                    </p>
                  </div>
                )}

                {ans?.feedback && !reviewMode && (
                  <div className="rounded-xl border border-teal-border bg-teal-soft/50 px-3.5 py-2.5 text-xs text-navy">
                    <strong>Commentaire :</strong> {ans.feedback}
                  </div>
                )}

                {reviewMode && q.type === 'OPEN' && (
                  <div className="grid gap-3 rounded-xl border border-border bg-surface-subtle p-3.5 sm:grid-cols-12">
                    <div className="sm:col-span-3">
                      <label className="mb-1 block text-xs font-semibold text-navy">
                        Points (0 – {q.points})
                      </label>
                      <input
                        type="number"
                        min={0}
                        max={q.points}
                        value={gradePoints[idx] ?? '0'}
                        onChange={(e) =>
                          setGradePoints((prev) => ({
                            ...prev,
                            [idx]: e.target.value,
                          }))
                        }
                        className="h-10 w-full rounded-xl border border-border bg-surface px-3 text-sm text-navy"
                      />
                    </div>
                    <div className="sm:col-span-6">
                      <label className="mb-1 block text-xs font-semibold text-navy">
                        Commentaire
                      </label>
                      <input
                        type="text"
                        value={gradeFeedback[idx] ?? ''}
                        onChange={(e) =>
                          setGradeFeedback((prev) => ({
                            ...prev,
                            [idx]: e.target.value,
                          }))
                        }
                        placeholder="Ex. Très bonne explication"
                        className="h-10 w-full rounded-xl border border-border bg-surface px-3 text-sm text-navy"
                      />
                    </div>
                    <div className="flex items-end sm:col-span-3">
                      <Button
                        size="sm"
                        className="h-10 w-full"
                        loading={gradingIndex === idx}
                        icon={<FileCheck2 className="h-4 w-4" />}
                        onClick={() => void handleGrade(idx)}
                      >
                        Noter
                      </Button>
                    </div>
                  </div>
                )}
              </Panel>
            );
          })}
        </div>
      ) : question ? (
        /* Active Quiz Runner */
        <div className="space-y-5">
          {/* Question Stepper */}
          <div className="flex flex-wrap items-center gap-2">
            {view.questions.map((_, idx) => {
              const d = drafts[idx];
              const hasAnswer = Boolean(
                (d?.choices.length ?? 0) > 0 || (d?.text?.trim().length ?? 0) > 0,
              );
              const isCurrent = idx === currentIndex;
              return (
                <button
                  key={idx}
                  type="button"
                  onClick={() => void goToQuestion(idx)}
                  className={`h-9 w-9 rounded-xl border text-xs font-bold tabular-nums transition-colors ${
                    isCurrent
                      ? 'border-navy bg-navy text-white'
                      : hasAnswer
                        ? 'border-teal-border bg-teal-soft text-teal-dark'
                        : 'border-border bg-surface text-slate hover:bg-surface-subtle'
                  }`}
                >
                  {idx + 1}
                </button>
              );
            })}
          </div>

          <Panel className="space-y-5 p-6">
            <div className="flex items-center justify-between gap-2">
              <span className="text-xs font-bold text-teal-dark uppercase">
                Question {currentIndex + 1} sur {view.questions.length}
              </span>
              <Badge tone="neutral">{question.points} point(s)</Badge>
            </div>

            <div className="h-2 w-full overflow-hidden rounded-full bg-surface-subtle">
              <div
                className="h-full rounded-full bg-teal transition-all"
                style={{
                  width: `${((currentIndex + 1) / view.questions.length) * 100}%`,
                }}
              />
            </div>

            <h2 className="text-lg font-bold leading-snug text-navy sm:text-xl">
              {question.prompt}
            </h2>

            {question.type === 'MCQ' ? (
              <div className="grid gap-3 sm:grid-cols-2">
                {question.choices.map((choice, cIdx) => {
                  const selected = currentDraft.choices.includes(cIdx);
                  return (
                    <button
                      key={cIdx}
                      type="button"
                      onClick={() => toggleChoice(cIdx)}
                      className={`flex items-center gap-3 rounded-2xl border p-4 text-left transition-colors ${
                        selected
                          ? 'border-teal bg-teal-soft text-navy ring-1 ring-teal'
                          : 'border-border bg-canvas/50 text-navy hover:border-border-strong hover:bg-surface-subtle'
                      }`}
                    >
                      <span
                        className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-xs font-extrabold ${
                          selected
                            ? 'bg-teal text-white'
                            : 'bg-surface text-navy border border-border'
                        }`}
                      >
                        {OPTION_LETTERS[cIdx] ?? cIdx + 1}
                      </span>
                      <span className="flex-1 text-sm font-semibold">
                        {choice}
                      </span>
                    </button>
                  );
                })}
              </div>
            ) : (
              <div>
                <label
                  htmlFor="open-answer"
                  className="mb-1.5 block text-xs font-semibold text-slate"
                >
                  Votre réponse détaillée
                </label>
                <textarea
                  id="open-answer"
                  rows={5}
                  value={currentDraft.text ?? ''}
                  onChange={(e) => updateOpenText(e.target.value)}
                  placeholder="Rédigez votre réponse ici…"
                  className="w-full rounded-2xl border border-border bg-canvas/60 p-4 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20"
                />
              </div>
            )}

            {/* Bottom Navigation Dock */}
            <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-4">
              <Button
                variant="secondary"
                disabled={currentIndex === 0 || saving}
                icon={<ArrowLeft className="h-4 w-4" />}
                onClick={() => void goToQuestion(currentIndex - 1)}
              >
                Précédente
              </Button>

              <div className="flex items-center gap-2.5">
                <Button
                  variant="secondary"
                  disabled={saving || submitting}
                  onClick={() => setConfirmSubmit(true)}
                >
                  Terminer
                </Button>
                {currentIndex < view.questions.length - 1 ? (
                  <Button
                    loading={saving}
                    icon={<ArrowRight className="h-4 w-4" />}
                    onClick={() => void goToQuestion(currentIndex + 1)}
                  >
                    Suivante
                  </Button>
                ) : (
                  <Button
                    loading={saving || submitting}
                    icon={<Send className="h-4 w-4" />}
                    onClick={() => setConfirmSubmit(true)}
                  >
                    Soumettre
                  </Button>
                )}
              </div>
            </div>
          </Panel>
        </div>
      ) : null}

      <ConfirmDialog
        open={confirmSubmit}
        onClose={() => setConfirmSubmit(false)}
        onConfirm={handleSubmit}
        title="Soumettre votre tentative ?"
        message="Une fois soumise, vous ne pourrez plus modifier vos réponses."
        confirmLabel="Soumettre"
        loading={submitting}
      />
    </div>
  );
}
