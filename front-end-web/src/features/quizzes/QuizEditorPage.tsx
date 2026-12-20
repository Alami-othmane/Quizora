import { useEffect, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import {
  ArrowLeft,
  Check,
  Eye,
  Plus,
  Save,
  Sparkles,
  Trash2,
  Upload,
} from 'lucide-react';
import { useLocation, useNavigate, useParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import type {
  QuestionModel,
  QuestionType,
  QuizContent,
  QuizDifficulty,
  QuizDraft,
  QuizVisibility,
} from '../../core/types/models';
import { Button } from '../../core/ui/Button';
import { Panel, SectionHeader } from '../../core/ui/Card';
import { ConfirmDialog } from '../../core/ui/Modal';
import { ErrorState, LoadingState } from '../../core/ui/StateViews';
import { useToast } from '../../core/ui/Toast';
import {
  DIFFICULTY_LABELS,
  VISIBILITY_LABELS,
} from '../../core/utils/formatters';
import { quizApi } from './quizApi';
import { QuizPreviewModal } from './QuizPreviewModal';

interface EditorLocationState {
  draft?: QuizDraft;
  initialContent?: QuizContent;
  fromAi?: boolean;
}

function emptyQuestion(): QuestionModel {
  return {
    prompt: '',
    type: 'MCQ',
    points: 1,
    choices: ['', ''],
    correct: [0],
  };
}

export function QuizEditorPage() {
  const { id } = useParams<{ id?: string }>();
  const location = useLocation();
  const state = (location.state as EditorLocationState | null) ?? null;
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const [draftId, setDraftId] = useState<string | null>(
    state?.draft?.id ?? id ?? null,
  );
  const [loading, setLoading] = useState(Boolean(id && !state?.draft));
  const [loadError, setLoadError] = useState<string | null>(null);

  const seed = state?.draft?.content ?? state?.initialContent;
  const [title, setTitle] = useState(seed?.title ?? '');
  const [subject, setSubject] = useState(seed?.subject ?? '');
  const [description, setDescription] = useState(seed?.description ?? '');
  const [difficulty, setDifficulty] = useState<QuizDifficulty>(
    seed?.difficulty ?? 'EASY',
  );
  const [visibility, setVisibility] = useState<QuizVisibility>(
    seed?.visibility ?? 'PUBLIC',
  );
  const [durationSeconds, setDurationSeconds] = useState(
    seed?.durationSeconds ?? 120,
  );
  const [maxAttempts, setMaxAttempts] = useState(seed?.maxAttempts ?? 3);
  const [questions, setQuestions] = useState<QuestionModel[]>(
    seed?.questions && seed.questions.length > 0
      ? seed.questions
      : [emptyQuestion()],
  );

  const [busy, setBusy] = useState(false);
  const [previewOpen, setPreviewOpen] = useState(false);
  const [deleteOpen, setDeleteOpen] = useState(false);

  useEffect(() => {
    if (!id || state?.draft) return;
    let cancelled = false;
    setLoading(true);
    quizApi
      .fetchDrafts()
      .then((all) => {
        if (cancelled) return;
        const found = all.find((item) => item.id === id);
        if (!found) {
          setLoadError('Quiz introuvable.');
          return;
        }
        setDraftId(found.id);
        setTitle(found.content.title);
        setSubject(found.content.subject);
        setDescription(found.content.description);
        setDifficulty(found.content.difficulty);
        setVisibility(found.content.visibility);
        setDurationSeconds(found.content.durationSeconds);
        setMaxAttempts(found.content.maxAttempts);
        setQuestions(
          found.content.questions.length > 0
            ? found.content.questions
            : [emptyQuestion()],
        );
      })
      .catch((err) => {
        if (!cancelled) setLoadError(getErrorMessage(err));
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [id, state?.draft]);

  const invalidateAll = () => {
    void queryClient.invalidateQueries({ queryKey: ['studio'] });
    void queryClient.invalidateQueries({ queryKey: ['library'] });
    void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    void queryClient.invalidateQueries({ queryKey: ['liveRooms'] });
    void queryClient.invalidateQueries({ queryKey: ['activity'] });
    void queryClient.invalidateQueries({ queryKey: ['groups'] });
  };

  const buildPayload = (): QuizContent => ({
    title: title.trim(),
    subject: subject.trim(),
    description: description.trim(),
    difficulty,
    visibility,
    durationSeconds: Number(durationSeconds) || 0,
    maxAttempts: Number(maxAttempts) || 0,
    questions: questions.map((q) => ({
      prompt: q.prompt.trim(),
      type: q.type,
      points: Number(q.points) || 1,
      choices: q.type === 'MCQ' ? q.choices.map((c) => c.trim()) : [],
      correct: q.type === 'MCQ' ? (q.correct ?? []) : [],
    })),
  });

  const handleSave = async (publish: boolean) => {
    const payload = buildPayload();
    if (!payload.title || !payload.subject) {
      notify('Le titre et la matière sont obligatoires.', 'error');
      return;
    }
    setBusy(true);
    try {
      const saved = draftId
        ? await quizApi.updateDraft(draftId, payload)
        : await quizApi.createDraft(payload);
      setDraftId(saved.id);
      if (publish) {
        await quizApi.publishQuiz(saved.id);
        notify('Quiz enregistré et publié.', 'success');
      } else {
        notify('Brouillon enregistré.', 'success');
      }
      invalidateAll();
      navigate('/studio', { replace: true });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(false);
    }
  };

  const handleDelete = async () => {
    if (!draftId) return;
    setBusy(true);
    try {
      await quizApi.deleteQuiz(draftId);
      setDeleteOpen(false);
      invalidateAll();
      notify('Quiz supprimé.', 'success');
      navigate('/studio', { replace: true });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusy(false);
    }
  };

  const updateQuestion = (index: number, patch: Partial<QuestionModel>) => {
    setQuestions((prev) =>
      prev.map((item, idx) => (idx === index ? { ...item, ...patch } : item)),
    );
  };

  const changeQuestionType = (index: number, nextType: QuestionType) => {
    setQuestions((prev) =>
      prev.map((item, idx) => {
        if (idx !== index) return item;
        if (nextType === 'OPEN') {
          return { ...item, type: 'OPEN', choices: [], correct: [] };
        }
        return {
          ...item,
          type: 'MCQ',
          choices: item.choices.length >= 2 ? item.choices : ['', ''],
          correct:
            (item.correct ?? []).length > 0 ? (item.correct ?? []) : [0],
        };
      }),
    );
  };

  const toggleCorrect = (qIndex: number, choiceIndex: number) => {
    setQuestions((prev) =>
      prev.map((item, idx) => {
        if (idx !== qIndex) return item;
        const currentCorrect = item.correct ?? [];
        const exists = currentCorrect.includes(choiceIndex);
        const next = exists
          ? currentCorrect.filter((c) => c !== choiceIndex)
          : [...currentCorrect, choiceIndex].sort((a, b) => a - b);
        return { ...item, correct: next };
      }),
    );
  };

  const removeChoice = (qIndex: number, choiceIndex: number) => {
    setQuestions((prev) =>
      prev.map((item, idx) => {
        if (idx !== qIndex || item.choices.length <= 2) return item;
        const choices = item.choices.filter((_, cIdx) => cIdx !== choiceIndex);
        const correct = (item.correct ?? [])
          .filter((c) => c !== choiceIndex)
          .map((c) => (c > choiceIndex ? c - 1 : c));
        return { ...item, choices, correct };
      }),
    );
  };

  if (loading) return <LoadingState label="Chargement de l’éditeur…" />;
  if (loadError) {
    return (
      <ErrorState message={loadError} onRetry={() => navigate('/studio')} />
    );
  }

  return (
    <div className="space-y-6 pb-8">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-3">
          <Button
            variant="secondary"
            size="sm"
            icon={<ArrowLeft className="h-4 w-4" />}
            onClick={() => navigate('/studio')}
          >
            Studio
          </Button>
          <div>
            <h1 className="text-xl font-extrabold text-navy sm:text-2xl">
              {draftId ? 'Modifier le quiz' : 'Créer un quiz'}
            </h1>
            <p className="text-xs text-slate">
              {questions.length} question(s) configurée(s)
            </p>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Button
            variant="secondary"
            size="sm"
            icon={<Eye className="h-4 w-4" />}
            onClick={() => setPreviewOpen(true)}
          >
            Aperçu
          </Button>
          {draftId && (
            <Button
              variant="secondary"
              size="sm"
              className="border-danger/25 bg-danger-soft text-danger hover:bg-danger hover:text-white"
              icon={<Trash2 className="h-4 w-4" />}
              onClick={() => setDeleteOpen(true)}
            >
              Supprimer
            </Button>
          )}
        </div>
      </div>

      {state?.fromAi && !draftId && (
        <div className="flex items-center gap-3 rounded-2xl border border-teal-border bg-teal-soft px-4 py-3 text-sm font-medium text-navy">
          <Sparkles className="h-4 w-4 shrink-0 text-teal-dark" />
          <span>
            Quiz généré par l’IA — relisez et ajustez les questions avant
            d’enregistrer ou de publier.
          </span>
        </div>
      )}

      <div className="grid gap-6 lg:grid-cols-12">
        {/* Left column: Metadata & Settings */}
        <div className="space-y-5 lg:col-span-4">
          <Panel className="space-y-4">
            <SectionHeader title="Informations" />
            <div>
              <label className="mb-1 block text-xs font-semibold text-navy">
                Titre
              </label>
              <input
                type="text"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="Ex. Fondamentaux de Java"
                maxLength={120}
                className="h-10 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy outline-none focus:border-teal focus:bg-surface"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-navy">
                Matière
              </label>
              <input
                type="text"
                value={subject}
                onChange={(e) => setSubject(e.target.value)}
                placeholder="Ex. Informatique"
                maxLength={80}
                className="h-10 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy outline-none focus:border-teal focus:bg-surface"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-navy">
                Description
              </label>
              <textarea
                rows={3}
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                placeholder="Objectifs ou consignes du quiz…"
                maxLength={600}
                className="w-full rounded-xl border border-border bg-canvas/60 p-3 text-sm text-navy outline-none focus:border-teal focus:bg-surface"
              />
            </div>
          </Panel>

          <Panel className="space-y-4">
            <SectionHeader title="Paramètres" />
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="mb-1 block text-xs font-semibold text-navy">
                  Difficulté
                </label>
                <select
                  value={difficulty}
                  onChange={(e) =>
                    setDifficulty(e.target.value as QuizDifficulty)
                  }
                  className="h-10 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy"
                >
                  {(['EASY', 'MEDIUM', 'HARD'] as const).map((d) => (
                    <option key={d} value={d}>
                      {DIFFICULTY_LABELS[d]}
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-navy">
                  Visibilité
                </label>
                <select
                  value={visibility}
                  onChange={(e) =>
                    setVisibility(e.target.value as QuizVisibility)
                  }
                  className="h-10 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy"
                >
                  {(['PUBLIC', 'PRIVATE'] as const).map((v) => (
                    <option key={v} value={v}>
                      {VISIBILITY_LABELS[v]}
                    </option>
                  ))}
                </select>
              </div>
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="mb-1 block text-xs font-semibold text-navy">
                  Durée (sec)
                </label>
                <input
                  type="number"
                  min={30}
                  max={7200}
                  value={durationSeconds}
                  onChange={(e) => setDurationSeconds(Number(e.target.value))}
                  className="h-10 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-navy">
                  Tentatives max
                </label>
                <input
                  type="number"
                  min={1}
                  max={20}
                  value={maxAttempts}
                  onChange={(e) => setMaxAttempts(Number(e.target.value))}
                  className="h-10 w-full rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy"
                />
              </div>
            </div>
          </Panel>
        </div>

        {/* Right column: Questions */}
        <div className="space-y-4 lg:col-span-8">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold text-navy">
              Questions ({questions.length})
            </h2>
            <Button
              size="sm"
              variant="secondary"
              icon={<Plus className="h-4 w-4" />}
              onClick={() => setQuestions((prev) => [...prev, emptyQuestion()])}
            >
              Ajouter une question
            </Button>
          </div>

          {questions.map((q, qIdx) => (
            <Panel key={qIdx} className="space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="text-xs font-extrabold text-teal-dark uppercase">
                  Question {qIdx + 1}
                </span>
                <div className="flex flex-wrap items-center gap-2">
                  <select
                    aria-label={`Type de la question ${qIdx + 1}`}
                    value={q.type}
                    onChange={(e) =>
                      changeQuestionType(qIdx, e.target.value as QuestionType)
                    }
                    className="h-8 rounded-lg border border-border bg-canvas px-2.5 text-xs font-semibold text-navy"
                  >
                    <option value="MCQ">QCM</option>
                    <option value="OPEN">Ouverte</option>
                  </select>
                  <div className="flex items-center gap-1.5">
                    <span className="text-xs text-slate">Points</span>
                    <input
                      type="number"
                      min={1}
                      max={100}
                      value={q.points}
                      onChange={(e) =>
                        updateQuestion(qIdx, { points: Number(e.target.value) })
                      }
                      className="h-8 w-16 rounded-lg border border-border bg-canvas px-2 text-center text-xs font-bold text-navy"
                    />
                  </div>
                  {questions.length > 1 && (
                    <button
                      type="button"
                      aria-label={`Retirer la question ${qIdx + 1}`}
                      onClick={() =>
                        setQuestions((prev) =>
                          prev.filter((_, idx) => idx !== qIdx),
                        )
                      }
                      className="inline-flex h-8 w-8 items-center justify-center rounded-lg border border-border text-danger hover:bg-danger-soft"
                    >
                      <Trash2 className="h-3.5 w-3.5" />
                    </button>
                  )}
                </div>
              </div>

              <textarea
                rows={2}
                value={q.prompt}
                onChange={(e) =>
                  updateQuestion(qIdx, { prompt: e.target.value })
                }
                placeholder="Énoncé de la question…"
                className="w-full rounded-xl border border-border bg-canvas/60 p-3 text-sm text-navy outline-none focus:border-teal focus:bg-surface"
              />

              {q.type === 'MCQ' && (
                <div className="space-y-2">
                  <div className="flex items-center justify-between">
                    <span className="text-xs font-semibold text-slate">
                      Choix (cochez les bonnes réponses)
                    </span>
                    {q.choices.length < 8 && (
                      <button
                        type="button"
                        onClick={() =>
                          updateQuestion(qIdx, {
                            choices: [...q.choices, ''],
                          })
                        }
                        className="text-xs font-bold text-teal-dark hover:underline"
                      >
                        + Ajouter un choix
                      </button>
                    )}
                  </div>

                  {q.choices.map((choice, cIdx) => {
                    const isCorrect = (q.correct ?? []).includes(cIdx);
                    return (
                      <div key={cIdx} className="flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => toggleCorrect(qIdx, cIdx)}
                          aria-label={`Marquer choix ${cIdx + 1} comme correct`}
                          className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl border transition-colors ${
                            isCorrect
                              ? 'border-success bg-success text-white'
                              : 'border-border bg-canvas text-slate-muted hover:border-border-strong'
                          }`}
                        >
                          <Check className="h-4 w-4" />
                        </button>
                        <input
                          type="text"
                          value={choice}
                          onChange={(e) => {
                            const next = [...q.choices];
                            next[cIdx] = e.target.value;
                            updateQuestion(qIdx, { choices: next });
                          }}
                          placeholder={`Réponse ${cIdx + 1}`}
                          className="h-9 flex-1 rounded-xl border border-border bg-canvas/60 px-3 text-sm text-navy outline-none focus:border-teal focus:bg-surface"
                        />
                        {q.choices.length > 2 && (
                          <button
                            type="button"
                            onClick={() => removeChoice(qIdx, cIdx)}
                            aria-label="Retirer ce choix"
                            className="inline-flex h-9 w-9 items-center justify-center rounded-xl text-slate hover:bg-danger-soft hover:text-danger"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                          </button>
                        )}
                      </div>
                    );
                  })}
                </div>
              )}
            </Panel>
          ))}

          {/* Sticky Action Footer */}
          <div className="flex flex-wrap items-center justify-end gap-3 rounded-2xl border border-border bg-surface p-4">
            <Button
              variant="secondary"
              loading={busy}
              icon={<Save className="h-4 w-4" />}
              onClick={() => void handleSave(false)}
            >
              Enregistrer
            </Button>
            <Button
              loading={busy}
              icon={<Upload className="h-4 w-4" />}
              onClick={() => void handleSave(true)}
            >
              Enregistrer et publier
            </Button>
          </div>
        </div>
      </div>

      <QuizPreviewModal
        open={previewOpen}
        onClose={() => setPreviewOpen(false)}
        title={title}
        subject={subject}
        questions={questions}
      />

      <ConfirmDialog
        open={deleteOpen}
        onClose={() => setDeleteOpen(false)}
        onConfirm={handleDelete}
        title="Supprimer le quiz ?"
        message={`« ${title || 'Ce quiz'} » ainsi que ses versions publiées, tentatives, devoirs et salons en direct associés seront définitivement supprimés.`}
        confirmLabel="Supprimer"
        destructive
        loading={busy}
      />
    </div>
  );
}
