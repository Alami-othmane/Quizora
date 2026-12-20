import { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ArrowLeft,
  CheckCircle2,
  Download,
  FileSpreadsheet,
  FileText,
  Sparkles,
  Trash2,
} from 'lucide-react';
import { useLocation, useNavigate, useParams } from 'react-router-dom';
import { getErrorMessage } from '../../core/api/error';
import type {
  QuestionModel,
  QuestionProposal,
  QuizDifficulty,
  QuizDraft,
} from '../../core/types/models';
import { Badge } from '../../core/ui/Badge';
import { Button } from '../../core/ui/Button';
import { Panel, SectionHeader } from '../../core/ui/Card';
import { useToast } from '../../core/ui/Toast';
import {
  DIFFICULTY_LABELS,
  triggerBlobDownload,
} from '../../core/utils/formatters';
import { assistanceApi } from './assistanceApi';

interface AssistanceLocationState {
  draft?: QuizDraft;
}

export function AssistancePage() {
  const { quizId } = useParams<{ quizId: string }>();
  const location = useLocation();
  const draft = (location.state as AssistanceLocationState | null)?.draft;
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { notify } = useToast();

  const statusQuery = useQuery({
    queryKey: ['assistance-status'],
    queryFn: () => assistanceApi.fetchStatus(),
  });

  const [theme, setTheme] = useState(draft?.content.subject ?? '');
  const [count, setCount] = useState(5);
  const [difficulty, setDifficulty] = useState<QuizDifficulty>('MEDIUM');
  const [busyAction, setBusyAction] = useState<string | null>(null);
  const [proposal, setProposal] = useState<QuestionProposal | null>(null);
  const [editableQuestions, setEditableQuestions] = useState<QuestionModel[]>(
    [],
  );

  const loadProposal = (data: QuestionProposal) => {
    setProposal(data);
    setEditableQuestions(data.questions);
  };

  const handleDownloadTemplate = async () => {
    setBusyAction('template');
    try {
      const blob = await assistanceApi.downloadExcelTemplate();
      triggerBlobDownload(blob, 'quizora-questions.xlsx');
      notify('Modèle Excel téléchargé.', 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusyAction(null);
    }
  };

  const handleExcelUpload = async (
    event: React.ChangeEvent<HTMLInputElement>,
  ) => {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file) return;
    setBusyAction('excel');
    try {
      const res = await assistanceApi.previewExcel(file);
      loadProposal(res);
      notify(`${res.questions.length} question(s) détectée(s).`, 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusyAction(null);
    }
  };

  const handlePdfUpload = async (
    event: React.ChangeEvent<HTMLInputElement>,
  ) => {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file) return;
    setBusyAction('pdf');
    try {
      const res = await assistanceApi.generateFromPdf(file, {
        count,
        difficulty,
        language: 'fr',
      });
      loadProposal(res);
      notify(`${res.questions.length} question(s) générée(s) depuis le PDF.`, 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusyAction(null);
    }
  };

  const handleThemeGenerate = async (event: React.FormEvent) => {
    event.preventDefault();
    if (theme.trim().length < 3) {
      notify('Saisissez un thème d’au moins 3 caractères.', 'error');
      return;
    }
    setBusyAction('theme');
    try {
      const res = await assistanceApi.generateFromTheme({
        theme: theme.trim(),
        count,
        difficulty,
        language: 'fr',
      });
      loadProposal(res);
      notify(`${res.questions.length} question(s) générée(s).`, 'success');
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusyAction(null);
    }
  };

  const handleApprove = async () => {
    if (!quizId || !proposal?.proposalId || editableQuestions.length === 0) {
      return;
    }
    setBusyAction('approve');
    try {
      await assistanceApi.approveProposal(proposal.proposalId, {
        quizId,
        questions: editableQuestions,
      });
      void queryClient.invalidateQueries({ queryKey: ['studio'] });
      notify('Questions ajoutées au quiz avec succès.', 'success');
      navigate('/studio', { replace: true });
    } catch (error) {
      notify(getErrorMessage(error), 'error');
    } finally {
      setBusyAction(null);
    }
  };

  const aiEnabled = statusQuery.data?.aiEnabled ?? true;

  return (
    <div className="space-y-6">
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
            <h1 className="text-2xl font-extrabold text-navy">
              Importer ou générer des questions
            </h1>
            <p className="text-xs text-slate">
              {draft?.content.title ?? 'Ajout de questions à votre quiz'}
            </p>
          </div>
        </div>
        <Badge tone={aiEnabled ? 'teal' : 'neutral'}>
          {aiEnabled ? 'IA activée' : 'IA non configurée'}
        </Badge>
      </div>

      <div className="grid gap-5 lg:grid-cols-2">
        {/* Excel Import */}
        <Panel className="space-y-4">
          <SectionHeader
            title="Import Excel (.xlsx)"
            icon={<FileSpreadsheet className="h-4 w-4" />}
          />
          <p className="text-xs leading-relaxed text-slate">
            Téléchargez le modèle Quizora, remplissez vos questions puis
            importez-le pour prévisualisation avant validation.
          </p>
          <div className="flex flex-wrap items-center gap-2.5">
            <Button
              variant="secondary"
              size="sm"
              loading={busyAction === 'template'}
              icon={<Download className="h-4 w-4" />}
              onClick={() => void handleDownloadTemplate()}
            >
              Modèle Excel
            </Button>
            <label className="inline-flex h-9 cursor-pointer items-center gap-1.5 rounded-lg bg-teal px-3 text-xs font-semibold text-white hover:bg-teal-dark">
              <FileSpreadsheet className="h-4 w-4" />
              <span>
                {busyAction === 'excel' ? 'Analyse…' : 'Importer un fichier .xlsx'}
              </span>
              <input
                type="file"
                accept=".xlsx"
                disabled={busyAction !== null}
                onChange={(e) => void handleExcelUpload(e)}
                className="hidden"
              />
            </label>
          </div>
        </Panel>

        {/* AI Theme & PDF */}
        <Panel className="space-y-4">
          <SectionHeader
            title="Génération assistée par IA"
            icon={<Sparkles className="h-4 w-4" />}
          />
          <form onSubmit={handleThemeGenerate} className="space-y-3">
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="mb-1 block text-xs font-semibold text-navy">
                  Nombre (1–20)
                </label>
                <input
                  type="number"
                  min={1}
                  max={20}
                  value={count}
                  onChange={(e) => setCount(Number(e.target.value))}
                  className="h-10 w-full rounded-xl border border-border bg-canvas px-3 text-sm text-navy"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-navy">
                  Difficulté
                </label>
                <select
                  value={difficulty}
                  onChange={(e) =>
                    setDifficulty(e.target.value as QuizDifficulty)
                  }
                  className="h-10 w-full rounded-xl border border-border bg-canvas px-3 text-sm text-navy"
                >
                  {(['EASY', 'MEDIUM', 'HARD'] as const).map((d) => (
                    <option key={d} value={d}>
                      {DIFFICULTY_LABELS[d]}
                    </option>
                  ))}
                </select>
              </div>
            </div>

            <div className="flex flex-wrap gap-2">
              <input
                type="text"
                value={theme}
                onChange={(e) => setTheme(e.target.value)}
                placeholder="Sujet ou thème…"
                className="h-10 flex-1 rounded-xl border border-border bg-canvas px-3 text-sm text-navy"
              />
              <Button
                type="submit"
                size="sm"
                className="h-10"
                disabled={!aiEnabled || busyAction !== null}
                loading={busyAction === 'theme'}
                icon={<Sparkles className="h-4 w-4" />}
              >
                Par thème
              </Button>
            </div>
          </form>

          <div className="border-t border-border pt-3">
            <label
              className={`inline-flex h-9 items-center gap-1.5 rounded-lg border border-border bg-surface px-3 text-xs font-semibold text-navy hover:bg-surface-subtle ${
                !aiEnabled || busyAction !== null
                  ? 'pointer-events-none opacity-50'
                  : 'cursor-pointer'
              }`}
            >
              <FileText className="h-4 w-4 text-teal-dark" />
              <span>
                {busyAction === 'pdf'
                  ? 'Analyse du PDF…'
                  : 'Générer depuis un PDF (max 5 Mo)'}
              </span>
              <input
                type="file"
                accept="application/pdf,.pdf"
                disabled={!aiEnabled || busyAction !== null}
                onChange={(e) => void handlePdfUpload(e)}
                className="hidden"
              />
            </label>
          </div>
        </Panel>
      </div>

      {/* Proposal Preview & Approval */}
      {proposal && (
        <Panel className="space-y-4">
          <SectionHeader
            title={`Prévisualisation (${editableQuestions.length} question(s))`}
            action={
              proposal.proposalId && editableQuestions.length > 0 ? (
                <Button
                  size="sm"
                  loading={busyAction === 'approve'}
                  icon={<CheckCircle2 className="h-4 w-4" />}
                  onClick={() => void handleApprove()}
                >
                  Ajouter au quiz
                </Button>
              ) : null
            }
          />

          {proposal.errors.length > 0 && (
            <div className="rounded-xl border border-danger/25 bg-danger-soft p-3.5 text-xs text-danger">
              <div className="font-bold">Erreurs détectées :</div>
              <ul className="mt-1 list-disc pl-4">
                {proposal.errors.map((err, idx) => (
                  <li key={idx}>
                    Ligne {err.row} : {err.message}
                  </li>
                ))}
              </ul>
            </div>
          )}

          <div className="space-y-3">
            {editableQuestions.map((q, idx) => (
              <div
                key={idx}
                className="rounded-xl border border-border bg-canvas/60 p-4"
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex-1">
                    <span className="text-xs font-bold text-teal-dark">
                      Question {idx + 1} · {q.type === 'MCQ' ? 'QCM' : 'Ouverte'} ·{' '}
                      {q.points} pt(s)
                    </span>
                    <input
                      type="text"
                      value={q.prompt}
                      onChange={(e) =>
                        setEditableQuestions((prev) =>
                          prev.map((item, i) =>
                            i === idx ? { ...item, prompt: e.target.value } : item,
                          ),
                        )
                      }
                      className="mt-1.5 h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm font-semibold text-navy"
                    />
                  </div>
                  <button
                    type="button"
                    aria-label="Retirer cette proposition"
                    onClick={() =>
                      setEditableQuestions((prev) =>
                        prev.filter((_, i) => i !== idx),
                      )
                    }
                    className="inline-flex h-8 w-8 items-center justify-center rounded-lg text-danger hover:bg-danger-soft"
                  >
                    <Trash2 className="h-4 w-4" />
                  </button>
                </div>
                {q.type === 'MCQ' && (
                  <div className="mt-2.5 flex flex-wrap gap-1.5">
                    {q.choices.map((c, cIdx) => (
                      <Badge
                        key={cIdx}
                        tone={
                          (q.correct ?? []).includes(cIdx)
                            ? 'success'
                            : 'neutral'
                        }
                      >
                        {c}
                      </Badge>
                    ))}
                  </div>
                )}
              </div>
            ))}
          </div>
        </Panel>
      )}
    </div>
  );
}
