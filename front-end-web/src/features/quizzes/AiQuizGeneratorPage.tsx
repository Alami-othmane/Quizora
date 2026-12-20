import { useState } from 'react';
import { ArrowLeft, Sparkles } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import type {
  AiQuestionTypeMode,
  QuizDifficulty,
} from '../../core/types/models';
import { Button } from '../../core/ui/Button';
import { Panel } from '../../core/ui/Card';
import { useToast } from '../../core/ui/Toast';
import {
  AI_QUESTION_TYPE_LABELS,
  DIFFICULTY_LABELS,
} from '../../core/utils/formatters';
import { assistanceApi } from '../assistance/assistanceApi';

export function AiQuizGeneratorPage() {
  const navigate = useNavigate();
  const { notify } = useToast();

  const [topic, setTopic] = useState('');
  const [count, setCount] = useState(5);
  const [questionType, setQuestionType] = useState<AiQuestionTypeMode>('MCQ');
  const [difficulty, setDifficulty] = useState<QuizDifficulty>('MEDIUM');
  const [generating, setGenerating] = useState(false);

  const handleGenerate = async (event: React.FormEvent) => {
    event.preventDefault();
    const trimmed = topic.trim();
    if (trimmed.length < 3) {
      notify('Décrivez un sujet d’au moins 3 caractères.', 'error');
      return;
    }
    setGenerating(true);
    try {
      const content = await assistanceApi.generateQuiz({
        topic: trimmed,
        count,
        questionType,
        difficulty,
        language: 'fr',
      });
      notify(
        'Quiz généré ! Relisez et ajustez les questions avant de publier.',
        'success',
      );
      navigate('/editor', {
        replace: true,
        state: { initialContent: content, fromAi: true },
      });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setGenerating(false);
    }
  };

  return (
    <div className="mx-auto max-w-2xl space-y-6">
      <div className="flex items-center gap-3">
        <Button
          variant="secondary"
          size="sm"
          icon={<ArrowLeft className="h-4 w-4" />}
          onClick={() => navigate(-1)}
        >
          Retour
        </Button>
        <div>
          <h1 className="text-2xl font-extrabold text-navy">
            Générer un quiz par IA
          </h1>
          <p className="text-xs text-slate">
            L’IA prépare un brouillon complet que vous pourrez modifier avant
            publication.
          </p>
        </div>
      </div>

      <Panel className="p-6">
        <form onSubmit={handleGenerate} className="space-y-5">
          <div>
            <label
              htmlFor="ai-topic"
              className="mb-1.5 block text-xs font-semibold text-navy"
            >
              Sujet ou consigne du quiz
            </label>
            <textarea
              id="ai-topic"
              rows={4}
              required
              minLength={3}
              maxLength={600}
              value={topic}
              onChange={(e) => setTopic(e.target.value)}
              placeholder="Ex. Les bases de Docker, conteneurs, images et volumes pour des étudiants en informatique"
              className="w-full rounded-2xl border border-border bg-canvas/60 p-3.5 text-sm text-navy outline-none focus:border-teal focus:bg-surface focus:ring-2 focus:ring-teal/20"
            />
          </div>

          <div>
            <div className="mb-1.5 flex items-center justify-between">
              <label
                htmlFor="ai-count"
                className="text-xs font-semibold text-navy"
              >
                Nombre de questions
              </label>
              <span className="tabular-nums rounded-lg bg-teal-soft px-2.5 py-0.5 text-xs font-bold text-teal-dark">
                {count} question(s)
              </span>
            </div>
            <input
              id="ai-count"
              type="range"
              min={1}
              max={20}
              value={count}
              onChange={(e) => setCount(Number(e.target.value))}
              className="w-full accent-teal"
            />
            <div className="mt-1 flex justify-between text-[11px] text-slate-muted">
              <span>1</span>
              <span>10</span>
              <span>20</span>
            </div>
          </div>

          <div>
            <span className="mb-2 block text-xs font-semibold text-navy">
              Type de questions
            </span>
            <div className="grid gap-2.5 sm:grid-cols-3">
              {(['MCQ', 'OPEN', 'MIXED'] as const).map((mode) => (
                <button
                  key={mode}
                  type="button"
                  onClick={() => setQuestionType(mode)}
                  className={`rounded-xl border px-3 py-2.5 text-xs font-bold transition-colors ${
                    questionType === mode
                      ? 'border-teal bg-teal-soft text-teal-dark'
                      : 'border-border bg-surface text-slate hover:bg-surface-subtle'
                  }`}
                >
                  {AI_QUESTION_TYPE_LABELS[mode]}
                </button>
              ))}
            </div>
          </div>

          <div>
            <span className="mb-2 block text-xs font-semibold text-navy">
              Difficulté
            </span>
            <div className="grid grid-cols-3 gap-2.5">
              {(['EASY', 'MEDIUM', 'HARD'] as const).map((level) => (
                <button
                  key={level}
                  type="button"
                  onClick={() => setDifficulty(level)}
                  className={`rounded-xl border px-3 py-2.5 text-xs font-bold transition-colors ${
                    difficulty === level
                      ? 'border-navy bg-navy text-white'
                      : 'border-border bg-surface text-slate hover:bg-surface-subtle'
                  }`}
                >
                  {DIFFICULTY_LABELS[level]}
                </button>
              ))}
            </div>
          </div>

          <div className="pt-2">
            <Button
              type="submit"
              size="lg"
              loading={generating}
              icon={<Sparkles className="h-4 w-4" />}
              className="w-full"
            >
              {generating
                ? 'Génération en cours (jusqu’à 60 s)…'
                : 'Générer le brouillon'}
            </Button>
          </div>
        </form>
      </Panel>
    </div>
  );
}
