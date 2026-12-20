import { CheckCircle2 } from 'lucide-react';
import type { QuestionModel } from '../../core/types/models';
import { Badge } from '../../core/ui/Badge';
import { Modal } from '../../core/ui/Modal';

export function QuizPreviewModal({
  open,
  onClose,
  title,
  subject,
  questions,
}: {
  open: boolean;
  onClose: () => void;
  title: string;
  subject: string;
  questions: QuestionModel[];
}) {
  return (
    <Modal
      open={open}
      onClose={onClose}
      title={title || 'Aperçu du quiz'}
      subtitle={`${subject || 'Sans matière'} · ${questions.length} question(s)`}
      maxWidth="max-w-2xl"
    >
      {questions.length === 0 ? (
        <p className="py-6 text-center text-sm text-slate">
          Ajoutez au moins une question pour afficher un aperçu.
        </p>
      ) : (
        <div className="space-y-4">
          {questions.map((q, idx) => (
            <div
              key={idx}
              className="rounded-2xl border border-border bg-canvas/60 p-4"
            >
              <div className="flex items-center justify-between gap-2">
                <span className="text-xs font-bold text-teal-dark uppercase">
                  Question {idx + 1} · {q.type === 'MCQ' ? 'QCM' : 'Ouverte'}
                </span>
                <Badge tone="neutral">{q.points} pt(s)</Badge>
              </div>
              <p className="mt-1.5 text-sm font-bold text-navy">
                {q.prompt || '(Énoncé vide)'}
              </p>
              {q.type === 'MCQ' ? (
                <ul className="mt-3 space-y-1.5">
                  {q.choices.map((choice, cIdx) => {
                    const correct = (q.correct ?? []).includes(cIdx);
                    return (
                      <li
                        key={cIdx}
                        className={`flex items-center gap-2 rounded-xl border px-3 py-2 text-xs ${
                          correct
                            ? 'border-success/30 bg-success-soft font-semibold text-success'
                            : 'border-border bg-surface text-slate'
                        }`}
                      >
                        {correct && (
                          <CheckCircle2 className="h-3.5 w-3.5 shrink-0" />
                        )}
                        <span>{choice || '(Choix vide)'}</span>
                      </li>
                    );
                  })}
                </ul>
              ) : (
                <div className="mt-3 rounded-xl border border-dashed border-border-strong bg-surface px-3 py-2.5 text-xs text-slate-muted">
                  Zone de réponse libre corrigée manuellement.
                </div>
              )}
            </div>
          ))}
        </div>
      )}
    </Modal>
  );
}
